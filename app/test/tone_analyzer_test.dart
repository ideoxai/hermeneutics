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

  test('cooldown prevents duplicate events for one shouting spell', () {
    final a = makeAnalyzer();
    feed(a, 'a', 60, 3000);
    feed(a, 'a', 78, 4000); // long spell, still within cooldown
    expect(a.events, hasLength(1));
  });
}
