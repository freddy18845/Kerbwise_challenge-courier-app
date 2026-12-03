/// Money is held as whole pence so that sums and comparisons are exact.
/// Accepts what the API sends (a number such as 40 or 147.5, or a string such
/// as "110.00") and what a courier types ("40", "40.5", "£40.50").
/// Returns null for anything that is not an amount with at most 2 decimals.
int? parsePence(Object? value) {
  if (value == null) return null;
  if (value is int) return value < 0 ? null : value * 100;
  if (value is double) {
    return (value.isNaN || value.isInfinite || value < 0)
        ? null
        : (value * 100).round();
  }
  if (value is String) {
    final s = value.trim().replaceAll('£', '').trim();
    final m = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(s);
    if (m == null) return null;
    final pounds = int.parse(m.group(1)!);
    final frac = (m.group(2) ?? '0').padRight(2, '0');
    return pounds * 100 + int.parse(frac);
  }
  return null;
}

String formatPence(int pence) =>
    '£${pence ~/ 100}.${(pence % 100).toString().padLeft(2, '0')}';

/// For headline numbers: £2,450 (no pence when there are none), £2,450.50.
String formatPounds(int pence) {
  final pounds = pence ~/ 100;
  final p = pence % 100;
  final grouped = pounds
      .toString()
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return p == 0 ? '£$grouped' : '£$grouped.${p.toString().padLeft(2, '0')}';
}