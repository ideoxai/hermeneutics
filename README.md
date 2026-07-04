# Hermeneutics — el reloj de ajedrez de las conversaciones

App para iOS y Android que analiza conversaciones y discusiones en tiempo real
como si fueran una partida de ajedrez: contabiliza automáticamente el tiempo
hablado de cada interlocutor, mide la intensidad (decibelios), detecta
elevaciones de tono y, al final, otorga a la conversación una categoría con
humor: **modo cuñao**, **modo respeto**, **modo sermón**, **modo psicópata**,
**modo madre controladora**, **modo narciso**…

> ⚖️ Las etiquetas son entretenimiento, no diagnóstico. Ver
> [docs/01-producto.md](docs/01-producto.md#9-privacidad-legalidad-y-ética).

## Estructura del repositorio

| Ruta | Contenido |
|---|---|
| `docs/01-producto.md` | Visión, funcionalidades, modos de humor, casos de uso, comunidad |
| `docs/02-modelo-negocio.md` | Plan gratuito vs. premium (freemium) |
| `docs/03-arquitectura.md` | Arquitectura técnica, pipeline de audio, modelo de datos |
| `docs/04-roadmap.md` | Fases de desarrollo |
| `docs/decisiones.md` | Decisiones tomadas y sus alternativas (registro de la "entrevista de proyecto") |
| `app/` | App Flutter (iOS + Android): MVP con reloj conversacional, decibelios y detección de tono |

## La app en 30 segundos

1. Añades los interlocutores (2 en el plan gratuito) y pulsas **Iniciar**.
2. La pantalla se divide como un reloj de ajedrez: cada panel muestra el
   tiempo acumulado y el % de palabra de su interlocutor. El turno cambia
   automáticamente al detectar pausas, o con un toque manual (como golpear
   el reloj).
3. Un medidor central muestra los decibelios en vivo y avisa cuando alguien
   eleva el tono por encima de su línea base.
4. Al terminar, la pantalla de resultados muestra la contabilidad completa
   y el **modo** que se ha ganado la conversación.

## Ejecutar la app (desarrollo)

El repositorio incluye `app/lib` (código Dart), `app/pubspec.yaml` y los
tests, pero no las carpetas de plataforma (`android/`, `ios/`), que se
generan con Flutter instalado:

```bash
cd app
flutter create . --platforms=android,ios --org com.ideoxai --project-name hermeneutics
flutter pub get
flutter test          # lógica de análisis (turnos, tono, clasificador de modos)
flutter run           # usa "Modo demo" en el simulador (micrófono simulado)
```

Permisos de micrófono que hay que declarar tras generar las plataformas:

- **Android** (`android/app/src/main/AndroidManifest.xml`):
  `<uses-permission android:name="android.permission.RECORD_AUDIO"/>`
- **iOS** (`ios/Runner/Info.plist`):
  `NSMicrophoneUsageDescription` = "Hermeneutics mide el volumen y los tiempos de palabra durante la sesión."

## Estado

Fase 0 completada: especificación de producto + MVP navegable con
micrófono real o simulado. Ver [docs/04-roadmap.md](docs/04-roadmap.md).
