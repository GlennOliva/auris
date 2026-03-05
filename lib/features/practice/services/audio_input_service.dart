import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';

class PitchReading {
  final double hz; // 0 if unvoiced
  final bool voiced;
  final double rms;
  final int? midi; // null if unvoiced
  final String note; // "-" if unvoiced
  final double cents; // NaN if unvoiced

  const PitchReading({
    required this.hz,
    required this.voiced,
    required this.rms,
    required this.midi,
    required this.note,
    required this.cents,
  });
}

class AudioInputService {
  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();

  // Old stream (Hz only)
  final StreamController<double> _hzController = StreamController.broadcast();
  Stream<double> get hzStream => _hzController.stream;

  // New stream (full reading)
  final StreamController<PitchReading> _readingController =
      StreamController.broadcast();
  Stream<PitchReading> get readingStream => _readingController.stream;

  final int sampleRate;
  final int windowSize; // samples per pitch estimate

  StreamController<Uint8List>? _pcmController;

  // rolling buffer of samples
  final List<double> _buf = [];

  AudioInputService({this.sampleRate = 44100, this.windowSize = 4096});

  Future<void> init() async {
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) throw Exception('Microphone permission denied');

    await _recorder.openRecorder();
    await _recorder.setSubscriptionDuration(const Duration(milliseconds: 40));
  }

  Future<void> start() async {
    _pcmController = StreamController<Uint8List>();

    _pcmController!.stream.listen((bytes) {
      // Debug chunk sizes to confirm stream is alive
      print(
        "chunk bytes=${bytes.length} first2=${bytes.length >= 2 ? bytes[0] : -1},${bytes.length >= 2 ? bytes[1] : -1}",
      );

      if (bytes.isEmpty) return;

      final samples = _pcm16ToFloat(bytes);
      _buf.addAll(samples);

      // keep buffer from growing forever
      if (_buf.length > windowSize * 4) {
        _buf.removeRange(0, _buf.length - windowSize * 2);
      }

      // only estimate pitch when we have enough samples
      if (_buf.length >= windowSize) {
        final slice = _buf.sublist(_buf.length - windowSize);

        final hzRaw = _detectPitchHzYin(slice, sampleRate);
        final rms = _rms(slice);

        // Gate by energy + range
        final voiced =
            rms > 0.003 && hzRaw.isFinite && hzRaw > 50 && hzRaw < 1200;

        final hz = voiced ? hzRaw : 0.0;
        final midi = voiced ? hzToMidi(hz) : null;
        final note = voiced ? midiToNoteName(midi!) : "-";
        final cents = voiced ? centsOffFromNearestSemitone(hz) : double.nan;

        // Debug pitch values
        print(
          "rms=${rms.toStringAsFixed(4)} hz=${hzRaw.isFinite ? hzRaw.toStringAsFixed(2) : "NaN"} voiced=$voiced note=$note cents=${cents.isFinite ? cents.toStringAsFixed(1) : "na"}",
        );

        // Emit both streams
        _hzController.add(hz);
        _readingController.add(
          PitchReading(
            hz: hz,
            voiced: voiced,
            rms: rms,
            midi: midi,
            note: note,
            cents: cents,
          ),
        );
      }
    });

    await _recorder.startRecorder(
      toStream: _pcmController!.sink,
      codec: Codec.pcm16,
      sampleRate: sampleRate,
      numChannels: 1,
      audioSource: AudioSource.microphone,
    );
  }

  Future<void> stop() async {
    await _recorder.stopRecorder();
    await _pcmController?.close();
    _pcmController = null;
    _buf.clear();
  }

  Future<void> dispose() async {
    await _hzController.close();
    await _readingController.close();
    await _recorder.closeRecorder();
  }

  List<double> _pcm16ToFloat(Uint8List bytes) {
    final bd = ByteData.sublistView(bytes);
    final n = bytes.length ~/ 2;
    final out = List<double>.filled(n, 0.0);
    for (int i = 0; i < n; i++) {
      final s = bd.getInt16(i * 2, Endian.little);
      out[i] = s / 32768.0;
    }
    return out;
  }

  double _rms(List<double> x) {
    double sum = 0;
    for (final v in x) sum += v * v;
    return sqrt(sum / x.length);
  }

  // -------------------------
  // YIN pitch detection
  // -------------------------
  double _detectPitchHzYin(List<double> x, int sr) {
    if (x.length < 512) return double.nan;

    // remove DC
    final mean = x.reduce((a, b) => a + b) / x.length;
    final sig = x.map((v) => v - mean).toList(growable: false);

    const double threshold = 0.20;

    final int tauMin = (sr / 1000).floor(); // ~1000 Hz upper
    final int tauMax = min(sig.length ~/ 2, (sr / 50).floor()); // ~50 Hz lower
    if (tauMax <= tauMin + 2) return double.nan;

    // ✅ IMPORTANT: use a safe limit (NOT tauMax)
    final limit = sig.length - tauMax - 1;
    if (limit <= 0) return double.nan;

    // difference function
    final diff = List<double>.filled(tauMax + 1, 0.0);
    for (int tau = 1; tau <= tauMax; tau++) {
      double sum = 0.0;
      for (int i = 0; i < limit; i++) {
        final d = sig[i] - sig[i + tau];
        sum += d * d;
      }
      diff[tau] = sum;
    }

    // cumulative mean normalized difference
    final cmnd = List<double>.filled(tauMax + 1, 0.0);
    cmnd[0] = 1.0;

    double running = 0.0;
    for (int tau = 1; tau <= tauMax; tau++) {
      running += diff[tau];
      cmnd[tau] = diff[tau] * tau / (running == 0 ? 1 : running);
    }

    int tauEst = -1;
    for (int tau = max(2, tauMin); tau <= tauMax; tau++) {
      if (cmnd[tau] < threshold) {
        while (tau + 1 <= tauMax && cmnd[tau + 1] < cmnd[tau]) {
          tau++;
        }
        tauEst = tau;
        break;
      }
    }
    if (tauEst == -1) return double.nan;

    final betterTau = _parabolic(cmnd, tauEst);
    if (betterTau <= 0) return double.nan;

    return sr / betterTau;
  }

  double _parabolic(List<double> f, int tau) {
    if (tau <= 1 || tau >= f.length - 1) return tau.toDouble();
    final y0 = f[tau - 1], y1 = f[tau], y2 = f[tau + 1];
    final denom = (y0 - 2 * y1 + y2);
    if (denom == 0) return tau.toDouble();
    final delta = 0.5 * (y0 - y2) / denom;
    return tau + delta;
  }
}

// -------------------------
// Note helpers (Hz -> MIDI -> Note name + cents)
// -------------------------
int hzToMidi(double hz) {
  const a4 = 440.0;
  final midi = 69 + 12 * (log(hz / a4) / ln2);
  return midi.round();
}

String midiToNoteName(int midi) {
  const names = [
    'C',
    'C#',
    'D',
    'D#',
    'E',
    'F',
    'F#',
    'G',
    'G#',
    'A',
    'A#',
    'B',
  ];
  final name = names[midi % 12];
  final octave = (midi ~/ 12) - 1;
  return '$name$octave';
}

double centsOffFromNearestSemitone(double hz) {
  if (hz <= 0 || !hz.isFinite) return double.nan;
  const a4 = 440.0;
  final midiFloat = 69 + 12 * (log(hz / a4) / ln2);
  final nearest = midiFloat.roundToDouble();
  return (midiFloat - nearest) * 100.0;
}
