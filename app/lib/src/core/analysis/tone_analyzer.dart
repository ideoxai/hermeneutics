import '../models/models.dart';
import 'decibel_stats.dart';

/// Detects sustained tone elevations per speaker.
///
/// Keeps an exponential moving average of each voice's calm level and emits
/// a [ToneEvent] when the level exceeds `baseline + triggerDeltaDb` for at
/// least [sustain]. One shouting spell produces one event: after firing,
/// the voice must drop below the trigger before a new candidate can arm,
/// and [cooldown] additionally spaces events from rapid dip-spike cycles.
/// Only calm voiced frames feed the baseline, so shouting does not drag it
/// upward.
class ToneAnalyzer {
  final double voiceThresholdDb;
  final double triggerDeltaDb;
  final Duration sustain;
  final Duration cooldown;
  final double baselineAlpha;

  /// Frames only arrive for the active speaker; a gap longer than this
  /// means the speaker was away, and any half-armed candidate from their
  /// previous turn is discarded instead of satisfying [sustain] instantly.
  final Duration inactivityReset;

  ToneAnalyzer({
    this.voiceThresholdDb = kDefaultVoiceThresholdDb,
    this.triggerDeltaDb = 10,
    this.sustain = const Duration(milliseconds: 600),
    this.cooldown = const Duration(seconds: 6),
    this.baselineAlpha = 0.05,
    this.inactivityReset = const Duration(milliseconds: 500),
  });

  final Map<String, double> _baseline = {};
  final Map<String, DateTime> _candidateStart = {};
  final Map<String, DateTime> _lastEvent = {};
  final Map<String, DateTime> _lastFrameAt = {};
  final Set<String> _mustCalmDown = {};
  final List<ToneEvent> _events = [];

  List<ToneEvent> get events => List.unmodifiable(_events);

  double? baselineOf(String speakerId) => _baseline[speakerId];

  /// Feed one frame attributed to [speakerId]. Returns the confirmed event,
  /// if this frame completed one.
  ToneEvent? addFrame(DateTime at, String speakerId, double db) {
    final lastSeen = _lastFrameAt[speakerId];
    if (lastSeen != null && at.difference(lastSeen) > inactivityReset) {
      _candidateStart.remove(speakerId);
    }
    _lastFrameAt[speakerId] = at;

    if (db < voiceThresholdDb) {
      _candidateStart.remove(speakerId);
      _mustCalmDown.remove(speakerId);
      return null;
    }
    final base = _baseline[speakerId];
    if (base == null) {
      _baseline[speakerId] = db;
      return null;
    }
    if (db < base + triggerDeltaDb) {
      _candidateStart.remove(speakerId);
      _mustCalmDown.remove(speakerId);
      _baseline[speakerId] = base + baselineAlpha * (db - base);
      return null;
    }
    // Still shouting since the last event: same spell, no new candidate.
    if (_mustCalmDown.contains(speakerId)) return null;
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
    _mustCalmDown.add(speakerId);
    return event;
  }
}
