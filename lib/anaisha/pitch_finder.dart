import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_audio_capture/flutter_audio_capture.dart';
import 'package:fftea/fftea.dart';
import 'dart:typed_data';
import 'dart:math';
import 'dart:async';

class NoteDetectorPage extends StatefulWidget {
  @override
  _NoteDetectorPageState createState() => _NoteDetectorPageState();
}

class _NoteDetectorPageState extends State<NoteDetectorPage> {
  FlutterAudioCapture _audioCapture = FlutterAudioCapture();
  bool _isRecording = false;
  String _detectedNote = "No note detected";
  double _detectedFrequency = 0.0;
  double _confidence = 0.0;

  StreamSubscription<Float32List>? _audioSubscription;
  List<double> _audioBuffer = [];

  // Audio processing parameters
  static const int sampleRate = 44100;
  static const int bufferSize = 4096;

  // Note names and frequencies (A4 = 440 Hz)
  static const List<String> noteNames = [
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

  @override
  void initState() {
    super.initState();
    _audioCapture = FlutterAudioCapture();
    _audioCapture.init();
    _requestPermissions();
  }

  @override
  void dispose() {
    _stopRecording();
    super.dispose();
  }

  Future<void> _requestPermissions() async {
    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Microphone permission is required')),
      );
    }
  }

  Future<void> _startRecording() async {
    try {
      // Start audio capture with specified sample rate
      await _audioCapture.start(
        _processAudioData,
        (error) {
          print('Audio capture error: $error');
          _stopRecording();
        },
        sampleRate: sampleRate,
        bufferSize: 1024, // Smaller buffer for more frequent updates
      );

      setState(() {
        _isRecording = true;
      });
    } catch (e) {
      print('Error starting recording: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error starting recording: $e')));
    }
  }

  Future<void> _stopRecording() async {
    try {
      await _audioCapture.stop();
      _audioBuffer.clear();

      setState(() {
        _isRecording = false;
        _detectedNote = "No note detected";
        _detectedFrequency = 0.0;
        _confidence = 0.0;
      });
    } catch (e) {
      print('Error stopping recording: $e');
    }
  }

  void _processAudioData(Float32List samples) {
    // Convert Float32List to List<double>
    final doubleSamples = samples.map((s) => s.toDouble()).toList();

    // Add new samples to buffer
    _audioBuffer.addAll(doubleSamples);

    // Keep buffer size manageable
    if (_audioBuffer.length > bufferSize * 2) {
      _audioBuffer = _audioBuffer.sublist(_audioBuffer.length - bufferSize);
    }

    // Process when we have enough samples
    if (_audioBuffer.length >= bufferSize) {
      final analysisBuffer = _audioBuffer.sublist(
        _audioBuffer.length - bufferSize,
      );

      // Perform pitch detection
      final frequency = _detectPitch(analysisBuffer);

      if (frequency > 0) {
        final noteInfo = _frequencyToNote(frequency);

        setState(() {
          _detectedFrequency = frequency;
          _detectedNote = noteInfo['note'];
          _confidence = noteInfo['confidence'];
        });
      }
    }
  }

  double _detectPitch(List<double> samples) {
    // Apply window function (Hann window)
    final windowedSamples = _applyHannWindow(samples);

    // Perform FFT using fftea
    final fft = FFT(windowedSamples.length);

    // Convert to complex numbers (real part only, imaginary = 0)
    final complexInput = List.generate(
      windowedSamples.length,
      (i) => [windowedSamples[i], 0.0], // [real, imaginary]
    );

    // Perform FFT
    final fftResult = fft.realFft(windowedSamples);

    // Calculate magnitude spectrum
    // Calculate magnitude spectrum
    final magnitudes = <double>[];
    for (int i = 0; i < fftResult.length; i++) {
      final complex = fftResult[i];
      final real = complex.x;
      final imag = complex.y;
      magnitudes.add(sqrt(real * real + imag * imag));
    }

    // Find the peak frequency using harmonic product spectrum for better fundamental detection
    final fundamentalFreq = _findFundamentalFrequency(magnitudes);

    if (fundamentalFreq > 0) {
      return fundamentalFreq;
    }

    return 0;
  }

  double _findFundamentalFrequency(List<double> magnitudes) {
    // Only consider frequencies between 80 Hz and 2000 Hz (typical vocal range)
    final minIndex = (80 * magnitudes.length * 2 / sampleRate).round();
    final maxIndex = (2000 * magnitudes.length * 2 / sampleRate).round();

    if (minIndex >= magnitudes.length || maxIndex >= magnitudes.length) {
      return 0;
    }

    // Apply harmonic product spectrum (HPS) for better fundamental detection
    final hpsLength = maxIndex - minIndex;
    final hpsSpectrum = List<double>.filled(hpsLength, 1.0);

    // Multiply harmonics (up to 5th harmonic)
    for (int harmonic = 1; harmonic <= 5; harmonic++) {
      for (int i = 0; i < hpsLength; i++) {
        final freqIndex = minIndex + i;
        final harmonicIndex = freqIndex * harmonic;

        if (harmonicIndex < magnitudes.length) {
          hpsSpectrum[i] *= magnitudes[harmonicIndex];
        }
      }
    }

    // Find peak in HPS spectrum
    double maxMagnitude = 0;
    int peakIndex = 0;

    for (int i = 0; i < hpsSpectrum.length; i++) {
      if (hpsSpectrum[i] > maxMagnitude) {
        maxMagnitude = hpsSpectrum[i];
        peakIndex = i;
      }
    }

    // Check if peak is significant enough
    if (maxMagnitude < 0.001) {
      return 0;
    }

    final actualPeakIndex = minIndex + peakIndex;

    // Refine frequency using parabolic interpolation
    return _parabolicInterpolation(
      magnitudes,
      actualPeakIndex,
      sampleRate,
      magnitudes.length * 2,
    );
  }

  List<double> _applyHannWindow(List<double> samples) {
    final windowed = <double>[];
    final n = samples.length;

    for (int i = 0; i < n; i++) {
      final window = 0.5 * (1 - cos(2 * pi * i / (n - 1)));
      windowed.add(samples[i] * window);
    }

    return windowed;
  }

  double _parabolicInterpolation(
    List<double> magnitudes,
    int peakIndex,
    int sampleRate,
    int fftSize,
  ) {
    if (peakIndex <= 0 || peakIndex >= magnitudes.length - 1) {
      return peakIndex * sampleRate / fftSize;
    }

    final y1 = magnitudes[peakIndex - 1];
    final y2 = magnitudes[peakIndex];
    final y3 = magnitudes[peakIndex + 1];

    final a = (y1 - 2 * y2 + y3) / 2;
    final b = (y3 - y1) / 2;

    if (a == 0) {
      return peakIndex * sampleRate / fftSize;
    }

    final peakOffset = -b / (2 * a);
    final refinedPeak = peakIndex + peakOffset;

    return refinedPeak * sampleRate / fftSize;
  }

  Map<String, dynamic> _frequencyToNote(double frequency) {
    if (frequency <= 0) {
      return {'note': 'No note', 'confidence': 0.0};
    }

    // Calculate the number of semitones from A4 (440 Hz)
    final semitonesFromA4 = 12 * log(frequency / 440) / ln2;
    final roundedSemitones = semitonesFromA4.round();

    // Calculate the expected frequency for the detected note
    final expectedFrequency = 440 * pow(2, roundedSemitones / 12);

    // Calculate confidence based on how close the frequency is to the expected note
    final centsDifference = 1200 * log(frequency / expectedFrequency) / ln2;
    final confidence = max(
      0.0,
      1.0 - (centsDifference.abs() / 50),
    ); // 50 cents tolerance

    // Only show notes with reasonable confidence
    if (confidence < 0.3) {
      return {'note': 'Unclear', 'confidence': confidence};
    }

    // Get note name and octave
    final noteIndex = (roundedSemitones + 9) % 12; // +9 to shift A to index 9
    final octave = 4 + ((roundedSemitones + 9) ~/ 12);

    final noteName = noteNames[noteIndex];
    final fullNoteName = '$noteName$octave';

    // Add cents indication for tuning
    String displayNote = fullNoteName;
    if (centsDifference.abs() > 5) {
      final centsRounded = centsDifference.round();
      displayNote += centsRounded > 0
          ? ' +${centsRounded}¢'
          : ' ${centsRounded}¢';
    }

    return {
      'note': displayNote,
      'confidence': confidence,
      'cents': centsDifference,
    };
  }

  Color _getConfidenceColor(double confidence) {
    if (confidence > 0.8) return Colors.green;
    if (confidence > 0.6) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Note Detector'),
        centerTitle: true,
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.blue.shade200, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.shade100,
                      blurRadius: 10,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      'Detected Note',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.blue.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      _detectedNote,
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade800,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 16),
                    Text(
                      '${_detectedFrequency.toStringAsFixed(1)} Hz',
                      style: TextStyle(
                        fontSize: 24,
                        color: Colors.blue.shade600,
                      ),
                    ),
                    SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: Colors.blue.shade100,
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: _confidence,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: _getConfidenceColor(_confidence),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Confidence: ${(_confidence * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 16,
                        color: _getConfidenceColor(_confidence),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 48),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: (_isRecording ? Colors.red : Colors.blue)
                          .withOpacity(0.3),
                      blurRadius: 15,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _isRecording ? _stopRecording : _startRecording,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isRecording
                        ? Colors.red.shade600
                        : Colors.blue.shade600,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_isRecording ? Icons.stop : Icons.mic, size: 24),
                      SizedBox(width: 12),
                      Text(
                        _isRecording ? 'Stop Recording' : 'Start Recording',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 32),
              if (_isRecording)
                Column(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.blue.shade600,
                        ),
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Listening for audio...',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade600,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              if (!_isRecording && _detectedNote == "No note detected")
                Text(
                  'Tap the microphone to start detecting notes',
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
