class SessionSummary {
  final String id;
  final DateTime startedAt;
  final int durationSec;
  final double accuracyPercent;
  final String label; // Excellent/Great/Needs Work
  final String mode; // Warmup / MIDI Song
  final String title; // song name or warmup name

  SessionSummary({
    required this.id,
    required this.startedAt,
    required this.durationSec,
    required this.accuracyPercent,
    required this.label,
    required this.mode,
    required this.title,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'startedAt': startedAt.toIso8601String(),
    'durationSec': durationSec,
    'accuracyPercent': accuracyPercent,
    'label': label,
    'mode': mode,
    'title': title,
  };

  static SessionSummary fromJson(Map<String, dynamic> j) => SessionSummary(
    id: j['id'],
    startedAt: DateTime.parse(j['startedAt']),
    durationSec: j['durationSec'],
    accuracyPercent: (j['accuracyPercent'] as num).toDouble(),
    label: j['label'],
    mode: j['mode'],
    title: j['title'],
  );
}
