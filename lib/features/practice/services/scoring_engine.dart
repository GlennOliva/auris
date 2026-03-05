import 'pitch_engine.dart';

class FrameScore {
  final double tSec;
  final int? expectedMidi; // null = rest
  final int? detectedMidi; // null = silence/unvoiced
  final double score; // -1 ignored, else 1.0/0.75/0.0
  final AccuracyBucket bucket;

  FrameScore({
    required this.tSec,
    required this.expectedMidi,
    required this.detectedMidi,
    required this.score,
    required this.bucket,
  });
}

class ScoringEngine {
  final PitchEngine pitchEngine;
  final double silenceHzThreshold;

  ScoringEngine({required this.pitchEngine, this.silenceHzThreshold = 30.0});

  FrameScore scoreFrame({
    required double tSec,
    required int? expectedMidi,
    required double detectedHz,
  }) {
    // ✅ Rest frames are ignored
    if (expectedMidi == null) {
      return FrameScore(
        tSec: tSec,
        expectedMidi: null,
        detectedMidi: null,
        score: -1,
        bucket: AccuracyBucket.offPitch,
      );
    }

    // ✅ Silence/unvoiced should be ignored (NOT counted as wrong)
    if (!detectedHz.isFinite || detectedHz < silenceHzThreshold) {
      return FrameScore(
        tSec: tSec,
        expectedMidi: expectedMidi,
        detectedMidi: null,
        score: -1, // <-- ignore
        bucket: AccuracyBucket.offPitch,
      );
    }

    final detectedMidi = pitchEngine.hzToMidi(detectedHz);
    final bucket = pitchEngine.bucketFromExpected(
      detectedHz: detectedHz,
      expectedMidi: expectedMidi,
    );

    final score = switch (bucket) {
      AccuracyBucket.onPitch => 1.0,
      AccuracyBucket.slightOff => 0.75,
      AccuracyBucket.offPitch => 0.0,
    };

    return FrameScore(
      tSec: tSec,
      expectedMidi: expectedMidi,
      detectedMidi: detectedMidi,
      score: score,
      bucket: bucket,
    );
  }

  double computeAccuracyPercent(List<FrameScore> frames) {
    // ✅ only count frames that are not ignored
    final valid = frames.where((f) => f.score >= 0).toList();
    if (valid.isEmpty) return 0.0;

    final total = valid.fold<double>(0, (sum, f) => sum + f.score);
    return (total / valid.length) * 100.0;
  }

  String labelFor(double accuracyPercent) {
    if (accuracyPercent >= 90) return 'Excellent';
    if (accuracyPercent >= 75) return 'Great';
    return 'Needs Work';
  }
}
