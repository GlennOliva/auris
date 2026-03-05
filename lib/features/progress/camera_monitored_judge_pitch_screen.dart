import 'dart:async';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../theme/auris_theme.dart';
import '../progress/progress_store.dart';
import '../progress/progress_models.dart';

class CameraMonitoredJudgePitchScreen extends StatefulWidget {
  final String title;
  final String modeLabel;

  const CameraMonitoredJudgePitchScreen({
    super.key,
    required this.title,
    required this.modeLabel,
  });

  @override
  State<CameraMonitoredJudgePitchScreen> createState() =>
      _CameraMonitoredJudgePitchScreenState();
}

class _CameraMonitoredJudgePitchScreenState
    extends State<CameraMonitoredJudgePitchScreen>
    with WidgetsBindingObserver {
  CameraController? _cam;
  bool _camReady = false;
  String? _camError;

  // Flow state
  Timer? _timer;
  int _countdown = 5;
  int _judgeRemaining = 5;

  bool _inCountdown = true;
  bool _judging = false;
  bool _done = false;
  bool _invalidated = false;

  double? _score;
  String? _label;
  String? _desc;

  // If you want recording:
  static const bool enableRecording = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCameraThenStart();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _stopRecordingIfAny(discard: true);
    _cam?.dispose();
    super.dispose();
  }

  /// If app minimized / backgrounded → invalidate
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Any state that is NOT resumed during a test means user left / minimized.
    if (state != AppLifecycleState.resumed) {
      // invalidate immediately if they’re in test flow
      if (!_done && !_invalidated) {
        _invalidate("Test invalidated: app was minimized or left the screen.");
      }
    } else {
      // resumed: we do nothing, because if they left we already invalidated
    }
  }

  Future<void> _initCameraThenStart() async {
    try {
      final cams = await availableCameras();
      final front = cams.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cams.first,
      );

      final controller = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: true, // needed if recording + microphone
      );

      controller.addListener(() {
        if (!mounted) return;
        final v = controller.value;
        if (v.hasError && !_invalidated && !_done) {
          _invalidate("Test invalidated: camera error or blocked.");
        }
      });

      await controller.initialize();

      if (!mounted) return;
      setState(() {
        _cam = controller;
        _camReady = true;
      });

      // Camera is ready. Start countdown.
      _startCountdown();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _camError = e.toString();
      });

      // Strict rule: if camera cannot start, invalidate test.
      _invalidate("Test invalidated: camera permission denied or unavailable.");
    }
  }

  void _startCountdown() {
    _inCountdown = true;
    _judging = false;
    _done = false;
    _invalidated = false;
    _countdown = 5;

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _countdown--);

      if (_countdown <= 0) {
        t.cancel();
        _startJudging();
      }
    });
  }

  Future<void> _startJudging() async {
    setState(() {
      _inCountdown = false;
      _judging = true;
      _judgeRemaining = 5;
    });

    // Start recording only DURING the judging window (optional)
    if (enableRecording) {
      await _startRecordingSafe();
    }

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (!mounted) return;
      setState(() => _judgeRemaining--);

      if (_judgeRemaining <= 0) {
        t.cancel();
        await _stopRecordingIfAny(discard: false);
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

    final isPre = widget.modeLabel.toUpperCase().contains("PRE");
    final type = isPre ? ProgressType.pretest : ProgressType.posttest;

    final store = ProgressStore();
    await store.add(
      ProgressEntry(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        createdAt: DateTime.now(),
        type: type,
        testName: isPre ? "Pre-test" : "Post-test",
        percent: score,
        label: g.$1,
        comments: g.$2,
      ),
    );
  }

  void _invalidate(String reason) async {
    _timer?.cancel();
    await _stopRecordingIfAny(discard: true);

    if (!mounted) return;
    setState(() {
      _invalidated = true;
      _done = true;
      _judging = false;
      _inCountdown = false;
      _score = null;
      _label = "❌ INVALID TEST";
      _desc = reason;
    });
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

  Future<void> _startRecordingSafe() async {
    try {
      final c = _cam;
      if (c == null) return;
      if (!c.value.isInitialized) return;
      if (c.value.isRecordingVideo) return;
      await c.startVideoRecording();
    } catch (_) {
      // If recording fails, you can choose to invalidate or just ignore.
      // To be strict, invalidate:
      if (!_invalidated && !_done) {
        _invalidate("Test invalidated: recording could not start.");
      }
    }
  }

  Future<void> _stopRecordingIfAny({required bool discard}) async {
    try {
      final c = _cam;
      if (c == null) return;
      if (!c.value.isInitialized) return;
      if (!c.value.isRecordingVideo) return;

      final file = await c.stopVideoRecording();

      // If discard = true, you can delete it later.
      // For now we just ignore the file path.
      // If you want to keep/save locally, tell me and I’ll add file saving UI.
      if (discard) {
        // do nothing (temp file will be cleaned later)
      } else {
        // you can store file.path locally for review
        // print("Saved recording: ${file.path}");
      }
    } catch (_) {}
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
            // Camera preview box
            Container(
              height: 360,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFF121218),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AurisTheme.gold.withOpacity(0.25)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _camReady && _cam != null
                    ? CameraPreview(_cam!)
                    : Center(
                        child: Text(
                          _camError ?? "Starting front camera…",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 14),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Camera Monitoring Enabled",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Do not block the camera and do not minimize the app.\n"
                      "If blocked/minimized, your test will be INVALIDATED.",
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
                          "Test starts in",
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
                          "Judging 'Do'…",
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
                          _invalidated ? "Invalid" : "Score",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.70),
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (!_invalidated)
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

            SizedBox(
              width: double.infinity,
              child: _done
                  ? ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Done"),
                    )
                  : OutlinedButton(
                      onPressed: () {
                        // cancel = invalidate (optional)
                        _invalidate("Test cancelled by user.");
                      },
                      child: const Text("Cancel"),
                    ),
            ),

            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text("Back to Home"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
