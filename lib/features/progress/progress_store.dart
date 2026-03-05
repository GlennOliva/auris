import 'dart:convert';
import 'package:auris_app/features/progress/progress_models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart' hide SessionSummary;

class ProgressStore {
  static const _key = 'auris_session_history_v1';

  Future<List<dynamic>> load() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_key);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) {
      // Check if the data belongs to a SessionSummary or ProgressEntry
      if (e['type'] == null) {
        // If type is null, it's a SessionSummary
        return SessionSummary.fromJson(e as Map<String, dynamic>);
      } else {
        // If type exists, it's a ProgressEntry
        return ProgressEntry.fromJson(e as Map<String, dynamic>);
      }
    }).toList()..sort(
      (a, b) => b is ProgressEntry
          ? b.createdAt.compareTo((a as ProgressEntry).createdAt)
          : (b as SessionSummary).startedAt.compareTo(
              (a as SessionSummary).startedAt,
            ),
    );
  }

  Future<void> add(dynamic entry) async {
    final list = await load();
    list.insert(0, entry); // Insert new entry at the beginning

    final sp = await SharedPreferences.getInstance();
    final raw = jsonEncode(list.map((e) => e.toJson()).toList());
    await sp.setString(_key, raw);
  }

  Future<void> clear() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_key);
  }

  /// Analytics: latest pre + latest post + improvement
  Future<({double? pre, double? post, double? improvement})> analytics() async {
    final all = await load();
    final pre =
        all.firstWhere(
              (e) => e is ProgressEntry && e.type == ProgressType.pretest,
              orElse: () => nullEntry,
            )
            as ProgressEntry?;

    final post =
        all.firstWhere(
              (e) => e is ProgressEntry && e.type == ProgressType.posttest,
              orElse: () => nullEntry,
            )
            as ProgressEntry?;

    final preV = pre?.percent;
    final postV = post?.percent;

    final imp = (preV != null && postV != null) ? (postV - preV) : null;

    return (pre: preV, post: postV, improvement: imp);
  }
}

final nullEntry = ProgressEntry(
  id: "_null",
  createdAt: DateTime.fromMillisecondsSinceEpoch(0),
  type: ProgressType.practice,
  percent: 0,
  label: "",
  comments: "",
);
