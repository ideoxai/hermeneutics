import 'dart:async';
import 'dart:math' as math;

import '../models/models.dart';

/// Abstraction over the microphone: a ~10 Hz stream of dBFS amplitude
/// frames. In the free plan this is all we ever take from the mic — audio
/// is never written to disk or uploaded.
abstract class MicSource {
  /// Starts capture. Returns false if permission was denied. May throw on
  /// platform errors (recorder busy); callers must handle both.
  Future<bool> start();

  Future<void> stop();

  /// Releases the underlying platform resources. The source cannot be
  /// reused afterwards. Owners must call this exactly once per session.
  Future<void> dispose();

  /// Single-subscription: one session, one listener.
  Stream<AmplitudeFrame> get frames;
}

/// Simulated microphone for demo mode, emulators and widget tests:
/// alternates speech bursts and pauses with a random walk, with an
/// occasional "shouting" spell to exercise tone detection.
class FakeMicSource implements MicSource {
  final Duration interval;
  final math.Random _random;
  late final StreamController<AmplitudeFrame> _controller =
      StreamController<AmplitudeFrame>(onCancel: stop);
  Timer? _timer;

  bool _speaking = false;
  bool _shouting = false;
  int _phaseTicksLeft = 0;
  double _dbfs = -70;

  FakeMicSource({this.interval = const Duration(milliseconds: 100), int? seed})
      : _random = math.Random(seed);

  @override
  Stream<AmplitudeFrame> get frames => _controller.stream;

  @override
  Future<bool> start() async {
    _timer ??= Timer.periodic(interval, (_) => _tick());
    return true;
  }

  @override
  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
  }

  bool _disposed = false;

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stop();
    await _controller.close();
  }

  void _tick() {
    if (_phaseTicksLeft <= 0) _nextPhase();
    _phaseTicksLeft--;

    final target = _speaking ? (_shouting ? -12.0 : -30.0) : -70.0;
    _dbfs += (target - _dbfs) * 0.4 + (_random.nextDouble() - 0.5) * 6;
    _dbfs = _dbfs.clamp(-90.0, 0.0);
    if (!_controller.isClosed) {
      _controller.add(AmplitudeFrame(at: DateTime.now(), dbfs: _dbfs));
    }
  }

  void _nextPhase() {
    if (_speaking) {
      // End of a burst: usually a short pause, sometimes keep talking.
      if (_random.nextDouble() < 0.6) {
        _speaking = false;
        _shouting = false;
        _phaseTicksLeft = 8 + _random.nextInt(18); // 0.8–2.6 s pause
        return;
      }
    } else {
      _speaking = true;
    }
    _shouting = _random.nextDouble() < 0.15;
    _phaseTicksLeft = 20 + _random.nextInt(60); // 2–8 s of speech
  }
}
