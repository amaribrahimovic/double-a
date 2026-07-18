import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../utils/audio/pitch_detector.dart';
import '../utils/audio/wav_writer.dart';

/// Owns the microphone for a recording take. Streams PCM16 from [AudioRecorder],
/// derives a live fundamental frequency for each analysis window (emitted on
/// [pitchStream]), and accumulates the raw PCM so the finished take can be
/// written to a WAV file for later upload/scoring.
///
/// Everything is best-effort: on a device without a usable mic (e.g. a bare
/// simulator) `start()` returns false and the recording UI still runs off its
/// own timeline — the live pitch dot simply won't move.
class PitchService {
  PitchService({this.sampleRate = 16000});

  final int sampleRate;

  final AudioRecorder _recorder = AudioRecorder();
  final PitchDetector _detector = const PitchDetector(sampleRate: 16000);
  final BytesBuilder _pcm = BytesBuilder(copy: false);

  StreamController<double>? _pitchController;
  StreamSubscription<Uint8List>? _sub;

  // ~2048-sample analysis window (4096 bytes of PCM16).
  static const int _windowBytes = 4096;
  final BytesBuilder _window = BytesBuilder(copy: false);

  /// Live F0 estimates in Hz (0 = unvoiced/silent). Broadcast so the UI can
  /// (re)subscribe freely.
  Stream<double> get pitchStream =>
      (_pitchController ??= StreamController<double>.broadcast()).stream;

  bool get isRecording => _sub != null;

  Future<bool> hasPermission() => _recorder.hasPermission();

  /// Begin streaming + accumulating. Returns false if the mic is unavailable.
  Future<bool> start() async {
    if (isRecording) return true;
    try {
      if (!await _recorder.hasPermission()) return false;
      _pcm.clear();
      _window.clear();
      _pitchController ??= StreamController<double>.broadcast();

      final stream = await _recorder.startStream(
        RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: sampleRate,
          numChannels: 1,
        ),
      );

      _sub = stream.listen(
        _onChunk,
        onError: (_) {},
        cancelOnError: false,
      );
      return true;
    } catch (_) {
      await _cleanup();
      return false;
    }
  }

  void _onChunk(Uint8List chunk) {
    _pcm.add(chunk);
    _window.add(chunk);
    if (_window.length >= _windowBytes) {
      final bytes = _window.toBytes();
      _window.clear();
      final hz = _detector.detectFromPcm16(bytes);
      _pitchController?.add(hz);
    }
  }

  /// Stop the take and flush the accumulated PCM to a WAV file. Returns the
  /// file path, or null if nothing was captured / on failure.
  Future<String?> stop() async {
    if (!isRecording) return null;
    try {
      await _recorder.stop();
    } catch (_) {}
    await _sub?.cancel();
    _sub = null;

    final pcm = _pcm.toBytes();
    if (pcm.isEmpty) return null;
    try {
      final wav = WavWriter.fromPcm16(pcm, sampleRate: sampleRate);
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/take_${DateTime.now().millisecondsSinceEpoch}.wav';
      await File(path).writeAsBytes(wav, flush: true);
      return path;
    } catch (_) {
      return null;
    }
  }

  Future<void> _cleanup() async {
    await _sub?.cancel();
    _sub = null;
    try {
      await _recorder.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await _cleanup();
    await _pitchController?.close();
    _pitchController = null;
    await _recorder.dispose();
  }
}
