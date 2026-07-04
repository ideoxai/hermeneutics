/// Core domain models. Pure Dart: no Flutter imports, so the analysis
/// pipeline can be tested and ported independently of the UI.
library;

/// One amplitude sample from the microphone (or a simulated source).
/// [dbfs] is decibels relative to full scale, in `[-160, 0]`.
class AmplitudeFrame {
  final DateTime at;
  final double dbfs;

  const AmplitudeFrame({required this.at, required this.dbfs});
}

class Speaker {
  final String id;
  final String name;

  /// ARGB color used by the UI panel (kept as int to stay Flutter-free).
  final int colorValue;

  const Speaker({required this.id, required this.name, required this.colorValue});
}

/// A closed talk turn attributed to one speaker.
class TurnSegment {
  final String speakerId;
  final DateTime start;
  final DateTime end;
  final double avgDb;
  final double peakDb;

  const TurnSegment({
    required this.speakerId,
    required this.start,
    required this.end,
    required this.avgDb,
    required this.peakDb,
  });

  Duration get duration => end.difference(start);
}

/// A sustained rise of one voice above its own baseline.
class ToneEvent {
  final DateTime at;
  final String speakerId;
  final double db;
  final double baselineDb;

  const ToneEvent({
    required this.at,
    required this.speakerId,
    required this.db,
    required this.baselineDb,
  });

  double get deltaDb => db - baselineDb;
}
