import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/analysis/mode_classifier.dart';
import '../../core/analysis/session_stats.dart';
import '../../core/models/models.dart';

/// Post-game report: the full accounting, the awarded mode(s), and the
/// premium semantic modes as a locked teaser.
class ResultsScreen extends StatelessWidget {
  final List<Speaker> speakers;
  final SessionStats stats;
  final List<ToneEvent> toneEvents;

  const ResultsScreen({
    super.key,
    required this.speakers,
    required this.stats,
    required this.toneEvents,
  });

  @override
  Widget build(BuildContext context) {
    final modes = const ModeClassifier().classify(stats);
    final shares = stats.shares;

    return Scaffold(
      appBar: AppBar(title: const Text('Resultados')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ModeCard(mode: modes.first, secondary: modes.skip(1).toList()),
          const SizedBox(height: 16),
          Text('La partida', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  _statRow('Duración', formatDuration(stats.sessionDuration)),
                  _statRow('Turnos de palabra', '${stats.totalTurns}'),
                  _statRow('Silencio total', formatDuration(stats.silenceTotal)),
                  _statRow('Elevaciones de tono', '${stats.totalToneEvents}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Por interlocutor',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final speaker in speakers)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.circle,
                            size: 14, color: Color(speaker.colorValue)),
                        const SizedBox(width: 8),
                        Text(speaker.name,
                            style: Theme.of(context).textTheme.titleSmall),
                        const Spacer(),
                        Text(
                          '${((shares[speaker.id] ?? 0) * 100).toStringAsFixed(0)} %',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: shares[speaker.id] ?? 0,
                      color: Color(speaker.colorValue),
                      minHeight: 6,
                    ),
                    const SizedBox(height: 8),
                    _statRow('Tiempo de palabra',
                        formatDuration(stats.talkTime[speaker.id]!)),
                    _statRow('Monólogo más largo',
                        formatDuration(stats.longestMonologue[speaker.id]!)),
                    _statRow('Volumen medio / pico',
                        '${stats.avgDb[speaker.id]!.toStringAsFixed(0)} / '
                        '${stats.peakDb[speaker.id]!.toStringAsFixed(0)} dB'),
                    _statRow('Elevaciones de tono',
                        '${stats.toneEventCount[speaker.id]}'),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          Text('Análisis avanzado',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final mode in ModeCatalog.semanticModes)
                  ListTile(
                    leading: Text(mode.emoji,
                        style: const TextStyle(fontSize: 22)),
                    title: Text(mode.title),
                    subtitle: Text(mode.tagline),
                    trailing: const Icon(Icons.lock_outline),
                    enabled: false,
                  ),
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Con premium: transcripción descriptiva de la '
                    'conversación y detección de estos patrones con IA. '
                    'Las etiquetas son humor, no diagnóstico.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            icon: const Icon(Icons.replay),
            label: const Text('Nueva sesión'),
          ),
        ],
      ),
    );
  }

  Widget _statRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label), Text(value)],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final ConversationMode mode;
  final List<ConversationMode> secondary;

  const _ModeCard({required this.mode, required this.secondary});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(mode.emoji, style: const TextStyle(fontSize: 48)),
            const SizedBox(height: 8),
            Text(mode.title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(mode.tagline, textAlign: TextAlign.center),
            if (secondary.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final m in secondary)
                    Chip(label: Text('${m.emoji} ${m.title}')),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
