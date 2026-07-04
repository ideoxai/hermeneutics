# Arquitectura técnica

## Visión general

```mermaid
flowchart LR
  subgraph Dispositivo [App Flutter - iOS y Android]
    MIC[Micrófono] --> VAD[Detección de voz + amplitud dBFS]
    VAD --> TT[TurnTracker\nreloj de ajedrez]
    VAD --> TA[ToneAnalyzer\nlínea base + elevaciones]
    TT --> MC[ModeClassifier\nmodos acústicos]
    TA --> MC
    TT --> UI[UI sesión/resultados]
    TA --> UI
    MC --> UI
    UI --> DB[(Almacén local\nsolo métricas)]
  end
  subgraph Nube [Backend - solo premium]
    API[API] --> ASR[ASR + diarización]
    ASR --> LLM[Análisis semántico LLM\nmodos avanzados, resumen]
    API --> STORE[(Sesiones premium\ncifradas)]
  end
  UI -. "audio solo si el usuario\nes premium y lo pide" .-> API
```

Regla de oro: **en el plan gratuito el audio nunca abandona el dispositivo**
y en el MVP ni siquiera se persiste — solo el flujo de amplitud se procesa
en memoria.

## Pipeline en dispositivo (implementado en `app/lib/src/core`)

1. **`MicSource`** (`audio/mic_source.dart`) — abstracción del micrófono.
   Emite `AmplitudeFrame {timestamp, dbfs}` a ~10 Hz.
   - `RecordMicSource`: micrófono real vía plugin `record`.
   - `FakeMicSource`: simulador para demo/tests/emulador.
2. **Conversión dBFS → dB aprox.** (`analysis/decibel_stats.dart`) — offset
   de calibración configurable (los móviles no son sonómetros certificados;
   se documenta como estimación).
3. **`TurnTracker`** (`analysis/turn_tracker.dart`) — la lógica del reloj:
   - Estado: interlocutor activo, tiempos acumulados, segmentos.
   - Cambio manual (`tap`) y automático: silencio sostenido cierra turno;
     voz nueva ⇒ siguiente interlocutor en rotación (heurística MVP; ver
     `docs/decisiones.md` D5).
4. **`ToneAnalyzer`** (`analysis/tone_analyzer.dart`) — mantiene una línea
   base por interlocutor (media móvil exponencial de frames con voz) y emite
   `ToneEvent` cuando el nivel supera la base en +N dB de forma sostenida,
   con periodo refractario para no duplicar eventos.
5. **`ModeClassifier`** (`analysis/mode_classifier.dart`) — reglas sobre las
   métricas agregadas ⇒ modos acústicos. Los modos semánticos están
   declarados con `AnalysisSource.transcript` y se resuelven solo en nube.

## Fase 2 en dispositivo: diarización ligera

- Embeddings de voz (modelos tipo speaker-verification cuantizados,
  ~5–10 MB) vía `tflite`/CoreML para asignar turnos a voces registradas.
- Mantener la heurística de pausas como respaldo cuando no hay perfiles.

## Backend premium (fase 3, no incluido aún)

- **API**: FastAPI o Node; subida de audio cifrado por sesión; colas de
  trabajo para procesado asíncrono.
- **ASR + diarización**: Whisper-large-v3 (o servicio gestionado) +
  pyannote; salida con hablantes alineados a los turnos medidos en local
  (el dispositivo sube también su cronología de turnos, lo que simplifica
  y abarata la diarización).
- **Análisis semántico**: LLM (Claude) con prompts por modo — detección de
  luz de gas, chantaje emocional, autorreferencias — devolviendo evidencias
  citadas (fragmentos) y nivel de confianza; nunca una "puntuación clínica".
- **Almacenamiento**: audio borrado tras procesar por defecto; retención
  solo si el usuario la activa.

## Modelo de datos (local)

```
Speaker        {id, name, color, voiceProfileId?}
Session        {id, startedAt, endedAt, speakers[], segments[], toneEvents[], analysis}
TurnSegment    {speakerId, start, end, avgDb, peakDb}
ToneEvent      {at, speakerId, db, baselineDb}
SessionAnalysis{talkTime{}, shares{}, longestMonologue{}, turnCount, avgDb{}, peakDb{}, silenceTotal, modes[]}
Entitlements   {plan, maxSpeakers, transcription, semanticModes, export, ...}
```

## Decisiones de dependencia (MVP)

| Paquete | Uso |
|---|---|
| `record` | Captura de micrófono + stream de amplitud dBFS y gestión del permiso |
| `provider` | Estado (suficiente para el MVP; migrable a Riverpod si crece) |

Sin backend, sin base de datos remota, sin cuentas de usuario en fase 0.

## Riesgos técnicos principales

1. **Diarización en tiempo real** — mitigado: heurística de pausas + toque
   manual en MVP; embeddings en fase 2; nube en premium.
2. **Fiabilidad del dB entre dispositivos** — mitigado: calibración por
   offset, comunicar siempre "estimación", y las elevaciones de tono son
   *relativas* a la línea base de cada voz (robusto aunque el absoluto varíe).
3. **iOS en segundo plano** — grabar con pantalla apagada exige modo audio
   en background; planificado en fase 1.
4. **Legal** — consentimiento previo a cada sesión, sin audio persistido en
   gratuito (ver `01-producto.md` §9).
