import 'package:flutter/material.dart';

import '../../core/audio/mic_source.dart';
import '../../core/audio/record_mic_source.dart';
import '../../core/entitlements.dart';
import '../../core/models/models.dart';
import '../session/session_screen.dart';

const speakerPalette = [0xFF7C4DFF, 0xFF00BFA5, 0xFFFF7043, 0xFF29B6F6];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _nameControllers = [
    TextEditingController(text: 'Voz 1'),
    TextEditingController(text: 'Voz 2'),
  ];
  bool _demoMode = false;
  bool _consent = false;
  final _entitlements = Entitlements.free;

  @override
  void dispose() {
    for (final c in _nameControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _start() {
    final speakers = [
      for (var i = 0; i < _nameControllers.length; i++)
        Speaker(
          id: 'speaker_$i',
          name: _nameControllers[i].text.trim().isEmpty
              ? 'Voz ${i + 1}'
              : _nameControllers[i].text.trim(),
          colorValue: speakerPalette[i % speakerPalette.length],
        ),
    ];
    final MicSource mic = _demoMode ? FakeMicSource() : RecordMicSource();
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SessionScreen(
        speakers: speakers,
        mic: mic,
        entitlements: _entitlements,
      ),
    ));
  }

  void _showPremiumTeaser() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Función premium'),
        content: Text(
          'El plan gratuito analiza conversaciones de 2 interlocutores. '
          'Con premium: hasta ${Entitlements.premium.maxSpeakers} voces, '
          'transcripción descriptiva, perfiles de voz y modos avanzados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hermeneutics'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              label: Text(
                  _entitlements.plan == Plan.free ? 'Gratis' : 'Premium'),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'El reloj de ajedrez de las conversaciones',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < _nameControllers.length; i++) ...[
            TextField(
              controller: _nameControllers[i],
              decoration: InputDecoration(
                labelText: 'Interlocutor ${i + 1}',
                border: const OutlineInputBorder(),
                prefixIcon: Icon(Icons.circle,
                    color: Color(speakerPalette[i % speakerPalette.length])),
              ),
            ),
            const SizedBox(height: 12),
          ],
          OutlinedButton.icon(
            onPressed: _showPremiumTeaser,
            icon: const Icon(Icons.lock_outline),
            label: const Text('Añadir interlocutor (premium)'),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text('Modo demo'),
            subtitle: const Text('Micrófono simulado (emulador o prueba)'),
            value: _demoMode,
            onChanged: (v) => setState(() => _demoMode = v),
          ),
          CheckboxListTile(
            title: const Text('Todos los presentes saben que la sesión '
                'será analizada'),
            subtitle: const Text('No se guarda ni se sube audio: solo '
                'tiempos y niveles.'),
            value: _consent,
            onChanged: (v) => setState(() => _consent = v ?? false),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _consent ? _start : null,
            icon: const Icon(Icons.play_arrow),
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16)),
            label: const Text('Iniciar sesión de análisis'),
          ),
        ],
      ),
    );
  }
}
