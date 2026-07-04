import '../models/models.dart';

/// Detects sustained tone elevations per speaker.
///
/// Keeps an exponential moving average of each voice's calm level and emits
/// a [ToneEvent] when the level exceeds `baseline + triggerDeltaDb` for at
/// least [sustain], with a [cooldown] so one shouting spell produces one
/// event. Only calm voiced frames feed the baseline, so shouting does not
/// drag it upward.
class ToneAnalyzer {
  final double voiceThresholdDb;
  final double triggerDeltaDb;
  final Duration sustain;
  final Duration cooldown;
  final double baselineAlpha;

  ToneAnalyzer({
    this.voiceThresholdDb = 45,
    this.triggerDeltaDb = 10,
    this.sustain = const Duration(milliseconds: 600),
    this.cooldown = const Duration(seconds: 6),
    this.baselineAlpha = 0.05,
  });

  final Map<String, double> _baseline = {};
  final Map<String, DateTime> _candidateStart = {};
  final Map<String, DateTime> _lastEvent = {};
  final List<ToneEvent> _events = [];

  List<ToneEvent> get events => List.unmodifiable(_events);

  double? baselineOf(String speakerId) => _baseline[speakerId];

  /// Feed one frame attributed to [speakerId]. Returns the confirmed event,
  /// if this frame completed one.
  ToneEvent? addFrame(DateTime at, String speakerId, double db) {
    if (db < voiceThresholdDb) {
      _candidateStart.remove(speakerId);
      return null;
    }
    final base = _baseline[speakerId];
    if (base == null) {
      _baseline[speakerId] = db;
      return null;
    }
    if (db < base + triggerDeltaDb) {
      _candidateStart.remove(speakerId);
      _baseline[speakerId] = base + baselineAlpha * (db - base);
      return null;
    }
    final start = _candidateStart[speakerId];
    if (start == null) {
      _candidateStart[speakerId] = at;
      return null;
    }
    if (at.difference(start) < sustain) return null;
    final last = _lastEvent[speakerId];
    if (last != null && at.difference(last) < cooldown) return null;
    final event =
        ToneEvent(at: at, speakerId: speakerId, db: db, baselineDb: base);
    _events.add(event);
    _lastEvent[speakerId] = at;
    _candidateStart.remove(speakerId);
    return event;
  }
}
