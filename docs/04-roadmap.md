# Roadmap

## Fase 0 — Base (este repositorio) ✅

- Especificación de producto, modelo de negocio y arquitectura.
- App Flutter esqueleto:
  - Reloj de ajedrez conversacional para 2 interlocutores (manual + auto).
  - Medidor de decibelios en vivo y estadísticas por interlocutor.
  - Detección de elevaciones de tono sobre línea base.
  - Clasificador de modos acústicos (cuñao, respeto, sermón, bronca…).
  - Modo demo con micrófono simulado.
  - Tests de la lógica de análisis.

## Fase 1 — MVP publicable (4–6 semanas)

- Generar plataformas (`flutter create .`), permisos, iconos, splash.
- Pantalla de consentimiento previa a cada sesión.
- Persistencia local de sesiones (historial de 5 en gratuito).
- Grabación en segundo plano (iOS background audio / Android foreground service).
- Ajustes: calibración dB, umbral de tono, sensibilidad de pausa.
- Tarjeta-resumen compartible (imagen) con el modo obtenido.
- i18n (es/en) y accesibilidad básica.
- TestFlight / Play Internal Testing.

## Fase 2 — Diferenciación (6–10 semanas)

- Perfiles de voz en dispositivo (embeddings ligeros) ⇒ turnos automáticos
  reales y detección de interrupciones aproximada.
- Más de 2 interlocutores (con paywall).
- Informe personal ("tu mes en conversaciones").
- Comunidad v1: publicar tarjetas, votos, retos semanales (backend mínimo
  o Firebase).

## Fase 3 — Premium en nube

- Cuentas + suscripción (RevenueCat o StoreKit2/Play Billing).
- Backend de transcripción descriptiva + diarización.
- Modos semánticos con LLM (psicópata, madre controladora, narciso,
  abogado, vendehúmos) con evidencias citadas y descargos.
- Resumen, acuerdos y exportes (PDF/CSV/SRT).
- Modo profesional (mediación/reuniones) sin capa de humor.

## Fase 4 — Expansión

- Torneos de debate y modo educativo.
- Integraciones de reuniones (calendario, actas automáticas).
- Wearables/widget en vivo, apps de escritorio para podcasters.
- Mercados internacionales: adaptar los modos culturalmente
  ("cuñao" ⇒ "that guy at Thanksgiving").
