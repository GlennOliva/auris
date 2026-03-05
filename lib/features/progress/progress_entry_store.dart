import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'progress_models.dart';

class ProgressEntryStore {
  static const _key = 'auris_progress_entries_v1';

  Future<List<ProgressEntry>> loadAll() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_key);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    final list = decoded
        .map((e) => ProgressEntry.fromJson(e as Map<String, dynamic>))
        .toList();

    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> add(ProgressEntry entry) async {
    final list = await loadAll();
    list.insert(0, entry);

    final sp = await SharedPreferences.getInstance();
    final raw = jsonEncode(list.map((e) => e.toJson()).toList());
    await sp.setString(_key, raw);
  }

  Future<void> clear() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_key);
  }

  Future<({double? pre, double? post, double? improvement})> analytics() async {
    final all = await loadAll();

    ProgressEntry? preEntry;
    ProgressEntry? postEntry;

    for (final e in all) {
      if (preEntry == null && e.type == ProgressType.pretest) preEntry = e;
      if (postEntry == null && e.type == ProgressType.posttest) postEntry = e;
      if (preEntry != null && postEntry != null) break;
    }

    final pre = preEntry?.percent;
    final post = postEntry?.percent;
    final improvement = (pre != null && post != null) ? (post - pre) : null;

    return (pre: pre, post: post, improvement: improvement);
  }
}
