# Registro de decisiones (la "entrevista de proyecto")

La sesión se ejecutó en modo autónomo, así que las preguntas de la entrevista
se resolvieron con la opción recomendada y quedan registradas aquí. Cualquiera
de ellas puede revertirse; cada entrada indica el coste de cambiarla.

## D1 — Tecnología: Flutter

**Decisión:** una sola base de código Dart/Flutter para iOS y Android.

**Por qué:** es la vía más rápida hacia un MVP con audio en tiempo real
(plugins maduros para micrófono y amplitud), UI fluida para el reloj de
ajedrez y un solo equipo de desarrollo.

**Alternativas:** React Native (más módulos nativos propios para audio),
Kotlin Multiplatform (dos UIs), nativo puro (duplica esfuerzo).

**Coste de cambio:** alto una vez avanzado el desarrollo; la lógica de
análisis (`app/lib/src/core/analysis`) es Dart puro sin dependencias de
Flutter y sería lo más portable.

## D2 — Alcance de la fase 0: specs + MVP funcional

**Decisión:** documentación de producto completa + app esqueleto ejecutable
(reloj conversacional, decibelios, detección de elevaciones de tono,
clasificador de modos acústicos, modo demo sin micrófono).

**Coste de cambio:** ninguno; es acumulativo.

## D3 — Procesamiento de audio: híbrido

**Decisión:**
- **Plan gratuito:** todo el análisis ocurre en el dispositivo. El audio
  nunca sale del teléfono (de hecho, en el MVP ni siquiera se guarda: solo
  se procesan métricas). Es el argumento de privacidad central del producto.
- **Plan premium:** funciones que requieren nube — transcripción,
  diarización avanzada (separación real de voces), análisis semántico
  (manipulación, chantaje emocional, narcisismo) con LLM.

**Alternativas:** todo-dispositivo (limita transcripción y análisis
semántico), todo-nube (coste por minuto, fricción legal, sin plan gratuito
sostenible).

**Coste de cambio:** medio; la interfaz `AnalysisSource` del código ya
separa qué métricas vienen del dispositivo y cuáles de la nube.

## D4 — Idioma: documentación y app en español, código en inglés

**Decisión:** mercado inicial hispanohablante (los modos "cuñao", "sermón",
etc. son culturalmente españoles). El código, identificadores y commits en
inglés por convención. La app queda preparada para i18n en fase posterior.

## D5 — Detección automática de turnos en el MVP: heurística de pausas

**Decisión:** en el MVP el cambio de turno automático usa detección de
actividad de voz (pausa sostenida ⇒ fin de turno; nueva voz ⇒ turno del
siguiente interlocutor en rotación), con toque manual como en un reloj de
ajedrez para corregir. La **diarización real** (saber *quién* habla por su
huella de voz) es fase 2 en dispositivo (embeddings tipo speaker-id) y
premium en nube.

**Por qué:** la diarización en tiempo real en dispositivo es el mayor riesgo
técnico del proyecto; el MVP valida el producto sin bloquearse en él.

## D6 — Nombre

"Hermeneutics" es el nombre del repositorio y se usa como nombre de trabajo.
Candidatos comerciales a decidir: **Turno**, **Palique**, **Ágora**,
**Réplica**, **ParlaClock**. Pendiente de decisión del propietario.

## D7 — Pasada de revisión y optimización (2026-07-05)

Revisión formal de 8 ángulos con verificación independiente: 15 hallazgos
confirmados y aplicados. Los cambios de comportamiento relevantes:

- **Ciclo de vida**: el reloj arranca solo cuando el audio fluye (el
  diálogo de permiso ya no cuenta como silencio); salir de la pantalla
  durante el arranque libera el micrófono; `finish()` es idempotente
  (doble toque en Terminar); las fuentes de micrófono tienen `dispose()`
  real (sin fugas de grabadoras nativas entre sesiones).
- **Métricas**: un grito continuo cuenta como **un** evento de tono (hay
  que bajar del umbral para rearmar); los candidatos de elevación caducan
  con la inactividad del hablante (500 ms sin frames); los toques sin voz
  ya no crean turnos fantasma de 0 ms.
- **Modos**: el "funcionario" exige además turnos cortos (≤ 3 s de media,
  según la especificación) y cubre el caso de participación cero.
- **Plan gratuito**: el límite de 30 min por sesión ahora se aplica de
  verdad (autocierre con resultados).
- **Audio**: el micrófono real re-ventana el PCM en tramas fijas de
  100 ms — misma cadencia y misma detección en cualquier dispositivo.
- **Limpieza**: umbral de voz único compartido (`kDefaultVoiceThresholdDb`),
  cálculo de porcentajes unificado (`sharesFromTalk`), pantalla de sesión
  generada para N interlocutores, y menos trabajo por rebuild en la UI.
