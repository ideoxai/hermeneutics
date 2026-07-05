import 'package:flutter_test/flutter_test.dart';
import 'package:hermeneutics/src/core/analysis/mode_classifier.dart';
import 'package:hermeneutics/src/core/analysis/session_stats.dart';

SessionStats stats({
  required Map<String, int> talkSeconds,
  Map<String, int> longestSeconds = const {},
  Map<String, int> toneEvents = const {},
  Map<String, double> avgDb = const {},
  int sessionSeconds = 600,
  int turnsPerSpeaker = 10,
}) {
  final ids = talkSeconds.keys.toList();
  return SessionStats(
    speakerIds: ids,
    sessionDuration: Duration(seconds: sessionSeconds),
    talkTime: talkSeconds.map((k, v) => MapEntry(k, Duration(seconds: v))),
    longestMonologue: {
      for (final id in ids)
        id: Duration(seconds: longestSeconds[id] ?? 20),
    },
    turnCount: {for (final id in ids) id: turnsPerSpeaker},
    toneEventCount: {for (final id in ids) id: toneEvents[id] ?? 0},
    avgDb: {for (final id in ids) id: avgDb[id] ?? 62},
    peakDb: {for (final id in ids) id: (avgDb[id] ?? 62) + 8},
  );
}

void main() {
  const classifier = ModeClassifier();

  test('hogging the talk time with long monologues earns modo cuñao', () {
    final result = classifier.classify(stats(
      talkSeconds: {'a': 420, 'b': 90},
      longestSeconds: {'a': 120},
    ));
    expect(result.map((m) => m.id), contains('cunao'));
  });

  test('balanced calm dialogue earns modo respeto', () {
    final result = classifier.classify(stats(
      talkSeconds: {'a': 300, 'b': 280},
    ));
    expect(result.map((m) => m.id).toList(), ['respeto']);
  });

  test('a three-minute monologue earns modo sermón first', () {
    final result = classifier.classify(stats(
      talkSeconds: {'a': 400, 'b': 100},
      longestSeconds: {'a': 200},
    ));
    expect(result.first.id, 'sermon');
  });

  test('repeated tone elevations on both sides earn modo bronca', () {
    final result = classifier.classify(stats(
      talkSeconds: {'a': 250, 'b': 250},
      toneEvents: {'a': 3, 'b': 2},
    ));
    expect(result.map((m) => m.id), contains('bronca'));
  });

  test('a near-silent participant earns modo funcionario', () {
    final result = classifier.classify(stats(
      talkSeconds: {'a': 300, 'b': 30},
      longestSeconds: {'a': 40},
    ));
    expect(result.map((m) => m.id), contains('funcionario'));
  });

  test('a completely silent participant still earns modo funcionario', () {
    final result = classifier.classify(stats(
      talkSeconds: {'a': 300, 'b': 0},
      longestSeconds: {'a': 40},
    ));
    expect(result.map((m) => m.id), contains('funcionario'));
  });

  test('a quiet speaker with long turns is not a funcionario', () {
    final result = classifier.classify(stats(
      talkSeconds: {'a': 630, 'b': 90},
      longestSeconds: {'a': 40},
      turnsPerSpeaker: 10, // b averages 9 s per turn: quiet, not monosyllabic
    ));
    expect(result.map((m) => m.id), isNot(contains('funcionario')));
  });

  test('a session too short for a verdict falls back to modo tertulia', () {
    final result = classifier.classify(stats(
      talkSeconds: {'a': 10, 'b': 5},
      sessionSeconds: 20,
    ));
    expect(result.map((m) => m.id).toList(), ['tertulia']);
  });

  test('an unremarkable conversation falls back to modo tertulia', () {
    final result = classifier.classify(stats(
      // 62/38: not balanced enough for respeto, not hogging enough for cuñao.
      talkSeconds: {'a': 310, 'b': 190},
    ));
    expect(result.map((m) => m.id).toList(), ['tertulia']);
  });

  test('semantic modes are declared as transcript-based (premium)', () {
    for (final mode in ModeCatalog.semanticModes) {
      expect(mode.source, AnalysisSource.transcript);
    }
    for (final mode in ModeCatalog.deviceModes) {
      expect(mode.source, AnalysisSource.device);
    }
  });
}
