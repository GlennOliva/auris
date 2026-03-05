// progress_models.dart

// For SessionSummary (Day 1 to Day 7)
class SessionSummary {
  final String id;
  final DateTime startedAt;
  final String title;
  final String modeLabel;

  SessionSummary({
    required this.id,
    required this.startedAt,
    required this.title,
    required this.modeLabel,
  });

  Map<String, dynamic> toJson() => {
    "id": id,
    "startedAt": startedAt.toIso8601String(),
    "title": title,
    "modeLabel": modeLabel,
  };

  static SessionSummary fromJson(Map<String, dynamic> json) {
    return SessionSummary(
      id: json["id"] as String,
      startedAt: DateTime.parse(json["startedAt"] as String),
      title: json["title"] as String,
      modeLabel: json["modeLabel"] as String,
    );
  }
}

// For ProgressEntry (Test related: Pre/Post)
class ProgressEntry {
  final String id;
  final DateTime createdAt;
  final ProgressType type;
  final double percent;
  final String label;
  final String comments;
  final int? dayNumber;
  final String? testName;

  ProgressEntry({
    required this.id,
    required this.createdAt,
    required this.type,
    required this.percent,
    required this.label,
    required this.comments,
    this.dayNumber,
    this.testName,
  });

  Map<String, dynamic> toJson() => {
    "id": id,
    "createdAt": createdAt.toIso8601String(),
    "type": type.name,
    "percent": percent,
    "label": label,
    "comments": comments,
    "dayNumber": dayNumber,
    "testName": testName,
  };

  static ProgressEntry fromJson(Map<String, dynamic> json) {
    return ProgressEntry(
      id: json["id"] as String,
      createdAt: DateTime.parse(json["createdAt"] as String),
      type: ProgressType.values.firstWhere((e) => e.name == json["type"]),
      percent: json["percent"] as double,
      label: json["label"] as String,
      comments: json["comments"] as String,
      dayNumber: json["dayNumber"] as int?,
      testName: json["testName"] as String?,
    );
  }
}

enum ProgressType { practice, pretest, posttest }
