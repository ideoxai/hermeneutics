import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:record/record.dart';

import '../models/models.dart';
import 'mic_source.dart';

/// Real microphone via the `record` plugin, in streaming mode: PCM chunks
/// are reduced to an RMS dBFS value in memory and discarded immediately —
/// no audio ever touches the disk (the free-plan privacy guarantee).
class RecordMicSource implements MicSource {
  final AudioRecorder _recorder = AudioRecorder();
  final _controller = StreamController<AmplitudeFrame>.broadcast();
  StreamSubscription<Uint8List>? _sub;

  @override
  Stream<AmplitudeFrame> get frames => _controller.stream;

  @override
  Future<bool> start() async {
    if (!await _recorder.hasPermission()) return false;
    final stream = await _recorder.startStream(const RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: 16000,
      numChannels: 1,
    ));
    _sub = stream.listen((chunk) {
      _controller.add(AmplitudeFrame(
        at: DateTime.now(),
        dbfs: _dbfsFromPcm16(chunk),
      ));
    });
    return true;
  }

  @override
  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    if (await _recorder.isRecording()) await _recorder.stop();
  }

  static double _dbfsFromPcm16(Uint8List bytes) {
    final samples = bytes.lengthInBytes ~/ 2;
    if (samples == 0) return -160;
    final data = ByteData.sublistView(bytes);
    var sumSquares = 0.0;
    for (var i = 0; i < samples; i++) {
      final s = data.getInt16(i * 2, Endian.little) / 32768.0;
      sumSquares += s * s;
    }
    final rms = math.sqrt(sumSquares / samples);
    return rms <= 1e-8 ? -160 : 20 * math.log(rms) / math.ln10;
  }
}
