import 'package:flutter_test/flutter_test.dart';
import 'package:hermeneutics/src/core/analysis/tone_analyzer.dart';

void main() {
  late DateTime now;

  ToneAnalyzer makeAnalyzer() => ToneAnalyzer(
        voiceThresholdDb: 45,
        triggerDeltaDb: 10,
        sustain: const Duration(milliseconds: 600),
        cooldown: const Duration(seconds: 6),
      );

  setUp(() {
    now = DateTime(2026, 1, 1, 12);
  });

  void feed(ToneAnalyzer a, String speaker, double db, int ms) {
    for (var elapsed = 0; elapsed < ms; elapsed += 100) {
      now = now.add(const Duration(milliseconds: 100));
      a.addFrame(now, speaker, db);
    }
  }

  test('sustained rise over the baseline emits exactly one event', () {
    final a = makeAnalyzer();
    feed(a, 'a', 60, 3000); // calm speech establishes the baseline
    feed(a, 'a', 75, 1500); // shouting spell
    expect(a.events, hasLength(1));
    final event = a.events.single;
    expect(event.speakerId, 'a');
    expect(event.deltaDb, greaterThanOrEqualTo(10));
  });

  test('a short spike does not trigger', () {
    final a = makeAnalyzer();
    feed(a, 'a', 60, 3000);
    feed(a, 'a', 75, 300); // shorter than the sustain window
    feed(a, 'a', 60, 1000);
    expect(a.events, isEmpty);
  });

  test('silence resets the elevation candidate', () {
    final a = makeAnalyzer();
    feed(a, 'a', 60, 3000);
    feed(a, 'a', 75, 400);
    feed(a, 'a', 20, 200); // below voice threshold
    feed(a, 'a', 75, 400);
    expect(a.events, isEmpty);
  });

  test('baselines are tracked per speaker', () {
    final a = makeAnalyzer();
    feed(a, 'a', 55, 2000); // a is soft-spoken
    feed(a, 'b', 70, 2000); // b is naturally loud
    // 70 dB would be an elevation for a, but it is b's normal level.
    expect(a.events, isEmpty);
    feed(a, 'a', 70, 1000); // the same level IS an elevation for a
    expect(a.events, hasLength(1));
    expect(a.events.single.speakerId, 'a');
  });

  test('one continuous shout emits a single event even past the cooldown',
      () {
    final a = makeAnalyzer();
    feed(a, 'a', 60, 3000);
    feed(a, 'a', 78, 10000); // 10 s non-stop, longer than the 6 s cooldown
    expect(a.events, hasLength(1));
    feed(a, 'a', 60, 500); // calms down: the spell is over
    feed(a, 'a', 78, 1000); // a NEW spell fires a second event
    expect(a.events, hasLength(2));
  });

  test('a stale candidate does not fire instantly when the speaker returns',
      () {
    final a = makeAnalyzer();
    feed(a, 'a', 60, 3000); // baseline
    feed(a, 'a', 75, 300); // candidate armed, then the speaker loses the turn
    now = now.add(const Duration(seconds: 30)); // inactive: no frames arrive
    feed(a, 'a', 75, 300); // back and loud: sustain must restart from zero
    expect(a.events, isEmpty);
    feed(a, 'a', 75, 500); // now the sustain window is genuinely met
    expect(a.events, hasLength(1));
  });
}
