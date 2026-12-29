class Formatters {
  static String duration(double seconds) {
    final clamped = seconds < 0 ? 0.0 : seconds;
    final total = clamped.round();
    final mins = total ~/ 60;
    final secs = total % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  static String percent(double value) {
    final pct = (value * 100.0).clamp(0.0, 100.0).round();
    return '$pct%';
  }

  static String fileSize(int? bytes) {
    if (bytes == null || bytes <= 0) return '—';
    const kb = 1024.0;
    const mb = kb * 1024.0;
    if (bytes >= mb) {
      return '${(bytes / mb).toStringAsFixed(1)} MB';
    }
    return '${(bytes / kb).toStringAsFixed(0)} KB';
  }

  static String throwCategoryUz(String category) {
    switch (category) {
      case 'shoulder_throw':
        return 'Yelkaning ustidan tashlash (brasok)';
      case 'hip_throw':
        return 'Belbog‘dan / yonbosh tashlash';
      case 'leg_sweep':
        return 'Oyoqdan chalish';
      case 'lift_throw':
        return 'Ko‘tarib tashlash';
      case 'counter_throw':
        return 'Qarshi usul';
      default:
        return category.replaceAll('_', ' ');
    }
  }
}
