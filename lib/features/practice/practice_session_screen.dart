import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../shared/widgets/badge_chip.dart';
import '../../shared/widgets/pitch_grid.dart';
import '../progress/progress_store.dart';
import '../progress/models.dart';
import 'controllers/practice_controller.dart';
import 'services/audio_input_service.dart';
import 'services/pitch_engine.dart';
import 'results_screen.dart';

class PracticeSessionScreen extends StatefulWidget {
  final String mode; // warmup | midi
  final Uint8List? midiBytes;
  final String? midiName;

  const PracticeSessionScreen({
    super.key,
    required this.mode,
    required this.midiBytes,
    required this.midiName,
  });

  @override
  State<PracticeSessionScreen> createState() => _PracticeSessionScreenState();
}

class _PracticeSessionScreenState extends State<PracticeSessionScreen> {
  late final PracticeController controller;
  final store = ProgressStore();

  PracticeState latest = const PracticeState(
    running: false,
    tSec: 0,
    expectedMidi: null,
    detectedMidi: null,
    detectedHz: 0,
    accuracySoFar: 0,
    bucket: AccuracyBucket.offPitch,
    feedbackText: 'Ready',
    direction: 0,
  );

  @override
  void initState() {
    super.initState();
    controller = PracticeController(audio: AudioInputService());

    controller.stateStream.listen((s) async {
      if (!mounted) return;
      setState(() => latest = s);

      if (!s.running && s.feedbackText == 'Finished') {
        final acc = s.accuracySoFar;
        final label = controller.scoring.labelFor(acc);
        final durationSec = s.tSec.round(); // ✅ fixed

        await store.add(
          SessionSummary(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            startedAt: DateTime.now(),
            durationSec: durationSec,
            accuracyPercent: acc,
            label: label,
            mode: controller.mode,
            title: controller.title,
          ),
        );

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ResultsScreen(
              accuracy: acc,
              label: label,
              title: controller.title,
              mode: controller.mode,
            ),
          ),
        );
      }
    });

    _prepare();
  }

  Future<void> _prepare() async {
    try {
      if (widget.mode == 'warmup') {
        await controller.loadWarmup();
      } else {
        await controller.loadMidi(
          widget.midiBytes!,
          songName: widget.midiName ?? 'MIDI Song',
        );
      }
      await controller.start();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error starting session: $e')));
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Color _statusColorFromBucket(AccuracyBucket b) {
    switch (b) {
      case AccuracyBucket.onPitch:
        return Colors.green;
      case AccuracyBucket.slightOff:
        return Colors.amber;
      case AccuracyBucket.offPitch:
        return Colors.red;
    }
  }

  String _labelForExpected() {
    if (latest.expectedMidi == null) return 'Rest';
    return controller.pitchEngine.midiToLabel(latest.expectedMidi!);
  }

  String _labelForDetected() {
    if (latest.detectedMidi == null) return '-';
    return controller.pitchEngine.midiToLabel(latest.detectedMidi!);
  }

  int? _semitoneDiff() {
    if (latest.expectedMidi == null || latest.detectedMidi == null) return null;
    return (latest.detectedMidi! - latest.expectedMidi!).abs();
  }

  // ✅ UI fallback score (partial credit even when not matching)
  // This prevents the UI from looking "broken" while engine scoring is strict.
  double _uiFallbackScorePercent() {
    final exp = latest.expectedMidi;
    final det = latest.detectedMidi;

    // rests or no detection -> no UI score
    if (exp == null || det == null || latest.detectedHz <= 0) return 0.0;

    final diff = (det - exp).abs();

    // same note
    if (diff == 0) {
      // use bucket from controller state (already computed)
      switch (latest.bucket) {
        case AccuracyBucket.onPitch:
          return 95.0;
        case AccuracyBucket.slightOff:
          return 80.0;
        case AccuracyBucket.offPitch:
          return 60.0; // still give credit if same note but off cents
      }
    }

    // near notes (1–2 semitones) still get some credit
    if (diff == 1) return 35.0;
    if (diff == 2) return 15.0;

    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final expected = latest.expectedMidi ?? 60;
    final statusColor = _statusColorFromBucket(latest.bucket);

    final bool waitingForVoice =
        latest.running &&
        latest.tSec <= 0.1 &&
        (latest.detectedHz <= 0) &&
        widget.mode == 'warmup';

    final diff = _semitoneDiff();

    // ✅ If engine accuracy is 0, show fallback "Live Score"
    final fallback = _uiFallbackScorePercent();
    final displayAcc = (latest.accuracySoFar <= 0.01 && fallback > 0)
        ? fallback
        : latest.accuracySoFar;

    return Scaffold(
      appBar: AppBar(
        title: Text(controller.title),
        actions: [
          IconButton(
            onPressed: () async {
              await controller.stop();
              if (!mounted) return;
              Navigator.pop(context);
            },
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                BadgeChip(text: controller.mode, color: statusColor),
                const SizedBox(width: 10),

                // ✅ show displayAcc (engine or fallback)
                BadgeChip(
                  text: '${displayAcc.toStringAsFixed(1)}%',
                  color: Colors.white,
                ),

                // ✅ show when fallback is being used
                if (latest.accuracySoFar <= 0.01 && fallback > 0) ...[
                  const SizedBox(width: 8),
                  BadgeChip(text: 'Live Score', color: Colors.amber),
                ],

                const Spacer(),
                Text(
                  '${latest.tSec.toStringAsFixed(1)}s / ${controller.durationSec.toStringAsFixed(0)}s',
                  style: TextStyle(color: Colors.white.withOpacity(0.7)),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (widget.mode != 'warmup')
              Text(
                'Tip: Start singing right away. Timing drift can affect accuracy.',
                style: TextStyle(color: Colors.white.withOpacity(0.55)),
              )
            else
              Text(
                'Warmup: Hold an “AH” sound steadily.',
                style: TextStyle(color: Colors.white.withOpacity(0.55)),
              ),

            const SizedBox(height: 14),

            PitchGrid(
              expectedMidi: expected,
              detectedMidi: latest.detectedMidi,
              statusColor: statusColor,
              direction: latest.direction,
            ),
            const SizedBox(height: 14),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        waitingForVoice
                            ? 'Hold “AH” to begin…'
                            : latest.feedbackText,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      'Target: ${_labelForExpected()}',
                      style: TextStyle(color: Colors.white.withOpacity(0.7)),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Expected: ${_labelForExpected()}',
                  style: TextStyle(color: Colors.white.withOpacity(0.7)),
                ),
                const SizedBox(width: 12),
                Text(
                  'Detected: ${_labelForDetected()}',
                  style: TextStyle(color: Colors.white.withOpacity(0.7)),
                ),
                if (diff != null) ...[
                  const SizedBox(width: 12),
                  Text(
                    'Diff: ${diff} st',
                    style: TextStyle(color: Colors.white.withOpacity(0.55)),
                  ),
                ],
              ],
            ),

            const SizedBox(height: 10),

            if (latest.detectedHz > 0)
              Text(
                'Detected: ${latest.detectedHz.toStringAsFixed(1)} Hz'
                '${latest.detectedMidi != null ? ' (${controller.pitchEngine.midiToLabel(latest.detectedMidi!)})' : ''}',
                style: TextStyle(color: Colors.white.withOpacity(0.6)),
              )
            else
              Text(
                'Microphone: listening…',
                style: TextStyle(color: Colors.white.withOpacity(0.45)),
              ),

            const Spacer(),

            Text(
              'Tip: Aim for GREEN. Yellow is close—adjust using the arrow.',
              style: TextStyle(color: Colors.white.withOpacity(0.55)),
            ),
          ],
        ),
      ),
    );
  }
}
