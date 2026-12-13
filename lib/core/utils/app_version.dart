/// Compares app versions such as "1.2.3" or "1.2.3+45" (name + build number).
///
/// Returns a negative number when [a] is older than [b], 0 when equal and a
/// positive number when [a] is newer. Missing parts count as 0 ("1.2" == "1.2.0").
/// The build number (after "+") only matters when the names are equal.
int compareVersions(String a, String b) {
  final pa = _Parsed(a), pb = _Parsed(b);
  final n = pa.parts.length > pb.parts.length
      ? pa.parts.length
      : pb.parts.length;
  for (var i = 0; i < n; i++) {
    final x = i < pa.parts.length ? pa.parts[i] : 0;
    final y = i < pb.parts.length ? pb.parts[i] : 0;
    if (x != y) return x < y ? -1 : 1;
  }
  if (pa.build != pb.build) return pa.build < pb.build ? -1 : 1;
  return 0;
}

class _Parsed {
  _Parsed(String raw) {
    final s = raw.trim().replaceFirst(RegExp(r'^[vV]'), '');
    final plus = s.indexOf('+');
    final name = plus >= 0 ? s.substring(0, plus) : s;
    build = plus >= 0 ? (int.tryParse(s.substring(plus + 1)) ?? 0) : 0;
    parts = [
      for (final p in name.split('.'))
        int.tryParse(RegExp(r'^\d+').stringMatch(p) ?? '') ?? 0,
    ];
  }
  late final List<int> parts;
  late final int build;
}
