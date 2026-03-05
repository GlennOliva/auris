import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import '../services/audio_input_service.dart';
import '../services/midi_expected_notes.dart';
import '../services/pitch_engine.dart';
import '../services/scoring_engine.dart';

class PracticeState {
  final bool running;
  final double tSec;
  final int? expectedMidi;
  final int? detectedMidi;
  final double detectedHz;
  final double accuracySoFar;
  final AccuracyBucket bucket;
  final String feedbackText;
  final int direction;

  const PracticeState({
    required this.running,
    required this.tSec,
    required this.expectedMidi,
    required this.detectedMidi,
    required this.detectedHz,
    required this.accuracySoFar,
    required this.bucket,
    required this.feedbackText,
    required this.direction,
  });

  PracticeState copyWith({
    bool? running,
    double? tSec,
    int? expectedMidi,
    int? detectedMidi,
    double? detectedHz,
    double? accuracySoFar,
    AccuracyBucket? bucket,
    String? feedbackText,
    int? direction,
  }) {
    return PracticeState(
      running: running ?? this.running,
      tSec: tSec ?? this.tSec,
      expectedMidi: expectedMidi ?? this.expectedMidi,
      detectedMidi: detectedMidi ?? this.detectedMidi,
      detectedHz: detectedHz ?? this.detectedHz,
      accuracySoFar: accuracySoFar ?? this.accuracySoFar,
      bucket: bucket ?? this.bucket,
      feedbackText: feedbackText ?? this.feedbackText,
      direction: direction ?? this.direction,
    );
  }
}

class PracticeController {
  final AudioInputService audio;
  final PitchEngine pitchEngine = PitchEngine();
  late final ScoringEngine scoring = ScoringEngine(pitchEngine: pitchEngine);
  final MidiExpectedNotes midiService = MidiExpectedNotes();

  final _stateController = StreamController<PracticeState>.broadcast();
  Stream<PracticeState> get stateStream => _stateController.stream;

  Timer? _timer;
  StreamSubscription<double>? _hzSub;

  double _tSec = 0.0;
  double _latestHz = 0.0;

  List<ExpectedFrame> _frames = [];
  double _durationSec = 10.0;

  final List<FrameScore> scores = [];

  String mode = 'Warmup';
  String title = 'Warmup: C Major';
  bool _running = false;

  // =========================
  // ✅ NEW: Warmup voice lock + calibration
  // =========================
  bool _startedScoring = false; // gate: wait for stable voice first
  int _voicedStreak = 0; // count consecutive voiced frames
  final List<double> _calibHz = [];
  bool _calibrated = false;
  int _warmupTargetMidi = 60;

  PracticeController({required this.audio});

  double get durationSec => _durationSec;

  Future<void> loadWarmup() async {
    mode = 'Warmup';
    title = 'Warmup: Hold "AH"';

    // Start with C4 placeholder; will auto-calibrate after 1s
    _frames = [ExpectedFrame(midiNote: 60, startSec: 0.0, endSec: 10.0)];
    _durationSec = 10.0;
  }

  Future<void> loadMidi(Uint8List midiBytes, {required String songName}) async {
    mode = 'MIDI Song';
    title = songName;

    _frames = midiService.buildTimeline(midiBytes);
    _durationSec = max(5.0, midiService.totalDurationSec(_frames));
  }

  Future<void> start() async {
    if (_running) return;

    if (_frames.isEmpty) {
      await loadWarmup();
    }

    scores.clear();
    _tSec = 0;
    _latestHz = 0;
    _running = true;

    // ✅ reset new gate/calibration state per session
    _startedScoring = false;
    _voicedStreak = 0;
    _calibHz.clear();
    _calibrated = false;
    _warmupTargetMidi = 60;

    await audio.init();
    await audio.start();

    _hzSub = audio.hzStream.listen((hz) {
      _latestHz = hz;
    });

    const dt = 0.05;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      final hz = _latestHz;

      // ===========================================
      // ✅ NEW: Voice lock gate (Warmup only)
      // Wait until we detect stable voice for ~0.4s
      // ===========================================
      if (mode == 'Warmup' && !_startedScoring) {
        if (hz > 0) {
          _voicedStreak++;
          _calibHz.add(hz); // also collect for calibration
        } else {
          _voicedStreak = 0;
        }

        // require 8 consecutive voiced frames (~0.4s)
        if (_voicedStreak >= 8) {
          _startedScoring = true;
          _tSec = 0.0; // start timer exactly when voice is stable
        } else {
          // emit UI state but do not advance time yet
          _stateController.add(
            PracticeState(
              running: true,
              tSec: 0.0,
              expectedMidi: _frames.isNotEmpty ? _frames.first.midiNote : null,
              detectedMidi: hz > 0 ? pitchEngine.hzToMidi(hz) : null,
              detectedHz: hz,
              accuracySoFar: 0.0,
              bucket: AccuracyBucket.offPitch,
              feedbackText: 'Hold “AH” to start…',
              direction: 0,
            ),
          );
          return;
        }
      }

      // advance time once scoring started (or for MIDI mode always)
      _tSec += dt;

      // ===========================================
      // ✅ NEW: Auto-calibrate warmup target after 1s
      // ===========================================
      if (mode == 'Warmup' && !_calibrated && _tSec >= 1.0) {
        // use median of collected voiced pitches
        final voiced = _calibHz.where((v) => v > 0).toList();
        if (voiced.isNotEmpty) {
          voiced.sort();
          final median = voiced[voiced.length ~/ 2];
          _warmupTargetMidi = pitchEngine.hzToMidi(median);

          // lock warmup expected note to user comfortable pitch
          _frames = [
            ExpectedFrame(
              midiNote: _warmupTargetMidi,
              startSec: 0.0,
              endSec: _durationSec,
            ),
          ];
          // Optional debug:
          // print("Warmup calibrated target midi=$_warmupTargetMidi");
        }
        _calibrated = true;
      }

      final expected = midiService.expectedNoteAt(_tSec, _frames);

      final frame = scoring.scoreFrame(
        tSec: _tSec,
        expectedMidi: expected,
        detectedHz: hz,
      );

      // ✅ rely on scoringEngine ignoring silence (-1)
      if (frame.score >= 0) scores.add(frame);

      int? detectedMidi;
      int direction = 0;
      AccuracyBucket bucket = AccuracyBucket.offPitch;
      String text = 'Listening…';

      if (expected == null) {
        text = 'Rest';
        bucket = AccuracyBucket.offPitch;
      } else if (hz <= 0) {
        text = 'Sing now';
        bucket = AccuracyBucket.offPitch;
      } else {
        detectedMidi = pitchEngine.hzToMidi(hz);

        // If you updated PitchEngine with bucketFromExpected, use that.
        // Otherwise, this uses frame.bucket from scoringEngine.
        bucket = frame.bucket;

        final diff = (detectedMidi - expected);
        if (bucket == AccuracyBucket.onPitch) {
          text = 'Perfect';
          direction = 0;
        } else if (bucket == AccuracyBucket.slightOff) {
          // keep “Too Low/High” guidance for yellow too
          if (diff < 0) {
            text = 'Slightly Low';
            direction = -1;
          } else if (diff > 0) {
            text = 'Slightly High';
            direction = 1;
          } else {
            text = 'Close';
            direction = 0;
          }
        } else {
          if (diff < 0) {
            text = 'Too Low';
            direction = -1;
          } else if (diff > 0) {
            text = 'Too High';
            direction = 1;
          } else {
            text = 'Off';
            direction = 0;
          }
        }
      }

      final acc = scoring.computeAccuracyPercent(scores);

      _stateController.add(
        PracticeState(
          running: true,
          tSec: _tSec,
          expectedMidi: expected,
          detectedMidi: detectedMidi,
          detectedHz: hz,
          accuracySoFar: acc,
          bucket: bucket,
          feedbackText: text,
          direction: direction,
        ),
      );

      if (_tSec >= _durationSec) {
        stop();
      }
    });
  }

  Future<void> stop() async {
    if (!_running) return;
    _running = false;

    _timer?.cancel();
    _timer = null;

    await _hzSub?.cancel();
    _hzSub = null;

    await audio.stop();
    await audio.dispose();

    final acc = scoring.computeAccuracyPercent(scores);
    _stateController.add(
      PracticeState(
        running: false,
        tSec: _tSec,
        expectedMidi: null,
        detectedMidi: null,
        detectedHz: 0,
        accuracySoFar: acc,
        bucket: AccuracyBucket.offPitch,
        feedbackText: 'Finished',
        direction: 0,
      ),
    );
  }

  void dispose() {
    _timer?.cancel();
    _hzSub?.cancel();
    _stateController.close();
  }
}
