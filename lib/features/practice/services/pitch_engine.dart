import 'dart:math';

enum AccuracyBucket { onPitch, slightOff, offPitch }

class PitchEngine {
  // --- Core conversions
  int hzToMidi(double hz) {
    if (!hz.isFinite || hz <= 0) return 0;
    final note = 69 + 12 * (log(hz / 440.0) / ln2);
    return note.round();
  }

  double hzToMidiFloat(double hz) {
    if (!hz.isFinite || hz <= 0) return double.nan;
    return 69 + 12 * (log(hz / 440.0) / ln2);
  }

  double midiToHz(int midi) {
    return 440.0 * pow(2.0, (midi - 69) / 12.0);
  }

  // cents difference between hz and a given midi reference note
  double centsOffFromMidi(double hz, int midiRef) {
    if (!hz.isFinite || hz <= 0) return double.nan;
    final refHz = midiToHz(midiRef);
    return 1200.0 * (log(hz / refHz) / ln2);
  }

  // cents difference from the nearest semitone to the detected hz
  double centsOffFromNearest(double hz) {
    final mf = hzToMidiFloat(hz);
    if (!mf.isFinite) return double.nan;
    final nearest = mf.roundToDouble();
    return (mf - nearest) * 100.0;
  }

  String midiToLabel(int midi) {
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

  // ✅ Bucket based on cents offset from expected note, but with “wrong note” rule
  AccuracyBucket bucketFromExpected({
    required double detectedHz,
    required int expectedMidi,
    int wrongNoteSemitones = 1, // 1 semitone away = wrong note
    double onPitchCents = 25, // green
    double slightOffCents = 50, // yellow
  }) {
    if (!detectedHz.isFinite || detectedHz <= 0) return AccuracyBucket.offPitch;

    final detectedMidi = hzToMidi(detectedHz);
    final semitoneDiff = (detectedMidi - expectedMidi).abs();

    // ✅ If you're on a different note (>= 1 semitone), it's RED immediately
    if (semitoneDiff >= wrongNoteSemitones) return AccuracyBucket.offPitch;

    // Same note: decide green/yellow by cents
    final centsAbs = centsOffFromMidi(detectedHz, expectedMidi).abs();

    if (centsAbs <= onPitchCents) return AccuracyBucket.onPitch;
    if (centsAbs <= slightOffCents) return AccuracyBucket.slightOff;
    return AccuracyBucket.offPitch;
  }
}
