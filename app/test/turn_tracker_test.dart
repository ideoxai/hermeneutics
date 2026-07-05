import 'package:flutter_test/flutter_test.dart';
import 'package:hermeneutics/src/core/analysis/turn_tracker.dart';

void main() {
  late DateTime now;

  TurnTracker makeTracker() => TurnTracker(
        speakerIds: ['a', 'b'],
        voiceThresholdDb: 45,
        autoSwitchPause: const Duration(milliseconds: 1000),
        clock: () => now,
      );

  setUp(() {
    now = DateTime(2026, 1, 1, 12);
  });

  /// Feeds [ms] of frames at [db], advancing the fake clock 100 ms per frame.
  void feed(TurnTracker t, {required double db, required int ms}) {
    for (var elapsed = 0; elapsed < ms; elapsed += 100) {
      now = now.add(const Duration(milliseconds: 100));
      t.addFrame(now, db);
    }
  }

  test('first voice gives the clock to speaker 0', () {
    final t = makeTracker()..start();
    expect(t.activeSpeakerId, isNull);
    feed(t, db: 60, ms: 500);
    expect(t.activeSpeakerId, 'a');
    expect(t.elapsed('a'), greaterThan(Duration.zero));
    expect(t.elapsed('b'), Duration.zero);
  });

  test('sustained silence closes the turn; next voice rotates to speaker b',
      () {
    final t = makeTracker()..start();
    feed(t, db: 60, ms: 2000); // a speaks ~2 s
    feed(t, db: 30, ms: 1500); // silence beyond the pause threshold
    expect(t.activeSpeakerId, isNull);
    expect(t.segments, hasLength(1));
    expect(t.segments.single.speakerId, 'a');

    feed(t, db: 60, ms: 1000); // next voice
    expect(t.activeSpeakerId, 'b');
    expect(t.elapsed('a').inMilliseconds, closeTo(2000, 200));
  });

  test('short pauses do not close the turn', () {
    final t = makeTracker()..start();
    feed(t, db: 60, ms: 1000);
    feed(t, db: 30, ms: 500); // below the 1000 ms pause threshold
    feed(t, db: 60, ms: 1000);
    expect(t.activeSpeakerId, 'a');
    expect(t.segments, isEmpty);
  });

  test('manual tap passes the clock like a chess clock', () {
    final t = makeTracker()..start();
    feed(t, db: 60, ms: 1000); // a holds the clock
    t.tap(1);
    expect(t.activeSpeakerId, 'b');
    feed(t, db: 60, ms: 1000);
    expect(t.elapsed('b').inMilliseconds, closeTo(1000, 150));
    // Tapping the active speaker closes their turn (idle clock).
    t.tap(1);
    expect(t.activeSpeakerId, isNull);
  });

  test('stop closes the open segment and freezes elapsed time', () {
    final t = makeTracker()..start();
    feed(t, db: 60, ms: 1500);
    t.stop();
    final frozen = t.elapsed('a');
    now = now.add(const Duration(seconds: 10));
    expect(t.elapsed('a'), frozen);
    expect(t.isRunning, isFalse);
    expect(t.segments.single.peakDb, greaterThanOrEqualTo(60));
  });

  test('a tap with no voice afterwards leaves no phantom segment', () {
    final t = makeTracker()..start();
    t.tap(0); // tap while idle, nobody speaks
    feed(t, db: 30, ms: 2000); // sustained silence auto-closes the turn
    expect(t.segments, isEmpty);
    expect(t.elapsed('a'), Duration.zero);
  });

  test('shares of talk time sum to one', () {
    final t = makeTracker()..start();
    feed(t, db: 60, ms: 3000);
    t.tap(1);
    feed(t, db: 60, ms: 1000);
    t.stop();
    final total = t.shares.values.reduce((a, b) => a + b);
    expect(total, closeTo(1.0, 0.001));
    expect(t.shares['a']!, greaterThan(t.shares['b']!));
  });
}
