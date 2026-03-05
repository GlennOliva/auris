import 'dart:convert';
import 'package:flutter/material.dart';
import '../progress/progress_store.dart';
import '../progress/progress_models.dart';
import '../../theme/auris_theme.dart';

class ProfileProgressScreen extends StatefulWidget {
  const ProfileProgressScreen({super.key});

  @override
  State<ProfileProgressScreen> createState() => _ProfileProgressScreenState();
}

class _ProfileProgressScreenState extends State<ProfileProgressScreen> {
  final store = ProgressStore();
  bool loading = true;
  List<ProgressEntry> entries = [];
  double? pre;
  double? post;
  double? improvement;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await store.load();
    final a = await store.analytics();
    setState(() {
      entries = (all as List).cast<ProgressEntry>();
      pre = a.pre;
      post = a.post;
      improvement = a.improvement;
      loading = false;
    });
  }

  String _dateKey(DateTime d) =>
      "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Profile Progress Summary"),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              await store.clear();
              await _load();
            },
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : entries.isEmpty
          ? Center(
              child: Text(
                "No progress yet.\nDo Practice Day 1–7 or Pre/Post test first.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withOpacity(0.7)),
              ),
            )
          : SingleChildScrollView(
              // Allow vertical scrolling
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _analyticsCard(),
                    const SizedBox(height: 12),
                    _tableCard(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _analyticsCard() {
    final preText = pre == null ? "--" : "${pre!.toStringAsFixed(1)}%";
    final postText = post == null ? "--" : "${post!.toStringAsFixed(1)}%";
    final impText = improvement == null
        ? "--"
        : (improvement! >= 0
              ? "+${improvement!.toStringAsFixed(1)}"
              : improvement!.toStringAsFixed(1));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Pre/Post Analytics",
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            const SizedBox(height: 10),
            // Use Wrap instead of Row
            Wrap(
              spacing: 10, // Space between items
              runSpacing: 6, // Space between rows
              children: [
                _pill("Pre-test: $preText"),
                _pill("Post-test: $postText"),
                _pill("Improvement: $impText"),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tableCard() {
    // group by date
    final grouped = <String, List<ProgressEntry>>{};
    for (final e in entries) {
      final k = _dateKey(e.createdAt);
      grouped.putIfAbsent(k, () => []);
      grouped[k]!.add(e);
    }

    final keys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Summary Table",
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              // Horizontal scroll for DataTable
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 44,
                dataRowMinHeight: 56,
                dataRowMaxHeight: 92, // increase if you want more lines
                columns: const [
                  DataColumn(label: Text("Date")),
                  DataColumn(label: Text("Practice Mode")),
                  DataColumn(label: Text("Do Pitch Test")),
                ],
                rows: keys.map((k) {
                  final list = grouped[k]!;
                  final practice = list
                      .where((e) => e.type == ProgressType.practice)
                      .toList();
                  final tests = list
                      .where(
                        (e) =>
                            e.type == ProgressType.pretest ||
                            e.type == ProgressType.posttest,
                      )
                      .toList();

                  return DataRow(
                    cells: [
                      DataCell(Text(k)),
                      DataCell(_cellList(practice, isPractice: true)),
                      DataCell(_cellList(tests, isPractice: false)),
                    ],
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "Tap a row item below to see comments.",
              style: TextStyle(color: Colors.white.withOpacity(0.65)),
            ),
            const SizedBox(height: 8),
            ...entries.map(_entryCard),
          ],
        ),
      ),
    );
  }

  Widget _cellList(List<ProgressEntry> list, {required bool isPractice}) {
    if (list.isEmpty) {
      return Text("--", style: TextStyle(color: Colors.white.withOpacity(0.6)));
    }

    // Build multi-line string
    final lines = list.take(3).map((e) {
      final name = isPractice
          ? "Day ${e.dayNumber ?? '-'}"
          : (e.testName ?? "Test");
      return "$name: ${e.percent.toStringAsFixed(0)}%";
    }).toList();

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: 140,
      ), // helps layout stability
      child: Text(
        lines.join("\n"),
        maxLines: 3, // ✅ prevents overflow
        overflow: TextOverflow.ellipsis,
        softWrap: true,
        style: const TextStyle(fontSize: 13, height: 1.2),
      ),
    );
  }

  Widget _entryCard(ProgressEntry e) {
    final date = "${e.createdAt.month}/${e.createdAt.day}/${e.createdAt.year}";
    final title = e.type == ProgressType.practice
        ? "Day ${e.dayNumber ?? '-'} Practice Score"
        : "${e.testName ?? 'Test'} Score";

    return Card(
      child: ListTile(
        title: Text("$title: ${e.label} ${e.percent.toStringAsFixed(0)}%"),
        subtitle: Text("Date: $date"),
        trailing: const Icon(Icons.notes),
        onTap: () {
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: Text(title),
              content: Text("Date: $date\n\nComments:\n${e.comments}"),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("OK"),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _pill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AurisTheme.gold.withOpacity(0.12),
        border: Border.all(color: AurisTheme.gold.withOpacity(0.35)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }
}
