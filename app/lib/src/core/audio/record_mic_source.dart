import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:record/record.dart';

import '../models/models.dart';
import 'mic_source.dart';

/// Real microphone via the `record` plugin, in streaming mode: PCM chunks
/// are reduced to RMS dBFS values in memory and discarded immediately —
/// no audio ever touches the disk (the free-plan privacy guarantee).
///
/// Platform chunk sizes vary wildly (20–60 chunks/s is common), so samples
/// are re-windowed into fixed 100 ms frames: the downstream pipeline runs
/// at the designed ~10 Hz on every device and the RMS window — and with it
/// the tone-detection behavior — does not depend on the platform's buffer
/// size.
class RecordMicSource implements MicSource {
  static const _sampleRate = 16000;
  static const _samplesPerWindow = _sampleRate ~/ 10; // 100 ms

  final AudioRecorder _recorder = AudioRecorder();
  final _controller = StreamController<AmplitudeFrame>();
  StreamSubscription<Uint8List>? _sub;

  double _sumSquares = 0;
  int _samples = 0;
  bool _disposed = false;

  @override
  Stream<AmplitudeFrame> get frames => _controller.stream;

  @override
  Future<bool> start() async {
    if (!await _recorder.hasPermission()) return false;
    final stream = await _recorder.startStream(const RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: _sampleRate,
      numChannels: 1,
    ));
    _sub = stream.listen(_onChunk);
    return true;
  }

  void _onChunk(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    final samples = bytes.lengthInBytes ~/ 2;
    for (var i = 0; i < samples; i++) {
      final s = data.getInt16(i * 2, Endian.little) / 32768.0;
      _sumSquares += s * s;
      if (++_samples < _samplesPerWindow) continue;
      final rms = math.sqrt(_sumSquares / _samples);
      final dbfs = rms <= 1e-8 ? -160.0 : 20 * math.log(rms) / math.ln10;
      if (!_controller.isClosed) {
        _controller.add(AmplitudeFrame(at: DateTime.now(), dbfs: dbfs));
      }
      _sumSquares = 0;
      _samples = 0;
    }
  }

  @override
  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    if (await _recorder.isRecording()) await _recorder.stop();
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stop();
    await _recorder.dispose();
    await _controller.close();
  }
}
