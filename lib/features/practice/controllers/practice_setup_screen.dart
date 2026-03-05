import 'dart:typed_data';
import 'package:auris_app/features/practice/practice_session_screen.dart';
import 'package:auris_app/shared/widgets/auris_button.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

class PracticeSetupScreen extends StatefulWidget {
  const PracticeSetupScreen({super.key});

  @override
  State<PracticeSetupScreen> createState() => _PracticeSetupScreenState();
}

class _PracticeSetupScreenState extends State<PracticeSetupScreen> {
  Uint8List? midiBytes;
  String? midiName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Practice Setup')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Choose a practice type',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Warmup works instantly.\nMIDI scoring works best if your file is a single melody line.',
                      style: TextStyle(color: Colors.white.withOpacity(0.65)),
                    ),
                    const SizedBox(height: 14),
                    AurisButton(
                      label: 'Warmup ➝ Start',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PracticeSessionScreen(
                              mode: 'warmup',
                              midiBytes: null,
                              midiName: null,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    AurisButton(
                      label: 'Upload MIDI',
                      isPrimary: false,
                      onPressed: () async {
                        final res = await FilePicker.platform.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: ['mid', 'midi'],
                          withData: true,
                        );
                        if (res == null || res.files.isEmpty) return;
                        final f = res.files.first;
                        if (f.bytes == null) return;

                        setState(() {
                          midiBytes = f.bytes!;
                          midiName = f.name;
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    if (midiName != null)
                      Text(
                        'Selected: $midiName',
                        style: TextStyle(color: Colors.white.withOpacity(0.8)),
                      ),
                    const SizedBox(height: 12),
                    AurisButton(
                      label: 'MIDI Song ➝ Start',
                      onPressed: (midiBytes == null)
                          ? null
                          : () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PracticeSessionScreen(
                                    mode: 'midi',
                                    midiBytes: midiBytes,
                                    midiName: midiName,
                                  ),
                                ),
                              );
                            },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
