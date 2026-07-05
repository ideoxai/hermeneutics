import 'session_stats.dart';

/// Where a mode's evidence comes from. Device modes ship in the free plan;
/// transcript modes need cloud ASR + LLM analysis (premium, phase 3).
enum AnalysisSource { device, transcript }

class ConversationMode {
  final String id;
  final String emoji;
  final String title;
  final String tagline;
  final AnalysisSource source;

  const ConversationMode({
    required this.id,
    required this.emoji,
    required this.title,
    required this.tagline,
    required this.source,
  });
}

/// The full catalog. Semantic modes are declared here so the UI can show
/// them as locked teasers in the free plan.
abstract final class ModeCatalog {
  static const cunao = ConversationMode(
    id: 'cunao',
    emoji: '🧔',
    title: 'Modo cuñao',
    tagline: 'Alguien acaparó la conversación con monólogos de experto en todo.',
    source: AnalysisSource.device,
  );
  static const respeto = ConversationMode(
    id: 'respeto',
    emoji: '🤝',
    title: 'Modo respeto',
    tagline: 'Reparto equilibrado y tono estable. Así da gusto.',
    source: AnalysisSource.device,
  );
  static const sermon = ConversationMode(
    id: 'sermon',
    emoji: '⛪',
    title: 'Modo sermón',
    tagline: 'Eso no era una conversación, era una homilía.',
    source: AnalysisSource.device,
  );
  static const bronca = ConversationMode(
    id: 'bronca',
    emoji: '🌋',
    title: 'Modo bronca',
    tagline: 'Subidas de tono repetidas. Aquí ha habido chispas.',
    source: AnalysisSource.device,
  );
  static const funcionario = ConversationMode(
    id: 'funcionario',
    emoji: '🗿',
    title: 'Modo funcionario',
    tagline: 'Un interlocutor despachó la charla con monosílabos.',
    source: AnalysisSource.device,
  );
  static const mitin = ConversationMode(
    id: 'mitin',
    emoji: '🎤',
    title: 'Modo mitin',
    tagline: 'Volumen alto sostenido y poco diálogo. Faltaban las banderas.',
    source: AnalysisSource.device,
  );
  static const tertulia = ConversationMode(
    id: 'tertulia',
    emoji: '☕',
    title: 'Modo tertulia',
    tagline: 'Una conversación normal: ni medalla ni multa.',
    source: AnalysisSource.device,
  );

  // Semantic modes — need the transcript (premium).
  static const psicopata = ConversationMode(
    id: 'psicopata',
    emoji: '🎭',
    title: 'Modo psicópata',
    tagline: 'Patrones de manipulación detectados (luz de gas, inversión de culpa).',
    source: AnalysisSource.transcript,
  );
  static const madreControladora = ConversationMode(
    id: 'madre_controladora',
    emoji: '👩‍👦',
    title: 'Modo madre controladora',
    tagline: 'Chantaje emocional: "con todo lo que yo he hecho por ti…".',
    source: AnalysisSource.transcript,
  );
  static const narciso = ConversationMode(
    id: 'narciso',
    emoji: '🪞',
    title: 'Modo narciso',
    tagline: 'Todos los caminos llevaban a hablar de uno mismo.',
    source: AnalysisSource.transcript,
  );
  static const abogado = ConversationMode(
    id: 'abogado',
    emoji: '⚖️',
    title: 'Modo abogado',
    tagline: 'Interrupciones constantes con puntualizaciones técnicas.',
    source: AnalysisSource.transcript,
  );
  static const vendehumos = ConversationMode(
    id: 'vendehumos',
    emoji: '🔮',
    title: 'Modo vendehúmos',
    tagline: 'Promesas grandilocuentes, concreción cero.',
    source: AnalysisSource.transcript,
  );

  static const deviceModes = [
    cunao, respeto, sermon, bronca, funcionario, mitin, tertulia,
  ];
  static const semanticModes = [
    psicopata, madreControladora, narciso, abogado, vendehumos,
  ];
}

/// Rule-based classifier over acoustic metrics. Thresholds are product
/// decisions (docs/01-producto.md §4) and will be tuned with real usage.
class ModeClassifier {
  final double cunaoShare;
  final Duration cunaoMonologue;
  final Duration sermonMonologue;
  final int broncaMinEvents;
  final double funcionarioShare;
  final Duration funcionarioMaxAvgTurn;
  final double mitinAvgDb;
  final double respetoMaxShareFactor;
  final Duration minSessionForVerdict;

  const ModeClassifier({
    this.cunaoShare = 0.65,
    this.cunaoMonologue = const Duration(seconds: 60),
    this.sermonMonologue = const Duration(minutes: 3),
    this.broncaMinEvents = 4,
    this.funcionarioShare = 0.15,
    this.funcionarioMaxAvgTurn = const Duration(seconds: 3),
    this.mitinAvgDb = 74,
    this.respetoMaxShareFactor = 1.2,
    this.minSessionForVerdict = const Duration(seconds: 30),
  });

  /// Returns matched device modes, most significant first. Never empty:
  /// falls back to [ModeCatalog.tertulia].
  List<ConversationMode> classify(SessionStats stats) {
    if (stats.sessionDuration < minSessionForVerdict ||
        stats.totalTalk == Duration.zero) {
      return const [ModeCatalog.tertulia];
    }

    final modes = <ConversationMode>[];
    final n = stats.speakerIds.length;
    final shares = stats.shares;

    var topSpeaker = stats.speakerIds.first;
    for (final id in stats.speakerIds) {
      if (shares[id]! > shares[topSpeaker]!) topSpeaker = id;
    }
    final maxShare = shares[topSpeaker]!;

    if (stats.longestMonologue.values.any((d) => d >= sermonMonologue)) {
      modes.add(ModeCatalog.sermon);
    }
    if (maxShare >= cunaoShare &&
        stats.longestMonologue[topSpeaker]! >= cunaoMonologue) {
      modes.add(ModeCatalog.cunao);
    }
    // Funcionario per spec (docs/01-producto.md §4): barely speaks AND in
    // short turns. Zero talk time is the most extreme case and qualifies;
    // a quiet person who gave one long answer does not.
    if (stats.sessionDuration >= const Duration(minutes: 2) &&
        stats.speakerIds.any((id) {
          if (shares[id]! > funcionarioShare) return false;
          final turns = stats.turnCount[id]!;
          final avgTurnMs =
              turns == 0 ? 0 : stats.talkTime[id]!.inMilliseconds / turns;
          return avgTurnMs <= funcionarioMaxAvgTurn.inMilliseconds;
        })) {
      modes.add(ModeCatalog.funcionario);
    }
    final speakersWithEvents =
        stats.toneEventCount.values.where((c) => c > 0).length;
    if (stats.totalToneEvents >= broncaMinEvents &&
        (speakersWithEvents >= 2 || stats.totalToneEvents >= broncaMinEvents * 2)) {
      modes.add(ModeCatalog.bronca);
    }
    if (stats.overallAvgDb >= mitinAvgDb && stats.turnsPerMinute < 2) {
      modes.add(ModeCatalog.mitin);
    }
    if (modes.isEmpty &&
        maxShare <= respetoMaxShareFactor / n &&
        stats.totalToneEvents <= 1) {
      modes.add(ModeCatalog.respeto);
    }
    if (modes.isEmpty) modes.add(ModeCatalog.tertulia);
    return modes;
  }
}
