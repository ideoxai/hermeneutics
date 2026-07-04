import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app.dart';
import '../../core/audio/mic_source.dart';
import '../../core/models/models.dart';
import '../results/results_screen.dart';
import 'session_controller.dart';

/// The chess clock: one tappable panel per speaker, a live dB meter and a
/// tone alert in the middle.
class SessionScreen extends StatelessWidget {
  final List<Speaker> speakers;
  final MicSource mic;

  const SessionScreen({super.key, required this.speakers, required this.mic});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) =>
          SessionController(speakers: speakers, mic: mic)..start(),
      child: const _SessionView(),
    );
  }
}

class _SessionView extends StatelessWidget {
  const _SessionView();

  Future<void> _finish(BuildContext context) async {
    final controller = context.read<SessionController>();
    final navigator = Navigator.of(context);
    final stats = await controller.finish();
    navigator.pushReplacement(MaterialPageRoute(
      builder: (_) => ResultsScreen(
        speakers: controller.speakers,
        stats: stats,
        toneEvents: controller.toneAnalyzer.events,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SessionController>();

    if (controller.micDenied) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sesión')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Sin permiso de micrófono no hay partida.\n'
              'Concede el permiso o usa el modo demo.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final speakers = controller.speakers;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _SpeakerPanel(index: 0, speaker: speakers[0])),
            _CenterBar(onFinish: () => _finish(context)),
            Expanded(child: _SpeakerPanel(index: 1, speaker: speakers[1])),
          ],
        ),
      ),
    );
  }
}

class _SpeakerPanel extends StatelessWidget {
  final int index;
  final Speaker speaker;

  const _SpeakerPanel({required this.index, required this.speaker});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SessionController>();
    final active = controller.tracker.activeSpeakerId == speaker.id;
    final elapsed = controller.tracker.elapsed(speaker.id);
    final share = controller.tracker.shares[speaker.id] ?? 0;
    final color = Color(speaker.colorValue);

    return GestureDetector(
      onTap: () => controller.tap(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: active ? color.withOpacity(0.25) : Colors.transparent,
          border: Border.all(color: color, width: active ? 3 : 1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(speaker.name,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                formatDuration(elapsed),
                style: Theme.of(context)
                    .textTheme
                    .displayMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text('${(share * 100).toStringAsFixed(0)} % de la palabra'),
              if (active) ...[
                const SizedBox(height: 8),
                Icon(Icons.graphic_eq, color: color),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterBar extends StatelessWidget {
  final VoidCallback onFinish;

  const _CenterBar({required this.onFinish});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SessionController>();
    final db = controller.currentDb;
    final alert = controller.toneAlertActive;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('${db.toStringAsFixed(0)} dB (aprox.)'),
                    const SizedBox(width: 8),
                    if (alert)
                      const Text('⚠️ Elevación de tono',
                          style: TextStyle(color: Colors.orangeAccent)),
                  ],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: (db / 100).clamp(0.0, 1.0),
                  color: alert ? Colors.orangeAccent : null,
                  minHeight: 8,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          FilledButton.tonalIcon(
            onPressed: onFinish,
            icon: const Icon(Icons.stop),
            label: const Text('Terminar'),
          ),
        ],
      ),
    );
  }
}
