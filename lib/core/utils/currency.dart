class Currency {
  /// 1500000 -> "Gs. 1.500.000"
  static String format(num value) {
    final n = value.round();
    final s = n.abs().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return 'Gs. ${n < 0 ? '-' : ''}${b.toString()}';
  }

  /// "Gs. 1.500.000" -> 1500000
  static num? parse(String text) {
    final clean = text.replaceAll(RegExp(r'[^\d]'), '');
    if (clean.isEmpty) return null;
    return num.tryParse(clean);
  }
}