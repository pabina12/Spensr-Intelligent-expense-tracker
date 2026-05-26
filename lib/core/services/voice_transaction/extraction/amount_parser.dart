import 'dart:math';

final amountRegex = RegExp(
  r'(?:[₹\u0930\u0941\u0930\u0942\$£€¥])\s*(\d[\d,]*(?:\.\d+)?)'
  r'|(\d[\d,]*(?:\.\d+)?)\s*'
  r'(?:dollars?|rupees?|rs\.?|npr|usd|gbp|eur|bucks?'
  r'|\u0930\u0941\u092a\u0948\u092f\u093e\u0901'
  r'|\u0930\u0941\u092a\u093f\u092f\u093e'
  r'|\u0930\u0941\.?|\u0930\u0942\.?)\b',
  caseSensitive: false,
  unicode: true,
);

const nepaliWordValues = <String, int>{
  'शून्य': 0,
  'एक': 1, 'दुई': 2, 'तीन': 3, 'चार': 4, 'पाँच': 5,
  'छ': 6, 'सात': 7, 'आठ': 8, 'नौ': 9, 'दस': 10,
  'एघार': 11, 'बाह्र': 12, 'तेह्र': 13, 'चौध': 14,
  'पन्ध्र': 15, 'सोह्र': 16, 'सत्र': 17, 'अठार': 18,
  'उन्नाइस': 19, 'बीस': 20, 'पच्चीस': 25, 'तीस': 30,
  'पैंतीस': 35, 'चालीस': 40, 'पचास': 50, 'साठी': 60,
  'सत्तरी': 70, 'असी': 80, 'नब्बे': 90,
  'सय': 100, 'हजार': 1000, 'लाख': 100000, 'करोड': 10000000,
};

const englishWordValues = <String, int>{
  'zero': 0, 'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5,
  'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10,
  'eleven': 11, 'twelve': 12, 'thirteen': 13, 'fourteen': 14,
  'fifteen': 15, 'sixteen': 16, 'seventeen': 17, 'eighteen': 18,
  'nineteen': 19, 'twenty': 20, 'thirty': 30, 'forty': 40,
  'fifty': 50, 'sixty': 60, 'seventy': 70, 'eighty': 80,
  'ninety': 90, 'hundred': 100, 'thousand': 1000,
  'lakh': 100000, 'lac': 100000, 'million': 1000000,
};

double? parseAmount(String text) {
  final m = amountRegex.firstMatch(text);
  if (m != null) {
    final raw = (m.group(1) ?? m.group(2) ?? '').replaceAll(',', '');
    final v = double.tryParse(raw);
    if (v != null && v > 0) return v;
  }
  return _parseNepaliWords(text) ?? _parseEnglishWords(text.toLowerCase());
}

double? _parseNepaliWords(String text) {
  final words = text.split(RegExp(r'[\s,।\-]+', unicode: true));
  return _accumulate(words, nepaliWordValues);
}

double? _parseEnglishWords(String text) {
  final words = text.split(RegExp(r'\W+'));
  return _accumulate(words, englishWordValues);
}

double? _accumulate(List<String> words, Map<String, int> map) {
  double result = 0;
  double current = 0;
  bool found = false;
  for (final w in words) {
    final v = map[w.trim()];
    if (v == null) continue;
    found = true;
    if (v == 10000000) { result += (current == 0 ? 1 : current) * 10000000; current = 0; }
    else if (v == 100000) { result += (current == 0 ? 1 : current) * 100000; current = 0; }
    else if (v == 1000) { result += (current == 0 ? 1 : current) * 1000; current = 0; }
    else if (v == 100) { current = (current == 0 ? 1 : current) * 100; }
    else { current += v; }
  }
  result += current;
  return (found && result > 0) ? result : null;
}