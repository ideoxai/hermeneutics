import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/analysis/decibel_stats.dart';
import '../../core/analysis/session_stats.dart';
import '../../core/analysis/tone_analyzer.dart';
import '../../core/analysis/turn_tracker.dart';
import '../../core/audio/mic_source.dart';
import '../../core/entitlements.dart';
import '../../core/models/models.dart';

/// Wires the mic stream into the analysis core and exposes live state to
/// the session screen. Owns the [MicSource]: it is disposed here, exactly
/// once, on finish or on controller disposal.
class SessionController extends ChangeNotifier {
  final List<Speaker> speakers;
  final MicSource mic;
  final DecibelConverter converter;
  final Entitlements entitlements;
  final ToneAnalyzer toneAnalyzer;
  late final TurnTracker tracker;

  StreamSubscription<AmplitudeFrame>? _sub;
  Timer? _ticker;
  bool _disposed = false;
  Future<SessionStats>? _finishing;

  double currentDb = 0;
  ToneEvent? lastToneEvent;
  bool micDenied = false;
  bool finished = false;

  /// Free-plan session cap reached; the view auto-finishes when set.
  bool timeLimitReached = false;

  /// Shares recomputed once per tick (not per panel per rebuild).
  Map<String, double> sharesSnapshot = const {};

  SessionController({
    required this.speakers,
    required this.mic,
    this.converter = const DecibelConverter(),
    this.entitlements = Entitlements.free,
    ToneAnalyzer? toneAnalyzer,
  }) : toneAnalyzer = toneAnalyzer ?? ToneAnalyzer() {
    tracker = TurnTracker(speakerIds: [for (final s in speakers) s.id]);
  }

  Speaker? get activeSpeaker {
    final id = tracker.activeSpeakerId;
    if (id == null) return null;
    return speakers.firstWhere((s) => s.id == id);
  }

  /// True right after an elevation, so the UI can flash an alert.
  bool get toneAlertActive =>
      lastToneEvent != null &&
      DateTime.now().difference(lastToneEvent!.at) <
          const Duration(seconds: 3);

  Future<void> start() async {
    // Subscribe before starting the mic so no early frame is dropped.
    _sub = mic.frames.listen(_onFrame);
    bool ok;
    try {
      ok = await mic.start();
    } catch (_) {
      // Recorder busy / platform error: same dead-mic UI as a denial.
      ok = false;
    }
    if (_disposed) {
      // The user left the screen while the permission dialog was open:
      // release the mic instead of letting it record with no owner.
      await mic.dispose();
      return;
    }
    if (!ok) {
      await _sub?.cancel();
      _sub = null;
      micDenied = true;
      notifyListeners();
      return;
    }
    // The clock starts only once audio is flowing, so time spent in the
    // permission dialog does not count as session (or silence) time.
    tracker.start();
    _ticker =
        Timer.periodic(const Duration(milliseconds: 200), (_) => _tick());
  }

  void _tick() {
    final limit = entitlements.maxSessionDuration;
    if (limit != null && !finished && tracker.sessionDuration >= limit) {
      timeLimitReached = true;
    }
    sharesSnapshot = tracker.shares;
    _safeNotify();
  }

  void _onFrame(AmplitudeFrame frame) {
    currentDb = converter.splFromDbfs(frame.dbfs);
    tracker.addFrame(frame.at, currentDb);
    final active = tracker.activeSpeakerId;
    if (active != null) {
      final event = toneAnalyzer.addFrame(frame.at, active, currentDb);
      if (event != null) lastToneEvent = event;
    }
  }

  void tap(int index) {
    tracker.tap(index);
    sharesSnapshot = tracker.shares;
    _safeNotify();
  }

  /// Idempotent: concurrent calls (double tap, auto-finish racing a manual
  /// tap) share the same future.
  Future<SessionStats> finish() => _finishing ??= _doFinish();

  Future<SessionStats> _doFinish() async {
    finished = true;
    _ticker?.cancel();
    await _sub?.cancel();
    _sub = null;
    await mic.dispose();
    tracker.stop();
    _safeNotify();
    return SessionStats.fromSession(
      speakerIds: [for (final s in speakers) s.id],
      sessionDuration: tracker.sessionDuration,
      segments: tracker.segments,
      toneEvents: toneAnalyzer.events,
    );
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _sub?.cancel();
    if (!finished) mic.dispose();
    super.dispose();
  }
}
