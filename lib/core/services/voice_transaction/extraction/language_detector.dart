class LanguageDetector {
  // Devanagari Unicode block U+0900–U+097F
  static final _devanagari = RegExp(r'[\u0900-\u097F]');

  static String detect(String text) {
    if (text.isEmpty) return 'en-US';
    final devCount = _devanagari.allMatches(text).length;
    return (devCount / text.length) > 0.20 ? 'ne-NP' : 'en-US';
  }
}