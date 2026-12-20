class DetectedQuantity {
  final int count;
  final String unit;

  const DetectedQuantity({required this.count, required this.unit});
}

class QuantityDetector {
  static final RegExp _pattern = RegExp(
    r'\b(\d+)\s*(glasses?|glass|cups?|cup|bottles?|bottle|liters?|litres?|l|pages?|page|chapters?|chapter|reps?|rep|sets?|set|steps?|step|pushups?|squats?|rounds?|times?|x|km|miles?|tasks?|emails?|calls?|rakat|rakats|parah|sipara|certificates?|assignments?|lectures?|videos?|modules?|lessons?|topics?|slides?|questions?|problems?|hours?|hrs?|hr)\b',
    caseSensitive: false,
  );

  static final RegExp _durationPattern = RegExp(
    r'\b(\d+)\s*(hours?|hrs?|hr|minutes?|mins?|min)\b',
    caseSensitive: false,
  );

  /// Detects patterns like "Drink 5 glass water" or "Read 20 pages".
  static DetectedQuantity? detectFromTitle(String title) {
    final match = _pattern.firstMatch(title.trim());
    if (match == null) return null;
    final count = int.tryParse(match.group(1) ?? '');
    if (count == null || count < 2 || count > 100000) return null;
    final rawUnit = (match.group(2) ?? 'times').toLowerCase();
    return DetectedQuantity(count: count, unit: rawUnit);
  }

  /// Detects duration patterns like "1 hour", "30 min", "2 hrs".
  static int? detectDurationMinutes(String title) {
    final match = _durationPattern.firstMatch(title.trim());
    if (match == null) return null;
    final value = int.tryParse(match.group(1) ?? '');
    if (value == null || value <= 0) return null;
    final unit = (match.group(2) ?? '').toLowerCase();
    if (unit.startsWith('h')) {
      return (value * 60).clamp(5, 720);
    }
    return value.clamp(5, 720);
  }

  static String formatDuration(int minutes) {
    if (minutes <= 0) return '';
    if (minutes < 60) return '${minutes}m';
    final hrs = minutes ~/ 60;
    final rem = minutes % 60;
    if (rem == 0) return '${hrs}h';
    return '${hrs}h ${rem}m';
  }
}
