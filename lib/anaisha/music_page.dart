import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:fftea/fftea.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_audio_capture/flutter_audio_capture.dart';
import 'package:waveform_fft/waveform_fft.dart';

class WaveformPage extends StatefulWidget {
  const WaveformPage({super.key});

  @override
  State<WaveformPage> createState() => _WaveformPageState();
}

/// State for WaveformPage that manages audio capture and animation
class _WaveformPageState extends State<WaveformPage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  List<({FrequencySpectrum spectrum, double value})> data = [];
  List<({FrequencySpectrum spectrum, double value})> data2Animation = [];
  bool isRecording = false;
  final AudioCaptureService _audioCaptureService = AudioCaptureService();
  final FlutterAudioCapture _audioCapture = FlutterAudioCapture();
  String _noteInfo = "Listening...";

  final int sampleRate = 44100;
  final int fftSize = 2048;

  void startListening() async {
    await _audioCapture.start(
      _processAudio,
      _onError,
      sampleRate: 44100,
      bufferSize: 3000,
    );
  }

  void _processAudio(dynamic obj) {
    var buffer = Float64List.fromList(List<double>.from(obj));

    // Window function (Hann window to reduce leakage)
    for (int i = 0; i < buffer.length; i++) {
      buffer[i] *= 0.5 * (1 - cos(2 * pi * i / (buffer.length - 1)));
    }

    // Perform FFT
    final fft = FFT(buffer.length);
    final freqDomain = fft.realFft(buffer);

    // Magnitude calculation
    double maxMag = -double.infinity;
    int maxIndex = 0;
    for (int i = 0; i < freqDomain.length ~/ 2; i++) {
      final re = freqDomain[i].x;
      final im = freqDomain[i].y;
      final magnitude = sqrt(re * re + im * im);
      if (magnitude > maxMag) {
        maxMag = magnitude;
        maxIndex = i;
      }
    }

    // Convert bin index to frequency
    double frequency = (maxIndex * sampleRate) / fftSize;

    // Map to note name
    String note = _pitchToNoteName(frequency);

    setState(() {
      _noteInfo = "Pitch: ${frequency.toStringAsFixed(2)} Hz\nNote: $note";
    });
  }

  String _pitchToNoteName(double frequency) {
    if (frequency <= 0) return "No note";
    double midiNote = 69 + 12 * (log(frequency / 440.0) / ln2);
    int roundedMidi = midiNote.round();

    List<String> noteNames = [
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
    String noteName = noteNames[roundedMidi % 12];
    int octave = (roundedMidi ~/ 12) - 1;

    return "$noteName$octave";
  }

  void stopListening() async {
    await _audioCapture.stop();
  }

  void _onError(Object e) {
    print("Error: $e");
  }

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      if (data2Animation.isEmpty) {
        data2Animation = data;
      } else {
        for (int i = 0; i < data.length; i++) {
          print(data[i].value);
          data2Animation[i] = (
            spectrum: data2Animation[i].spectrum,
            value: lerpDouble(data2Animation[i].value, data[i].value, 0.1)!,
          );
        }
      }
      setState(() {});
    });
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        title: Text(
          'Audio Visualizer',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [theme.colorScheme.surface, theme.colorScheme.surface],
          ),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Visualize Your Sound',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Start recording to see the magic happen',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: .7),
                  ),
                ),
                const SizedBox(height: 48),
                if (isRecording)
                  SizedBox(
                    height: 200,
                    width: MediaQuery.sizeOf(context).width,
                    child: WaveFormWidgetEq(
                      data: data2Animation,
                      barWidth: 4,
                      maxY: 80,
                      minY: -80,
                      barColor: theme.colorScheme.primary,
                      barAlpha: 0.6,
                      animationDuration: const Duration(milliseconds: 120),
                      updateInterval: const Duration(milliseconds: 48),
                    ),
                  ),
                const SizedBox(height: 48),
                FilledButton.icon(
                  onPressed: () {
                    isRecording = !isRecording;
                    if (isRecording) {
                      _audioCaptureService.startCapture((data) {
                        setState(() {
                          this.data = data;
                        });
                      });
                    } else {
                      _audioCaptureService.stopCapture();
                    }
                    setState(() {});
                  },
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                  ),
                  icon: Icon(isRecording ? Icons.stop : Icons.mic),
                  label: Text(
                    isRecording ? 'Stop Recording' : 'Start Recording',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
