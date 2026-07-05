# Especificación de producto

## 1. Visión

**Hermeneutics** convierte cualquier conversación, discusión o reunión en una
partida medible: un reloj de ajedrez conversacional que contabiliza de forma
automática cuánto habla cada persona, con qué intensidad, y cómo evoluciona el
tono. Al final, entrega una radiografía objetiva de la conversación… y una
etiqueta con humor que la resume.

La tesis de producto: **la gente no sabe cuánto habla ni cómo suena**. Dar ese
espejo — con datos primero y con humor después — es útil (reuniones, parejas,
familias, docencia) y compartible (comunidad, rankings, memes).

## 2. Concepto central: el reloj de ajedrez

- La pantalla de sesión se divide en paneles, uno por interlocutor (2 en el
  plan gratuito, hasta 8 en premium).
- Cada panel muestra: nombre, **tiempo acumulado de palabra**, % del total,
  y el medidor de decibelios cuando ese interlocutor tiene el turno.
- El turno cambia:
  - **Automáticamente**: una pausa sostenida cierra el turno; cuando vuelve
    la voz, el turno pasa al siguiente interlocutor (heurística del MVP).
    Con diarización (fase 2) el cambio será por reconocimiento de voz real.
  - **Manualmente**: tocando el panel, como quien golpea el reloj de ajedrez.
- Un indicador central muestra el nivel en dB en vivo y parpadea cuando se
  detecta una **elevación de tono** (subida sostenida sobre la línea base de
  esa voz).

## 3. Métricas medidas

### En el dispositivo (plan gratuito)

| Métrica | Descripción |
|---|---|
| Tiempo de palabra | Acumulado y % por interlocutor, cronología de turnos |
| Nº de turnos | Y ritmo de intercambio (turnos/minuto) |
| Monólogo más largo | Duración del turno más largo de cada interlocutor |
| Decibelios | Nivel medio y pico por interlocutor y por turno |
| Elevaciones de tono | Eventos en los que una voz supera su línea base en +N dB de forma sostenida, con marca temporal |
| Silencios | Tiempo total sin voz, silencio más largo (los silencios incómodos también cuentan una historia) |

### Con nube (premium)

| Métrica | Descripción |
|---|---|
| Transcripción descriptiva | Texto completo con hablantes etiquetados y anotaciones de tono ("[elevando la voz]", "[interrumpe]"), al estilo de las grabadoras con IA (Plaud Note Pro) |
| Diarización real | Separación de voces por huella vocal, detección de solapamientos e **interrupciones** |
| Perfil de voz | Cada usuario puede registrar su huella vocal para ser identificado automáticamente en cualquier sesión |
| Análisis semántico | Detección de patrones de manipulación (luz de gas), chantaje emocional, autorreferencias, condescendencia — la base de los modos avanzados |
| Resumen y acuerdos | Resumen de la discusión, puntos de acuerdo/desacuerdo, tareas mencionadas |

## 4. Los modos (categorías con humor)

Al terminar la sesión, el clasificador otorga uno o varios modos. Son la capa
viral del producto: insignias compartibles, con copy autoirónico.

### Modos acústicos (se calculan en el dispositivo, plan gratuito)

| Modo | Se otorga cuando… |
|---|---|
| 🧔 **Modo cuñao** | Un interlocutor acapara ≥ 65 % del tiempo con monólogos largos. El sabelotodo de la mesa. |
| 🤝 **Modo respeto** | Reparto equilibrado, tono estable, turnos fluidos. La conversación que todos querríamos tener. |
| ⛪ **Modo sermón** | Un solo monólogo domina la sesión (≥ 3 min seguidos). No era una conversación, era una homilía. |
| 🌋 **Modo bronca** | Elevaciones de tono repetidas en ambas direcciones (o muchas de una sola voz muy desatada). Aquí ha habido chispas. |
| 🗿 **Modo funcionario** | Un interlocutor responde con monosílabos (< 15 % del tiempo, turnos < 3 s). Ventanilla única. |
| 🎤 **Modo mitin** | Volumen alto sostenido sin diálogo real. Faltaban las banderas. |

### Modos semánticos (requieren transcripción — premium)

| Modo | Se otorga cuando… |
|---|---|
| 🎭 **Modo psicópata** | Se detectan patrones de manipulación: luz de gas ("eso no pasó", "estás loca"), inversión de culpa, negación de hechos recién dichos. |
| 👩‍👦 **Modo madre controladora** | Chantaje emocional: culpabilización afectiva, condicionales de cariño ("con todo lo que yo he hecho por ti…"). |
| 🪞 **Modo narciso** | Densidad anómala de autorreferencias, autoelogios y redirección de cualquier tema hacia uno mismo. |
| ⚖️ **Modo abogado** | Interrupciones constantes con puntualizaciones ("matiz", "es que técnicamente…"). |
| 🔮 **Modo vendehúmos** | Promesas grandilocuentes sin concreción, jerga motivacional en bucle. |

> **Nota ética obligatoria en la app:** los modos son humor, no diagnóstico
> psicológico ni prueba de nada. En los modos sensibles (psicópata, madre
> controladora) la app muestra además recursos serios: si el usuario detecta
> patrones de abuso reales, se le enlaza información de ayuda. Ver §9.

## 5. Otras posibilidades de uso (desarrolladas)

1. **Reuniones de trabajo** — equidad de participación: quién monopoliza,
   quién no habla nunca; informe automático para el facilitador. Métrica
   "coste de la reunión" (tiempo × asistentes).
2. **Terapia de pareja y mediación** — datos objetivos para el terapeuta o
   mediador: reparto de palabra, escaladas de tono, quién interrumpe a quién.
   Modo "sesión profesional" sin etiquetas de humor.
3. **Educación y debate** — torneos de debate escolar con tiempos
   reglamentarios automáticos; entrenamiento de oratoria (control de volumen,
   ritmo, silencios).
4. **Podcasts y entrevistas** — balance de tiempos presentador/invitado en
   vivo; el "reloj" como widget de producción.
5. **Coaching de comunicación y ventas** — ratio hablar/escuchar del
   comercial (la regla 40/60), análisis de llamadas de venta.
6. **Familias** — "modo cena familiar": ¿los adultos dejan hablar a los
   niños? Retos semanales de escucha.
7. **Juegos y fiestas** — modo party: apuestas sobre quién aguanta más sin
   interrumpir, ruleta de turnos, penalizaciones sonoras al que se pase de
   tiempo.
8. **Accesibilidad e inclusión** — alertas discretas al moderador cuando
   alguien lleva demasiado sin participar.
9. **Negociación** — quién cede el turno, quién sube el tono primero,
   correlación entre volumen y concesiones.
10. **Salud vocal y bienestar** — docentes y teleoperadores: exposición
    diaria a volumen alto propio, avisos de fatiga vocal.
11. **Autoconocimiento** — "informe mensual de conversación": tu media de
    escucha, tu tendencia a interrumpir, tu evolución.

## 6. Comunidad (gratuito)

- **Compartir resultados**: tarjeta-resumen anonimizable (tiempos, gráfico,
  modo obtenido) exportable a redes. Nunca se comparte audio.
- **Valoraciones**: la comunidad vota discusiones publicadas (solo métricas +
  transcripción si el dueño es premium y todos los interlocutores consienten).
- **Rankings y retos**: "la semana más respetuosa", "el cuñao del mes"
  (autoproclamado, opt-in), retos de escucha activa.
- **Moderación**: publicar requiere consentimiento explícito de todos los
  interlocutores registrado en la app; contenido reportable; los modos
  sensibles no aparecen en rankings públicos.

## 7. Perfiles de voz

- Cada usuario puede **registrar su huella vocal** (30 s de lectura guiada).
- En sesión, la app asigna turnos automáticamente a voces conocidas
  (fase 2 en dispositivo; premium para sesiones multitudinarias).
- El perfil acumula historial personal: tu línea base de volumen, tu ratio
  de escucha, tus modos más frecuentes.

## 8. Flujo de pantallas (MVP)

1. **Inicio** — nombres de los interlocutores, selector de plan visible,
   modo demo (micrófono simulado), botón iniciar.
2. **Sesión** — reloj de ajedrez + medidor dB + alertas de tono + pausa/fin.
3. **Resultados** — contabilidad completa, cronología, modo otorgado,
   sección premium bloqueada como teaser (transcripción, modos semánticos).

## 9. Privacidad, legalidad y ética

- **Consentimiento**: grabar conversaciones sin consentimiento es ilegal en
  muchas jurisdicciones. La app exige confirmar que todos los presentes
  saben que la sesión está siendo analizada, y ofrece un "aviso sonoro de
  inicio" opcional. En el plan gratuito **no se almacena audio**: solo
  métricas.
- **Datos**: métricas en el dispositivo por defecto; subida a nube solo
  premium y solo con acción explícita. Borrado total con un toque.
- **No-diagnóstico**: descargo visible en todos los modos semánticos. Los
  términos tipo "psicópata" se presentan siempre en registro humorístico y
  con enlace a recursos serios sobre abuso psicológico.
- **Menores**: los modos de humor se desactivan en el modo educativo.
