import '../models/models.dart';

/// Aggregated metrics of a finished session — the input of the mode
/// classifier and the results screen.
class SessionStats {
  final List<String> speakerIds;
  final Duration sessionDuration;
  final Map<String, Duration> talkTime;
  final Map<String, Duration> longestMonologue;
  final Map<String, int> turnCount;
  final Map<String, int> toneEventCount;
  final Map<String, double> avgDb;
  final Map<String, double> peakDb;

  const SessionStats({
    required this.speakerIds,
    required this.sessionDuration,
    required this.talkTime,
    required this.longestMonologue,
    required this.turnCount,
    required this.toneEventCount,
    required this.avgDb,
    required this.peakDb,
  });

  factory SessionStats.fromSession({
    required List<String> speakerIds,
    required Duration sessionDuration,
    required List<TurnSegment> segments,
    required List<ToneEvent> toneEvents,
  }) {
    final talkTime = <String, Duration>{};
    final longest = <String, Duration>{};
    final turns = <String, int>{};
    final toneCount = <String, int>{};
    final dbWeightedSum = <String, double>{};
    final dbWeight = <String, double>{};
    final peak = <String, double>{};

    for (final id in speakerIds) {
      talkTime[id] = Duration.zero;
      longest[id] = Duration.zero;
      turns[id] = 0;
      toneCount[id] = 0;
      dbWeightedSum[id] = 0;
      dbWeight[id] = 0;
      peak[id] = 0;
    }

    for (final s in segments) {
      if (!talkTime.containsKey(s.speakerId)) continue;
      talkTime[s.speakerId] = talkTime[s.speakerId]! + s.duration;
      if (s.duration > longest[s.speakerId]!) longest[s.speakerId] = s.duration;
      turns[s.speakerId] = turns[s.speakerId]! + 1;
      final w = s.duration.inMilliseconds.toDouble();
      dbWeightedSum[s.speakerId] = dbWeightedSum[s.speakerId]! + s.avgDb * w;
      dbWeight[s.speakerId] = dbWeight[s.speakerId]! + w;
      if (s.peakDb > peak[s.speakerId]!) peak[s.speakerId] = s.peakDb;
    }
    for (final e in toneEvents) {
      if (toneCount.containsKey(e.speakerId)) {
        toneCount[e.speakerId] = toneCount[e.speakerId]! + 1;
      }
    }

    return SessionStats(
      speakerIds: speakerIds,
      sessionDuration: sessionDuration,
      talkTime: talkTime,
      longestMonologue: longest,
      turnCount: turns,
      toneEventCount: toneCount,
      avgDb: {
        for (final id in speakerIds)
          id: dbWeight[id]! == 0 ? 0 : dbWeightedSum[id]! / dbWeight[id]!,
      },
      peakDb: peak,
    );
  }

  Duration get totalTalk =>
      talkTime.values.fold(Duration.zero, (a, b) => a + b);

  Duration get silenceTotal {
    final silence = sessionDuration - totalTalk;
    return silence.isNegative ? Duration.zero : silence;
  }

  int get totalTurns => turnCount.values.fold(0, (a, b) => a + b);

  int get totalToneEvents => toneEventCount.values.fold(0, (a, b) => a + b);

  Map<String, double> get shares {
    final total = totalTalk.inMilliseconds;
    return {
      for (final id in speakerIds)
        id: total == 0 ? 0 : talkTime[id]!.inMilliseconds / total,
    };
  }

  /// Session-wide average dB weighted by talk time.
  double get overallAvgDb {
    var sum = 0.0;
    var weight = 0.0;
    for (final id in speakerIds) {
      final w = talkTime[id]!.inMilliseconds.toDouble();
      sum += avgDb[id]! * w;
      weight += w;
    }
    return weight == 0 ? 0 : sum / weight;
  }

  /// Turn exchanges per minute — how fluid the dialogue was.
  double get turnsPerMinute {
    final minutes = sessionDuration.inMilliseconds / 60000.0;
    return minutes == 0 ? 0 : totalTurns / minutes;
  }
}
