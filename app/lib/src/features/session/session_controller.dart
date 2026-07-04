import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/analysis/decibel_stats.dart';
import '../../core/analysis/session_stats.dart';
import '../../core/analysis/tone_analyzer.dart';
import '../../core/analysis/turn_tracker.dart';
import '../../core/audio/mic_source.dart';
import '../../core/models/models.dart';

/// Wires the mic stream into the analysis core and exposes live state to
/// the session screen.
class SessionController extends ChangeNotifier {
  final List<Speaker> speakers;
  final MicSource mic;
  final DecibelConverter converter;
  final ToneAnalyzer toneAnalyzer;
  late final TurnTracker tracker;

  StreamSubscription<AmplitudeFrame>? _sub;
  Timer? _ticker;

  double currentDb = 0;
  ToneEvent? lastToneEvent;
  bool micDenied = false;
  bool finished = false;

  SessionController({
    required this.speakers,
    required this.mic,
    this.converter = const DecibelConverter(),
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
    tracker.start();
    final ok = await mic.start();
    if (!ok) {
      micDenied = true;
      notifyListeners();
      return;
    }
    _sub = mic.frames.listen(_onFrame);
    // The chess clock advances continuously; repaint at 5 Hz.
    _ticker = Timer.periodic(
        const Duration(milliseconds: 200), (_) => notifyListeners());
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
    notifyListeners();
  }

  Future<SessionStats> finish() async {
    finished = true;
    _ticker?.cancel();
    await _sub?.cancel();
    await mic.stop();
    tracker.stop();
    notifyListeners();
    return SessionStats.fromSession(
      speakerIds: [for (final s in speakers) s.id],
      sessionDuration: tracker.sessionDuration,
      segments: tracker.segments,
      toneEvents: toneAnalyzer.events,
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _sub?.cancel();
    if (!finished) mic.stop();
    super.dispose();
  }
}
