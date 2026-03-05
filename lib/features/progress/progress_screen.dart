import 'dart:async';
import 'dart:math';
import 'package:auris_app/features/progress/camera_monitored_judge_pitch_screen.dart';
import 'package:flutter/material.dart';
import '../../theme/auris_theme.dart';
import '../progress/progress_store.dart';
import '../progress/progress_models.dart';

enum TrialKind { practiceDay, preTest, postTest }

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  static const List<String> _days = [
    "Day 1",
    "Day 2",
    "Day 3",
    "Day 4",
    "Day 5",
    "Day 6",
    "Day 7",
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Do Pitch Test')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _sectionHeader(
            title: "Practice Mode",
            subtitle: "Choose Day 1–Day 7. Each day is ONE TRIAL only",
          ),
          const SizedBox(height: 10),
          ..._days.map((day) {
            return Card(
              child: ListTile(
                title: Text(day),
                subtitle: Text(
                  "One trial only • Warmup piano 'Do' 3–5 mins • Judge 5 seconds",
                  style: TextStyle(color: Colors.white.withOpacity(0.65)),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  // Passing day as title and modeLabel as "Practice Mode"
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StartTrialScreen(
                        kind: TrialKind.practiceDay,
                        title: day,
                      ),
                    ),
                  );
                },
              ),
            );
          }),

          const SizedBox(height: 18),

          _sectionHeader(
            title: "Do Pitch Test",
            subtitle: "Choose Pre-test or Post-test. Each is ONE TRIAL only.",
          ),
          const SizedBox(height: 10),

          Card(
            child: ListTile(
              title: const Text("Pre-test"),
              subtitle: Text(
                "One trial only • Countdown • Judge 5 seconds",
                style: TextStyle(color: Colors.white.withOpacity(0.65)),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                // Navigate to CameraMonitoredJudgePitchScreen for Pre-test
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CameraMonitoredJudgePitchScreen(
                      title: "Pre-test", // Pre-test as title
                      modeLabel: "PRE-TEST", // Mode label for pre-test
                    ),
                  ),
                );
              },
            ),
          ),
          Card(
            child: ListTile(
              title: const Text("Post-test"),
              subtitle: Text(
                "One trial only • Countdown • Judge 5 seconds",
                style: TextStyle(color: Colors.white.withOpacity(0.65)),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                // Navigate to CameraMonitoredJudgePitchScreen for Post-test
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CameraMonitoredJudgePitchScreen(
                      title: "Post-test", // Post-test as title
                      modeLabel: "POST-TEST", // Mode label for post-test
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _sectionHeader({required String title, required String subtitle}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF121218),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AurisTheme.gold.withOpacity(0.20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(color: Colors.white.withOpacity(0.70)),
          ),
        ],
      ),
    );
  }
}

class StartTrialScreen extends StatelessWidget {
  final TrialKind kind;
  final String title;

  const StartTrialScreen({super.key, required this.kind, required this.title});

  String get _modeLabel {
    switch (kind) {
      case TrialKind.practiceDay:
        return "Practice Mode";
      case TrialKind.preTest:
        return "PRE-TEST";
      case TrialKind.postTest:
        return "POST-TEST";
    }
  }

  String get _startButtonText {
    switch (kind) {
      case TrialKind.practiceDay:
        return "Start Practice Mode";
      case TrialKind.preTest:
        return "Start PRE-TEST";
      case TrialKind.postTest:
        return "Start POST-TEST";
    }
  }

  String get _oneTrialText {
    return "This section is ONE TRIAL only.";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _modeLabel,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _oneTrialText,
                      style: TextStyle(color: Colors.white.withOpacity(0.75)),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      (kind == TrialKind.practiceDay)
                          ? "Flow: Ready? → Piano 'Do' warmup (3–5 mins) → Countdown → Judge 5 seconds"
                          : "Flow: Ready? → Countdown → Judge 5 seconds",
                      style: TextStyle(color: Colors.white.withOpacity(0.65)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final yes = await _showReadyDialog(context);
                  if (!yes) {
                    // "No" → return to HOME interface (assumes Home is first route)
                    Navigator.of(context).popUntil((r) => r.isFirst);
                    return;
                  }

                  if (kind == TrialKind.practiceDay) {
                    // Warmup first (no microphone yet)
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PianoWarmupScreen(
                          title: title,
                          onWarmupDone: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => JudgePitchScreen(
                                  title: title,
                                  modeLabel: _modeLabel,
                                  startMicAfterCountdown: true,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  } else {
                    // Pre/Post test: microphone will start after countdown (simulated)
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => JudgePitchScreen(
                          title: title,
                          modeLabel: _modeLabel,
                          startMicAfterCountdown: true,
                        ),
                      ),
                    );
                  }
                },
                child: Text(_startButtonText),
              ),
            ),

            const SizedBox(height: 10),
            Text(
              "Grading: 🔴 0–30 • 🟠 31–50 • 🟡 51–79 • 🟢 80–100",
              style: TextStyle(color: Colors.white.withOpacity(0.65)),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _showReadyDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Ready to start?"),
        content: Text("Are you ready to start this $_modeLabel?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("No"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Yes"),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

class PianoWarmupScreen extends StatefulWidget {
  final String title;
  final VoidCallback onWarmupDone;

  const PianoWarmupScreen({
    super.key,
    required this.title,
    required this.onWarmupDone,
  });

  @override
  State<PianoWarmupScreen> createState() => _PianoWarmupScreenState();
}

class _PianoWarmupScreenState extends State<PianoWarmupScreen> {
  Timer? _timer;
  int _remainingSec =
      180; // default 3 minutes (you can change to 300 for 5 mins)

  // If you want fast testing, set this to true
  static const bool _devFast = false;

  @override
  void initState() {
    super.initState();
    if (_devFast) _remainingSec = 10;

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _remainingSec--);
      if (_remainingSec <= 0) {
        t.cancel();
        widget.onWarmupDone();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmt(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return "$m:$s";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("${widget.title} • Warmup")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Piano Reference (Do)",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Practice while the piano plays the key “Do”.\n"
                      "After this warmup, your voice will be judged (5 seconds).",
                      style: TextStyle(color: Colors.white.withOpacity(0.75)),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Time remaining: ${_fmt(_remainingSec)}",
                      style: TextStyle(
                        color: AurisTheme.gold.withOpacity(0.95),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // "Online piano" placeholder UI (no extra packages)
            Expanded(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF121218),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AurisTheme.gold.withOpacity(0.25),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        "ONLINE PIANO (Placeholder)",
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "Imagine the 'Do' key is being played continuously.",
                        style: TextStyle(color: Colors.white.withOpacity(0.70)),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      _fakePianoKey(),
                      const SizedBox(height: 14),
                      Text(
                        "Tip: You can later replace this with a real piano audio/WebView.",
                        style: TextStyle(color: Colors.white.withOpacity(0.55)),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  // allow user to skip warmup (optional)
                  widget.onWarmupDone();
                },
                child: const Text("Skip Warmup (optional)"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fakePianoKey() {
    return Container(
      width: 180,
      height: 90,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withOpacity(0.12)),
        boxShadow: [
          BoxShadow(
            blurRadius: 18,
            spreadRadius: 1,
            color: AurisTheme.gold.withOpacity(0.15),
          ),
        ],
      ),
      child: const Text(
        "DO",
        style: TextStyle(
          color: Colors.black,
          fontSize: 28,
          fontWeight: FontWeight.w900,
          letterSpacing: 2,
        ),
      ),
    );
  }
}

class JudgePitchScreen extends StatefulWidget {
  final String title;
  final String modeLabel;
  final bool startMicAfterCountdown;

  const JudgePitchScreen({
    super.key,
    required this.title,
    required this.modeLabel,
    required this.startMicAfterCountdown,
  });

  @override
  State<JudgePitchScreen> createState() => _JudgePitchScreenState();
}

class _JudgePitchScreenState extends State<JudgePitchScreen> {
  Timer? _timer;

  int _countdown = 5;
  int _judgeRemaining = 5;

  bool _inCountdown = true;
  bool _judging = false;
  bool _done = false;

  double? _score; // 0..100
  String? _label;
  String? _desc;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _inCountdown = true;
    _judging = false;
    _done = false;
    _countdown = 5;

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;

      setState(() => _countdown--);

      if (_countdown <= 0) {
        t.cancel();
        _startJudging();
      }
    });
  }

  void _startJudging() {
    _inCountdown = false;
    _judging = true;
    _judgeRemaining = 5;

    // NOTE: This is where REAL microphone/pitch detection would start.
    // For now: simulated judging.
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;

      setState(() => _judgeRemaining--);

      if (_judgeRemaining <= 0) {
        t.cancel();
        _finish();
      }
    });
  }

  void _finish() async {
    final rng = Random();
    final score = (rng.nextDouble() * 100.0);

    final g = _grade(score);

    setState(() {
      _score = score;
      _label = g.$1;
      _desc = g.$2;
      _judging = false;
      _done = true;
    });

    // Save practice result (Day 1..7 from title like "Day 3")
    final dayNumber = int.tryParse(
      widget.title.replaceAll(RegExp(r'[^0-9]'), ''),
    );

    final store = ProgressStore();
    await store.add(
      ProgressEntry(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        createdAt: DateTime.now(),
        type: ProgressType.practice,
        dayNumber: dayNumber,
        percent: score,
        label: g.$1,
        comments: g.$2,
      ),
    );
  }

  (String, String) _grade(double percent) {
    if (percent <= 30) {
      return (
        "🔴 Incorrect (0%–30%)",
        "Mostly off-key. Cannot maintain tonal center. Very limited pitch control.",
      );
    }
    if (percent <= 50) {
      return (
        "🟠 Struggling (31%–50%)",
        "Frequent pitch errors. Often flat or sharp. Difficulty staying in key.",
      );
    }
    if (percent <= 79) {
      return (
        "🟡 Developing (51%–79%)",
        "Some correct notes but inconsistent. Noticeable pitch slips. Needs improvement.",
      );
    }
    return (
      "🟢 Acceptable (80%–100%)",
      "Mostly accurate pitch. Maintains key throughout performance. Minor errors only.",
    );
  }

  @override
  Widget build(BuildContext context) {
    final scoreText = _score == null ? "--" : "${_score!.toStringAsFixed(1)}%";

    return Scaffold(
      appBar: AppBar(title: Text("${widget.title} • ${widget.modeLabel}")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.modeLabel,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _inCountdown
                          ? "Heads-up: your voice will be judged after the countdown."
                          : _judging
                          ? "Judging your 'Do' now for 5 seconds..."
                          : "Result ready.",
                      style: TextStyle(color: Colors.white.withOpacity(0.70)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            Expanded(
              child: Center(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF121218),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AurisTheme.gold.withOpacity(0.25),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_inCountdown) ...[
                        Text(
                          "Starting in",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.70),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "$_countdown",
                          style: TextStyle(
                            fontSize: 56,
                            fontWeight: FontWeight.w900,
                            color: AurisTheme.gold,
                          ),
                        ),
                      ] else if (_judging) ...[
                        Text(
                          "Listening…",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.70),
                          ),
                        ),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: (5 - _judgeRemaining) / 5,
                          minHeight: 10,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "Time: $_judgeRemaining s",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.70),
                          ),
                        ),
                      ] else ...[
                        Text(
                          "Score",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.70),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          scoreText,
                          style: TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w900,
                            color: AurisTheme.gold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (_label != null)
                          Text(
                            _label!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        const SizedBox(height: 8),
                        if (_desc != null)
                          Text(
                            _desc!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.70),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            if (_done) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    // back to list screen
                    Navigator.pop(context);
                  },
                  child: const Text("Done"),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    // go home interface
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  },
                  child: const Text("Back to Home"),
                ),
              ),
            ] else ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    // cancel and go home
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  },
                  child: const Text("Cancel"),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
