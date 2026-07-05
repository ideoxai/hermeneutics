/// Freemium plan gating. See docs/02-modelo-negocio.md.
enum Plan { free, premium }

class Entitlements {
  final Plan plan;

  const Entitlements(this.plan);

  static const free = Entitlements(Plan.free);
  static const premium = Entitlements(Plan.premium);

  int get maxSpeakers => plan == Plan.free ? 2 : 8;

  /// Cloud transcription with speaker labels and tone annotations.
  bool get transcription => plan == Plan.premium;

  /// Semantic modes (psicópata, madre controladora, narciso...) need the
  /// transcript, so they are cloud/premium only.
  bool get semanticModes => plan == Plan.premium;

  bool get export => plan == Plan.premium;

  /// Null means unlimited.
  Duration? get maxSessionDuration =>
      plan == Plan.free ? const Duration(minutes: 30) : null;

  /// Null means unlimited. Enforced when persistent session history
  /// arrives (phase 1); nothing stores sessions yet.
  int? get historyLimit => plan == Plan.free ? 5 : null;
}
