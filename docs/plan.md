# Plan de Implementación (SDD): Lotería Mexicana Android

## Enfoque de Desarrollo
Desarrollo guiado por especificaciones (Spec-Driven Development), avanzando de manera incremental desde el núcleo de datos y modelos autorizados, pasando por la lógica de barajeo y servicios de audio/STT, hasta la interfaz de usuario moderna con gestos, persistencia local y reportes PDF.

---

## Fases del Plan

### Fase 1: Arquitectura Base y Creación del Proyecto Flutter
- Inicializar la estructura limpia del proyecto Flutter configurado para Android (`minSdkVersion 21+`, permisos de micrófono para STT, almacenamiento/impresión para PDF).
- Configuración de dependencias en `pubspec.yaml`:
  - `sqflite` + `path`: Base de datos SQLite local.
  - `speech_to_text`: Reconocimiento continuo de voz para palabras clave.
  - `flutter_tts`: Síntesis de voz para el cantado de cartas y coplas.
  - `pdf` + `printing`: Generación y visor de reportes PDF oficiales.
  - `audioplayers` o sonido nativo: Timbre/campana de lotería para pausas.
  - `wakelock_plus`: Mantener la pantalla encendida durante el cantado.
  - `google_fonts`: Tipografía festiva y moderna (Montserrat / Poppins / Mexican folk stylings).
  - `flutter_animate`: Micro-animaciones fluidas para las cartas.

### Fase 2: Capa de Dominio y Modelos de Datos (Bajo Autorización)
- Implementar los modelos canónicos aprobados:
  - `JugadorModel`
  - `JornadaModel`
  - `PartidaModel`
  - `PremioGanadorModel`
  - `CartaLoteriaModel` (con el catálogo oficial de las 54 cartas tradicionales).
- Creación de base de datos SQLite con migraciones controladas, consultas analíticas y repositorios CRUD.

### Fase 3: Motor de Barajeo y Lógica de Juego
- Algoritmo de barajeo Fisher-Yates con generador criptográfico (`Random.secure()`).
- Mecánica de cantado con temporizador dinámico (slider milimétrico de velocidad).
- Sistema de repetición de las últimas *N* cartas cantadas (1, 2, 3, etc.).
- Historial auditado de cartas en orden de salida.

### Fase 4: Módulo de Escucha Activa (STT) y Control de Voz
- Servicio de reconocimiento continuo de audio para detección de palabras clave:
  - "Chorro", "Cuatro esquinas", "Centro/Centrito", "Lotería".
- Algoritmo de fuzzy-matching para tolerancia a ruido ambiental.
- Pausa automática instantánea al detectar palabra clave + sonido de aviso.
- Detección y manejo de múltiples ganadores concurrentes (empates de voces).
- Regla de cierre: "Lotería" como premio terminal de la partida previa validación de premios anteriores.

### Fase 5: Experiencia de Usuario (UI/UX) y Gestos
- Tema visual folclórico moderno de alta fidelidad (paleta mexicana vibrante, papel picado, cartas con sombras y relieve).
- Pantalla de Partida en Vivo:
  - Carta actual en tamaño protagónico con animación de salida.
  - Carrusel horizontal con cartas anteriores con soporte para arrastrar/deslizar.
  - Barra de velocidad en tiempo real y contador de cartas restantes (X / 54).
  - Botón de repetición rápida de cartas anteriores.
- Modal de Ganadores: Selección rápida, conteo de ganadores múltiples y registro de nuevos jugadores al instante.

### Fase 6: Gestión de Jornadas y Jugadores Dinámicos
- Panel de inicio y seguimiento de Jornada.
- Registro ágil de jugadores antes y durante el desarrollo de la jornada.
- Integración de gestos: reordenar o filtrar jugadores mediante Drag & Drop.

### Fase 7: Sistema de Consultas, Edición y Emisión de PDF
- Pantalla de historial de jornadas y partidas con navegación al Detalle completo.
- Pantalla de Detalle con capacidades de Edición de datos (nombres, montos, notas).
- Motor de generación de reportes en PDF:
  - Reporte de Partida individual.
  - Reporte consolidado de Jornada (Podio de ganadores, desglose por premio, cartas ganadoras, firmas).
  - Botón de previsualización e impresión directa en PDF.

### Fase 8: Pruebas, Ajustes de Rendimiento y Empaquetado Android
- Validación de permisos de Android (`RECORD_AUDIO`, `INTERNET` para TTS online si aplica, `BLUETOOTH` opcional).
- Pruebas de estabilidad de jornadas largas (horas continuas sin fugas de memoria).
- Verificación completa del flujo de trabajo y experiencia de usuario.
