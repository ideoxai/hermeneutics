import '../models/models.dart';
import 'decibel_stats.dart';

/// Chess-clock logic for a conversation.
///
/// Feed it dB frames (already converted to estimated SPL). A frame at or
/// above [voiceThresholdDb] counts as voice. Turns change two ways:
///
/// * **Manual** — [tap] gives the clock to a speaker, like hitting a chess
///   clock. Tapping the active speaker closes their turn (clock idle).
/// * **Automatic** — sustained silence ([autoSwitchPause]) closes the open
///   turn; the next voiced frame starts the next speaker in rotation.
///   This is the MVP heuristic (docs/decisiones.md D5); real speaker
///   diarization replaces the rotation in phase 2.
class TurnTracker {
  final List<String> speakerIds;
  final double voiceThresholdDb;
  final Duration autoSwitchPause;
  final bool autoSwitch;
  final DateTime Function() _now;

  TurnTracker({
    required this.speakerIds,
    this.voiceThresholdDb = kDefaultVoiceThresholdDb,
    this.autoSwitchPause = const Duration(milliseconds: 1400),
    this.autoSwitch = true,
    DateTime Function()? clock,
  })  : assert(speakerIds.length >= 2, 'a conversation needs two voices'),
        _now = clock ?? DateTime.now;

  DateTime? _sessionStart;
  DateTime? _sessionEnd;
  int? _activeIndex;
  DateTime? _activeSince;
  DateTime? _lastVoicedAt;
  int _lastClosedIndex = -1; // rotation starts at speaker 0

  final Map<String, Duration> _accumulated = {};
  final List<TurnSegment> _segments = [];

  // dB aggregation for the open segment.
  double _dbSum = 0;
  int _dbCount = 0;
  double _dbPeak = 0;

  bool get isRunning => _sessionStart != null && _sessionEnd == null;
  String? get activeSpeakerId =>
      _activeIndex == null ? null : speakerIds[_activeIndex!];
  List<TurnSegment> get segments => List.unmodifiable(_segments);
  DateTime? get sessionStart => _sessionStart;

  void start() => _sessionStart ??= _now();

  void stop() {
    if (!isRunning) return;
    final at = _now();
    _closeSegment(at);
    _sessionEnd = at;
  }

  /// Manual chess-clock tap.
  void tap(int index) {
    if (!isRunning || index < 0 || index >= speakerIds.length) return;
    final at = _now();
    if (_activeIndex == index) {
      _closeSegment(at);
      return;
    }
    _closeSegment(at);
    _openSegment(index, at);
  }

  void addFrame(DateTime at, double db) {
    if (!isRunning) return;
    if (db >= voiceThresholdDb) {
      // Voice: open a turn if the clock is idle, then accumulate.
      if (_activeIndex == null) _openSegment(_nextIndex, at);
      _lastVoicedAt = at;
      _dbSum += db;
      _dbCount++;
      if (db > _dbPeak) _dbPeak = db;
    } else if (autoSwitch &&
        _activeIndex != null &&
        _lastVoicedAt != null &&
        at.difference(_lastVoicedAt!) >= autoSwitchPause) {
      // Sustained silence: close the turn at the last voiced moment and
      // leave the clock idle until the next voice.
      _closeSegment(_lastVoicedAt!);
    }
  }

  int get _nextIndex => (_lastClosedIndex + 1) % speakerIds.length;

  void _openSegment(int index, DateTime at) {
    _activeIndex = index;
    _activeSince = at;
    _lastVoicedAt = at;
    _dbSum = 0;
    _dbCount = 0;
    _dbPeak = 0;
  }

  void _closeSegment(DateTime at) {
    final index = _activeIndex;
    final since = _activeSince;
    if (index == null || since == null) return;
    final end = at.isAfter(since) ? at : since;
    final id = speakerIds[index];
    // A tap while the clock is idle sets _lastVoicedAt with no voice; if
    // silence follows, the auto-close would record a zero-length phantom
    // turn that inflates turnCount. Drop turns that carried no voice.
    if (end.isAfter(since) || _dbCount > 0) {
      _segments.add(TurnSegment(
        speakerId: id,
        start: since,
        end: end,
        avgDb: _dbCount == 0 ? 0 : _dbSum / _dbCount,
        peakDb: _dbPeak,
      ));
      _accumulated[id] =
          (_accumulated[id] ?? Duration.zero) + end.difference(since);
    }
    _lastClosedIndex = index;
    _activeIndex = null;
    _activeSince = null;
  }

  /// Accumulated talk time, including the open turn if [speakerId] holds it.
  Duration elapsed(String speakerId) {
    var total = _accumulated[speakerId] ?? Duration.zero;
    if (activeSpeakerId == speakerId && _activeSince != null) {
      total += (_sessionEnd ?? _now()).difference(_activeSince!);
    }
    return total;
  }

  Duration get totalTalk =>
      speakerIds.fold(Duration.zero, (sum, id) => sum + elapsed(id));

  Duration get sessionDuration => _sessionStart == null
      ? Duration.zero
      : (_sessionEnd ?? _now()).difference(_sessionStart!);

  /// Share of total talk time per speaker, in `[0, 1]`.
  Map<String, double> get shares =>
      sharesFromTalk({for (final id in speakerIds) id: elapsed(id)});
}
