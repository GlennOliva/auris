import 'dart:typed_data';
import 'package:dart_midi_pro/dart_midi_pro.dart';

class ExpectedFrame {
  final int? midiNote; // null = rest
  final double startSec;
  final double endSec;

  ExpectedFrame({
    required this.midiNote,
    required this.startSec,
    required this.endSec,
  });
}

class MidiExpectedNotes {
  List<ExpectedFrame> buildTimeline(Uint8List midiBytes) {
    final parser = MidiParser();
    final MidiFile midi = parser.parseMidiFromBuffer(midiBytes);

    final ticksPerBeat = midi.header.ticksPerBeat ?? 480;
    int tempoUsPerBeat = 500000; // default 120 BPM (500,000 us per beat)

    // Find first SetTempoEvent anywhere
    for (final track in midi.tracks) {
      for (final e in track) {
        if (e is SetTempoEvent) {
          tempoUsPerBeat = e.microsecondsPerBeat;
          break;
        }
      }
    }

    double tickToSec(int ticks) {
      final usPerTick = tempoUsPerBeat / ticksPerBeat;
      return (ticks * usPerTick) / 1000000.0;
    }

    // Pair noteOn/noteOff
    final active = <int, int>{}; // noteNumber -> startTick
    final frames = <ExpectedFrame>[];

    for (final track in midi.tracks) {
      int tick = 0;

      for (final event in track) {
        tick += (event.deltaTime);

        // NoteOn
        if (event is NoteOnEvent) {
          final note = event.noteNumber;
          final vel = event.velocity;

          // velocity 0 is effectively note-off in MIDI practice
          if (vel > 0) {
            active[note] = tick;
          } else {
            final start = active.remove(note);
            if (start != null) {
              final s = tickToSec(start);
              final e = tickToSec(tick);
              if (e > s)
                frames.add(
                  ExpectedFrame(midiNote: note, startSec: s, endSec: e),
                );
            }
          }
        }
        // NoteOff
        else if (event is NoteOffEvent) {
          final note = event.noteNumber;
          final start = active.remove(note);
          if (start != null) {
            final s = tickToSec(start);
            final e = tickToSec(tick);
            if (e > s)
              frames.add(ExpectedFrame(midiNote: note, startSec: s, endSec: e));
          }
        }
      }
    }

    frames.sort((a, b) => a.startSec.compareTo(b.startSec));

    // Simplify overlaps (monophonic melody assumption)
    final simplified = <ExpectedFrame>[];
    for (final f in frames) {
      if (simplified.isEmpty) {
        simplified.add(f);
        continue;
      }
      final last = simplified.last;
      if (f.startSec >= last.endSec) {
        simplified.add(f);
      } else {
        // overlap: ignore new frame (keep earliest)
      }
    }

    // Insert rests between notes
    final withRests = <ExpectedFrame>[];
    double cursor = 0.0;

    for (final f in simplified) {
      if (f.startSec > cursor) {
        withRests.add(
          ExpectedFrame(midiNote: null, startSec: cursor, endSec: f.startSec),
        );
      }
      withRests.add(f);
      cursor = f.endSec;
    }

    return withRests;
  }

  int? expectedNoteAt(double tSec, List<ExpectedFrame> frames) {
    for (final f in frames) {
      if (tSec >= f.startSec && tSec < f.endSec) return f.midiNote;
    }
    return null;
  }

  double totalDurationSec(List<ExpectedFrame> frames) {
    if (frames.isEmpty) return 0.0;
    double maxEnd = 0.0;
    for (final f in frames) {
      if (f.endSec > maxEnd) maxEnd = f.endSec;
    }
    return maxEnd;
  }
}
