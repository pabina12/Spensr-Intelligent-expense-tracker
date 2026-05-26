import 'package:injectable/injectable.dart';
import 'package:spensr/core/services/voice_transaction/extraction/transaction_extraction_service.dart';
import 'package:spensr/core/services/voice_transaction/models/extracted_transaction.dart';
import 'package:spensr/core/services/voice_transaction/extraction/amount_parser.dart';
import 'package:spensr/screen/text_transaction/viewmodel/add_transaction_view_model.dart';
import 'package:string_similarity/string_similarity.dart';

@LazySingleton()
class RuleBasedExtractionService implements TransactionExtractionService {

  // ─── ASR mishearing corrections ──────────────────────────────────────────
  // Applied before any matching. Maps what ASR hears → what was actually said.
  static const _asrCorrections = <String, String>{
    // English mishearings
    'cause':     'cash',
    'coarse':    'cash',
    'cars':      'cash',
    'payed':     'paid',
    'spen':      'spent',
    'expend':    'spent',
    'by':        'buy',      // "by groceries" → "buy groceries"
    'four':      'for',
    'won':       'one',
    'to rupees': '2 rupees',
    'tree':      'three',
    'fiver':     '5',
    'tenner':    '10',
    // Roman Nepali mishearings
    'cargo':     'kharcha',
    'karcha':    'kharcha',
    'tiryo':     'tiryo',
    'tayro':     'tiryo',
    'khana':     'khana',
    'aio':       'aayo',
    'ayo':       'aayo',
  };

  // ─── English expense keywords ─────────────────────────────────────────────
  static const _expenseKeywords = [
    // Core
    'spent', 'spend', 'spending',
    'paid', 'pay', 'paying',
    'bought', 'buy', 'buying',
    'cost', 'costs',
    'charged', 'charge',
    'expense', 'expenses',
    'bill', 'bills',
    'payment', 'payments',
    'purchase', 'purchased',
    'shopping',
    'withdrew', 'withdraw', 'withdrawal',
    'deducted', 'deduct',
    'used', 'consumed',
    'debited',
    // Casual English
    'gave',       // "gave 500 for lunch"
    'given',      // "given 300 to driver"
    'took',       // "took 200 out"
    'taken',
    'lost',       // "lost 100 on food"
    'gone',       // "200 gone for tea"
    'cut',        // "cut from account"
    'out',        // "100 out for groceries" — weak signal, used with amount
  ];

  // ─── English income keywords ──────────────────────────────────────────────
  static const _incomeKeywords = [
    'received', 'receive',
    'earned', 'earn',
    'salary', 'salaries',
    'income',
    'got paid', 'get paid',
    'refund', 'refunded',
    'credited', 'credit',
    'bonus',
    'deposit', 'deposited',
    'wage', 'wages',
    'freelance',
    'profit', 'gains',
    'transferred to me', 'transfer received',
    'sent me', 'gave me', 'given me',
    'got',        // "got 5000 today"
    'received cash',
    'cashback',
    'reimbursed', 'reimbursement',
    'allowance',
    'stipend',
    'pension',
    'dividend',
  ];

  // ─── Nepali expense keywords (Devanagari) ─────────────────────────────────
  static const _nepaliExpenseKeywords = [
    // Standard
    'खर्च', 'खर्च गरें', 'खर्च गर्यो', 'खर्च भो', 'खर्च भयो',
    'तिरें', 'तिर्यो', 'तिर्‍यो', 'तिर्नु पर्यो',
    'किनें', 'किन्यो', 'किन्‍यो',
    'लिएँ', 'लियो',
    'गरें',
    'खाएँ',         // "खाएँ" can imply food expense
    'किनमेल',
    'भुक्तान', 'भुक्तानी',
    'बिल', 'बिल तिरें',
    'शुल्क',
    'दाम',
    'मूल्य',
    // Informal / spoken
    'ले गयो',       // "खाना ले गयो" = food took money
    'लगायो',
    'उडायो',        // "पैसा उडायो" = blew money
    'सकियो',        // "पैसा सकियो" = money finished
    'पैसा गयो', 'पैसा गो',
    'कट्यो', 'काटियो',  // "account बाट कट्यो"
    'फुक्यो',       // "पैसा फुक्यो"
    'निकालें', 'निकाल्यो',
    'जम्मा दिएँ',
  ];

  // ─── Nepali income keywords (Devanagari) ──────────────────────────────────
  static const _nepaliIncomeKeywords = [
    // Standard
    'पाएँ', 'पायो',
    'कमाएँ', 'कमायो',
    'तलब', 'तलब आयो', 'तलब पाएँ',
    'आम्दानी',
    'बोनस',
    'जम्मा', 'जम्मा भयो', 'जम्मा भो',
    'फिर्ता', 'फिर्ता पाएँ',
    'प्राप्त', 'प्राप्त भयो',
    // Informal / spoken
    'आयो',          // "पैसा आयो"
    'दियो',         // "दाइले दियो"
    'पठायो',        // "साथीले पठायो"
    'हात पर्यो',    // "पैसा हात पर्यो"
    'मिल्यो',       // "पैसा मिल्यो"
    'पाइयो',
    'थपियो',        // "account मा थपियो"
    'ठोकियो',       // slang for received
    'आइपुग्यो',
    'credit भयो', 'credit आयो',
  ];

  // ─── Roman Nepali expense keywords ───────────────────────────────────────
  static const _romanNepaliExpenseKeywords = [
    'kharcha', 'kharcho', 'kharch',
    'tiryo', 'tirne', 'tire',
    'kinyo', 'kine',
    'liyo', 'liye',
    'gare', 'garyo',
    'khaye', 'khayo',
    'udhayo',       // "paisa udhayo"
    'sakiyo',       // "paisa sakiyo"
    'paisa gayo', 'paisa gyo',
    'katyo',        // "account bata katyo"
    'nikale', 'nikalyo',
    'lagyo', 'lagayo',
    'bill tiryo', 'bill tire',
    'payment garyo', 'payment gare',
  ];

  // ─── Roman Nepali income keywords ────────────────────────────────────────
  static const _romanNepaliIncomeKeywords = [
    'talab', 'talav',
    'talab aayo', 'salary aayo', 'salary ayo',
    'paisa aayo', 'paisa ayo',
    'paayo', 'payo',
    'kamayo', 'kamaye',
    'bonus aayo', 'bonus paayo',
    'refund aayo', 'firtaa paayo',
    'pathayo',      // "saathile pathayo"
    'diyo',         // "bhai le diyo"
    'milyo', 'milayo',
    'jamma bhayo', 'jamma vayo',
    'credit aayo', 'credit bhayo',
    'received gare',
    'income aayo',
  ];

  // ─── Noise words to strip before title building ───────────────────────────
  static const _noiseWordsEn = {
    'on', 'for', 'the', 'a', 'an', 'of', 'in', 'to', 'from', 'my',
    'i', 'and', 'with', 'at', 'just', 'about', 'around', 'some',
    'today', 'yesterday', 'me', 'us', 'we', 'it', 'was', 'is', 'had',
    'have', 'did', 'do', 'by', 'up', 'out', 'got', 'get', 'that',
    'this', 'there', 'here', 'so', 'then', 'now', 'also', 'too',
  };

  static const _noiseWordsNe = {
    'मा', 'को', 'का', 'की', 'ले', 'लाई', 'बाट', 'सँग', 'र',
    'यो', 'त्यो', 'हो', 'छ', 'थ्यो', 'गर्दा', 'गर्न', 'गरेर',
    'आज', 'हिजो', 'भोलि', 'मेरो', 'तपाईको', 'नि', 'पनि', 'त',
  };

  static const _noiseWordsRoman = {
    'ma', 'ko', 'ka', 'ki', 'le', 'lai', 'bata', 'sanga', 'ra',
    'yo', 'tyo', 'ho', 'cha', 'thiyo', 'aaja', 'hijo', 'bholi',
    'mero', 'ni', 'pani', 'ta', 'garda', 'garnu', 'gareko',
  };

  // ─── Category keywords: English ──────────────────────────────────────────
  static const _enCategoryKeywords = <String, List<String>>{
    'Food': [
      'restaurant', 'meal', 'lunch', 'dinner', 'breakfast', 'brunch',
      'snack', 'snacks', 'coffee', 'tea', 'drink', 'drinks',
      'food', 'eat', 'ate', 'eating',
      'pizza', 'burger', 'sandwich', 'rice', 'bread', 'cake',
      'biscuit', 'noodle', 'noodles', 'momo', 'momos', 'thali',
      'hotel', 'cafe', 'canteen', 'dhaba', 'bakery', 'buffet',
      'fast food', 'takeaway', 'delivery food',
    ],
    'Transport': [
      'car', 'taxi', 'uber', 'ola', 'bus', 'train', 'metro',
      'fuel', 'gas', 'petrol', 'diesel',
      'ride', 'flight', 'airplane', 'plane',
      'parking', 'fare', 'ticket',
      'auto', 'rickshaw', 'tempo', 'micro', 'microbus',
      'bike', 'scooter', 'cycle', 'tuk tuk',
      'transport', 'travel fare', 'cab',
    ],
    'Shopping': [
      'clothes', 'clothing', 'shoes', 'footwear',
      'store', 'amazon', 'daraz', 'online',
      'electronics', 'gadget', 'phone', 'mobile',
      'shirt', 'pant', 'dress', 'jacket', 'bag', 'watch',
      'jewellery', 'jewelry', 'accessories',
      'mall', 'market', 'shop', 'shopping',
    ],
    'Groceries': [
      'grocery', 'groceries', 'supermarket', 'bhatbhateni',
      'vegetables', 'vegetable', 'sabji', 'sabzi',
      'fruits', 'fruit',
      'milk', 'bread', 'rice', 'dal', 'lentil',
      'oil', 'spices', 'masala',
      'meat', 'chicken', 'mutton', 'fish', 'egg', 'eggs',
      'potato', 'onion', 'tomato', 'garlic',
      'flour', 'sugar', 'salt',
    ],
    'Education': [
      'school', 'college', 'university', 'institute',
      'course', 'class', 'classes', 'tuition', 'coaching',
      'book', 'books', 'notebook', 'stationery',
      'study', 'fee', 'fees', 'admission',
      'exam', 'examination', 'test fee',
      'library', 'hostel fee',
    ],
    'Health': [
      'hospital', 'clinic', 'dispensary',
      'medicine', 'medicines', 'drug', 'tablet', 'capsule',
      'doctor', 'physician', 'specialist',
      'pharmacy', 'chemist',
      'health', 'checkup', 'check up', 'diagnosis',
      'treatment', 'surgery', 'operation',
      'lab', 'laboratory', 'test', 'blood test',
      'dental', 'dentist', 'eye', 'optician',
      'physiotherapy', 'therapy',
    ],
    'Utilities': [
      'electricity', 'nea', 'power bill',
      'water', 'water bill', 'waso',
      'internet', 'broadband', 'wifi',
      'phone', 'mobile', 'recharge', 'topup', 'top up',
      'bill', 'utility',
      'data', 'sim', 'ncell', 'ntc',
      'subscription', 'netflix', 'spotify', 'youtube premium',
      'gas', 'lpg', 'cooking gas',
      'rent', 'house rent',
    ],
    'Entertainment': [
      'entertainment', 'fun',
      'cinema', 'movie', 'movies', 'film', 'theatre',
      'game', 'games', 'gaming',
      'party', 'celebration',
      'travel', 'trip', 'tour', 'trekking', 'hiking',
      'concert', 'show', 'event', 'festival',
      'sport', 'sports', 'gym', 'fitness', 'yoga',
      'club', 'bar', 'pub',
      'picnic', 'outing',
    ],
    'Salary': [
      'salary', 'salaries', 'wage', 'wages',
      'paycheck', 'pay check', 'payroll',
      'stipend', 'allowance',
      'monthly income', 'weekly pay',
    ],
    'Transfer': [
      'transfer', 'transferred',
      'sent', 'send', 'sending',
      'remittance', 'remit',
      'bank transfer', 'wire transfer',
      'esewa', 'khalti', 'imepay', 'connectips',
      'fonepay', 'mobile banking',
    ],
  };

  // ─── Category keywords: Nepali (Devanagari) ──────────────────────────────
  static const _nepaliCategoryKeywords = <String, List<String>>{
    'Food': [
      'खाना', 'खाजा', 'भात', 'दाल', 'रोटी', 'खाने', 'भोजन',
      'रेस्टुरेन्ट', 'ढाबा', 'चिया', 'कफी', 'नास्ता', 'खाई',
      'मोमो', 'थाली', 'खाना खाएँ', 'खाना खायो',
    ],
    'Transport': [
      'गाडी', 'बस', 'ट्याक्सी', 'भाडा', 'सवारी', 'माइक्रो',
      'टेम्पो', 'रिक्सा', 'पेट्रोल', 'डिजेल', 'इन्धन',
      'उबर', 'अटो', 'बाइक भाडा',
    ],
    'Shopping': [
      'किनमेल', 'सपिङ', 'पसल', 'बजार', 'सामान', 'कपडा', 'जुत्ता',
      'दराज', 'अनलाइन किनमेल',
    ],
    'Groceries': [
      'किराना', 'तरकारी', 'फलफूल', 'दूध', 'चामल', 'दाल', 'तेल',
      'मसला', 'सुपरमार्केट', 'भटभटेनी', 'चिनी', 'नून', 'मासु',
      'कुखुरा', 'अण्डा', 'आलु', 'प्याज', 'टमाटर',
    ],
    'Education': [
      'स्कूल', 'कलेज', 'पढाई', 'किताब', 'ट्युसन', 'शिक्षा',
      'परीक्षा', 'फी', 'फिस', 'भर्ना', 'कोर्स',
    ],
    'Health': [
      'अस्पताल', 'औषधी', 'डाक्टर', 'क्लिनिक', 'स्वास्थ्य',
      'दवाई', 'उपचार', 'फार्मेसी', 'ल्याब', 'जाँच',
    ],
    'Utilities': [
      'बिजुली', 'पानी', 'इन्टरनेट', 'फोन', 'मोबाइल', 'रिचार्ज',
      'नेट', 'डाटा', 'ग्यास', 'भाडा', 'घरभाडा',
    ],
    'Entertainment': [
      'मनोरञ्जन', 'सिनेमा', 'खेल', 'पार्टी', 'घुम्न', 'भ्रमण',
      'ट्रेकिङ', 'कन्सर्ट', 'जिम',
    ],
    'Salary': [
      'तलब', 'ज्याला', 'मासिक तलब',
    ],
    'Transfer': [
      'ट्रान्सफर', 'पठायो', 'पैसा पठायो', 'इसेवा', 'खल्ती',
      'फोनपे', 'मोबाइल बैंकिङ',
    ],
  };

  // ─── Category keywords: Roman Nepali ─────────────────────────────────────
  static const _romanNepaliCategoryKeywords = <String, List<String>>{
    'Food': [
      'khana', 'khaja', 'bhat', 'dal', 'roti', 'bhoj',
      'restaurant', 'dhaba', 'chiya', 'coffee', 'nasta',
      'momo', 'thali', 'khayo', 'khaye',
    ],
    'Transport': [
      'gadi', 'bus', 'taxi', 'bhada', 'sawari', 'micro',
      'tempo', 'riksha', 'petrol', 'diesel', 'indhan',
      'uber', 'auto', 'bike bhada',
    ],
    'Shopping': [
      'kinmel', 'saping', 'pasal', 'bazar', 'saman', 'kapada', 'jutta',
      'daraz', 'online kinmel',
    ],
    'Groceries': [
      'kirana', 'tarkari', 'phalphul', 'dudh', 'chamal', 'tel',
      'masala', 'supermarket', 'bhatbhateni', 'chini', 'nun',
      'maasu', 'kukura', 'anda', 'aalu', 'pyaj', 'tamatar',
    ],
    'Education': [
      'school', 'college', 'padhai', 'kitab', 'tuition', 'shiksha',
      'exam', 'fee', 'fees', 'course', 'bharana',
    ],
    'Health': [
      'aspatal', 'ausadhi', 'doctor', 'clinic', 'dawai',
      'pharmacy', 'lab', 'janch', 'upachar',
    ],
    'Utilities': [
      'bijuli', 'pani', 'internet', 'phone', 'mobile', 'recharge',
      'net', 'data', 'gas', 'bhada', 'gharbhada',
    ],
    'Entertainment': [
      'manoranjan', 'cinema', 'khel', 'party', 'ghum', 'bhraman',
      'trekking', 'concert', 'jim', 'gym',
    ],
    'Salary': [
      'talab', 'talav', 'jyala', 'monthly',
    ],
    'Transfer': [
      'transfer', 'pathayo', 'paisa pathayo', 'esewa', 'khalti',
      'fonepay', 'mobile banking',
    ],
  };

  @override
  ExtractionTier get tier => ExtractionTier.ruleBased;

  @override
  Future<ExtractedTransaction> extract(
    String text,
    List<Category> categories, {
    String language = 'en-US',
  }) async {
    // Step 1: correct ASR mishearings first
    final corrected = _correctMishearings(text.trim());
    final original = corrected;
    final lower = original.toLowerCase();

    double confidence = 0.0;

    // Step 2: extract amount
    final amount = _extractAmount(original, lower);
    if (amount != null && amount > 0) confidence += 0.35;

    // Step 3: detect income/expense type
    final typeResult = _detectType(original, lower);
    if (typeResult.hasKeyword) confidence += 0.25;

    // Step 4: strip amount and type keywords to get clean text
    final stripped = _stripMatched(original, lower, typeResult.matchedKeywords);

    // Step 5: match category
    final categoryResult = _matchCategory(stripped.lower, stripped.original, categories);
    if (categoryResult.categoryTitle != null) confidence += 0.25;

    // Step 6: build title
    final title = _buildTitle(stripped.lower, stripped.original, categoryResult.matchedToken);
    if (title != null && title.isNotEmpty) confidence += 0.15;

    return ExtractedTransaction(
      title: title,
      amount: amount ?? 0.0,
      categoryTitle: categoryResult.categoryTitle,
      isIncome: typeResult.isIncome,
      confidence: confidence.clamp(0.0, 1.0),
      source: ExtractionTier.ruleBased,
    );
  }

  // ─── ASR correction ───────────────────────────────────────────────────────
  String _correctMishearings(String text) {
    var result = text.toLowerCase();
    for (final entry in _asrCorrections.entries) {
      result = result.replaceAll(
        RegExp(r'\b' + RegExp.escape(entry.key) + r'\b', caseSensitive: false),
        entry.value,
      );
    }
    // Restore original casing by replacing matched lowercase tokens
    // (We work on lowercase from here anyway, so this is fine)
    return result;
  }

  // ─── Amount extraction ────────────────────────────────────────────────────
  double? _extractAmount(String original, String lower) {
    final fromRegex = amountRegex.firstMatch(original) ?? amountRegex.firstMatch(lower);
    if (fromRegex != null) {
      final raw = (fromRegex.group(1) ?? fromRegex.group(2) ?? '').replaceAll(',', '');
      final v = double.tryParse(raw);
      if (v != null && v > 0) return v;
    }
    return parseAmount(original) ?? parseAmount(lower);
  }

  // ─── Type detection ───────────────────────────────────────────────────────
  _TypeResult _detectType(String original, String lower) {
    // Check Nepali income (Devanagari)
    for (final kw in _nepaliIncomeKeywords) {
      if (original.contains(kw)) return _TypeResult(true, true, [kw]);
    }
    // Check Roman Nepali income
    for (final kw in _romanNepaliIncomeKeywords) {
      if (lower.contains(kw)) return _TypeResult(true, true, [kw]);
    }
    // Check English income
    for (final kw in _incomeKeywords) {
      if (lower.contains(kw)) return _TypeResult(true, true, [kw]);
    }

    // Check Nepali expense (Devanagari)
    final matched = <String>[];
    for (final kw in _nepaliExpenseKeywords) {
      if (original.contains(kw)) matched.add(kw);
    }
    // Check Roman Nepali expense
    for (final kw in _romanNepaliExpenseKeywords) {
      if (lower.contains(kw)) matched.add(kw);
    }
    // Check English expense
    for (final kw in _expenseKeywords) {
      if (lower.contains(kw)) matched.add(kw);
    }

    if (matched.isNotEmpty) return _TypeResult(false, true, matched);

    // Fallback: fuzzy match on type keywords (catches ASR near-misses)
    final fuzzyResult = _fuzzyTypeDetect(lower);
    if (fuzzyResult != null) return fuzzyResult;

    return const _TypeResult(null, false, []);
  }

  // Fuzzy type detection for words that are close but not exact
  _TypeResult? _fuzzyTypeDetect(String lower) {
    final tokens = lower.split(RegExp(r'\s+'));
    const expenseFuzzy = ['spent', 'paid', 'bought', 'kharcha', 'tiryo'];
    const incomeFuzzy  = ['salary', 'received', 'earned', 'aayo', 'paayo'];

    for (final token in tokens) {
      for (final kw in incomeFuzzy) {
        if (StringSimilarity.compareTwoStrings(token, kw) >= 0.75) {
          return _TypeResult(true, true, [token]);
        }
      }
      for (final kw in expenseFuzzy) {
        if (StringSimilarity.compareTwoStrings(token, kw) >= 0.75) {
          return _TypeResult(false, true, [token]);
        }
      }
    }
    return null;
  }

  // ─── Strip matched keywords and amount from text ──────────────────────────
  _Dual _stripMatched(String original, String lower, List<String> keywords) {
    var lo = lower;
    var orig = original;

    final amountMatch =
        amountRegex.firstMatch(orig)?.group(0) ??
        amountRegex.firstMatch(lo)?.group(0);
    if (amountMatch != null) {
      orig = orig.replaceFirst(amountMatch, ' ');
      lo   = lo.replaceFirst(amountMatch.toLowerCase(), ' ');
    }

    for (final kw in keywords) {
      orig = orig.replaceFirst(kw, ' ');
      lo   = lo.replaceFirst(kw.toLowerCase(), ' ');
    }

    // Also strip currency words
    lo = lo
        .replaceAll(RegExp(r'\b(rupees?|rs\.?|npr|rупैयाँ)\b', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
    orig = orig
        .replaceAll(RegExp(r'\b(rupees?|rs\.?|npr)\b', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();

    return _Dual(lo.trim(), orig.trim());
  }

  // ─── Category matching ────────────────────────────────────────────────────
  _CategoryResult _matchCategory(String lower, String original, List<Category> categories) {
    if (categories.isEmpty) return const _CategoryResult(null, 0.0, null);

    final noise = {..._noiseWordsEn, ..._noiseWordsNe, ..._noiseWordsRoman};
    final loTokens   = lower.split(RegExp(r'\s+')).where((t) => t.length > 1 && !noise.contains(t)).toList();
    final origTokens = original.split(RegExp(r'\s+', unicode: true)).where((t) => t.length > 1 && !noise.contains(t)).toList();

    for (final cat in categories) {
      final title = cat.title;
      if (title == null) continue;

      // Exact category name match
      if (lower.contains(title.toLowerCase())) {
        return _CategoryResult(title, 1.0, title.toLowerCase());
      }

      // Devanagari keyword match
      final neKws = _nepaliCategoryKeywords[title] ?? [];
      for (final kw in neKws) {
        if (original.contains(kw)) return _CategoryResult(title, 0.95, kw);
      }

      // Roman Nepali keyword match
      final rnKws = _romanNepaliCategoryKeywords[title] ?? [];
      for (final kw in rnKws) {
        if (lower.contains(kw)) return _CategoryResult(title, 0.90, kw);
      }

      // English keyword match
      final enKws = _enCategoryKeywords[title] ?? [];
      for (final kw in enKws) {
        if (lower.contains(kw)) return _CategoryResult(title, 0.90, kw);
      }
    }

    // Fuzzy token-level fallback across all category keyword lists
    String? bestCat;
    double bestScore = 0.0;
    String? bestToken;

    for (final cat in categories) {
      final title = cat.title;
      if (title == null) continue;
      final catLower = title.toLowerCase();

      // Check against category name
      for (final token in [...loTokens, ...origTokens]) {
        final score = StringSimilarity.compareTwoStrings(token, catLower);
        if (score > bestScore && score >= 0.45) {
          bestScore = score;
          bestCat   = title;
          bestToken = token;
        }
      }

      // Check against all keyword lists for this category
      final allKws = [
        ...(_enCategoryKeywords[title] ?? []),
        ...(_romanNepaliCategoryKeywords[title] ?? []),
      ];
      for (final token in loTokens) {
        for (final kw in allKws) {
          final score = StringSimilarity.compareTwoStrings(token, kw);
          if (score > bestScore && score >= 0.72) {
            bestScore = score;
            bestCat   = title;
            bestToken = token;
          }
        }
      }
    }

    return _CategoryResult(bestCat, bestScore, bestToken);
  }

  // ─── Title builder ────────────────────────────────────────────────────────
  String? _buildTitle(String lower, String original, String? categoryToken) {
    final noise = {..._noiseWordsEn, ..._noiseWordsNe, ..._noiseWordsRoman};
    var work = original;

    if (categoryToken != null) {
      work = work.replaceFirst(
        RegExp(RegExp.escape(categoryToken), caseSensitive: false, unicode: true),
        ' ',
      );
    }

    final words = work
        .split(RegExp(r'\s+', unicode: true))
        .where((w) => w.length > 1 && !noise.contains(w.toLowerCase()))
        .toList();

    if (words.isEmpty) return categoryToken;
    return words.take(5).join(' ').trim();
  }
}

// ─── ASR mishearing corrections map ─────────────────────────────────────────
const _asrCorrections = <String, String>{
  // English mishearings
  'cause':       'cash',
  'coarse':      'cash',
  'cars':        'cash',
  'payed':       'paid',
  'spen':        'spent',
  'expend':      'spent',
  'won':         'one',
  'fiver':       '5',
  'tenner':      '10',
  'rupee':       'rupees',
  // Roman Nepali mishearings
  'karcha':      'kharcha',
  'cargo':       'kharcha',
  'tayro':       'tiryo',
  'aio':         'aayo',
  'ayo':         'aayo',
  'talo':        'talob',
};

// ─── Helper classes ───────────────────────────────────────────────────────────
class _TypeResult {
  final bool? isIncome;
  final bool hasKeyword;
  final List<String> matchedKeywords;
  const _TypeResult(this.isIncome, this.hasKeyword, this.matchedKeywords);
}

class _CategoryResult {
  final String? categoryTitle;
  final double score;
  final String? matchedToken;
  const _CategoryResult(this.categoryTitle, this.score, this.matchedToken);
}

class _Dual {
  final String lower;
  final String original;
  const _Dual(this.lower, this.original);
}