# Tareas de Desarrollo (SDD): Lotería Mexicana Android

## Estado del Proyecto
- [x] Tarea 0.1: Definición de Especificación Técnica ([spec.md](file:///e:/Flutter/Proyectos/LoteriaMexicana/docs/spec.md)).
- [x] Tarea 0.2: Definición de Plan de Fases ([plan.md](file:///e:/Flutter/Proyectos/LoteriaMexicana/docs/plan.md)).
- [x] Tarea 0.3: Definición del Backlog de Tareas ([tasks.md](file:///e:/Flutter/Proyectos/LoteriaMexicana/docs/tasks.md)).
- [x] Tarea 0.4: Autorización del usuario sobre los Modelos de Datos (`JugadorModel`, `JornadaModel`, `PartidaModel`, `PremioGanadorModel`, `CartaLoteriaModel`).

---

## Tareas por Fase

### Fase 1: Entorno Flutter y Configuración Android
- [x] Tarea 1.1: Inicializar estructura limpia de Flutter (`android`, `lib`, `assets`, `pubspec.yaml`).
- [x] Tarea 1.2: Configurar dependencias esenciales (`sqflite`, `path`, `speech_to_text`, `flutter_tts`, `pdf`, `printing`, `wakelock_plus`, `google_fonts`, `flutter_animate`).
- [x] Tarea 1.3: Configurar [AndroidManifest.xml](file:///e:/Flutter/Proyectos/LoteriaMexicana/android/app/src/main/AndroidManifest.xml) con permisos de micrófono (`android.permission.RECORD_AUDIO`), wake lock y visibilidad de servicios TTS y STT en Android 11+.

### Fase 2: Modelos Canónicos y Persistencia SQLite
- [x] Tarea 2.1: Implementar [CartaLoteriaModel](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/models/carta_loteria_model.dart) y catálogo [CartasCatalogo](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/core/cartas_catalogo.dart) de las 54 cartas oficiales tradicionales de la lotería con versos/coplas.
- [x] Tarea 2.2: Implementar [JugadorModel](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/models/jugador_model.dart) con serialización SQLite.
- [x] Tarea 2.3: Implementar [JornadaModel](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/models/jornada_model.dart) para gestión de sesiones largas con soporte para intermedios/pausas de convivencia.
- [x] Tarea 2.4: Implementar [PartidaModel](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/models/partida_model.dart) con registro de secuencia de barajeo y cartas cantadas.
- [x] Tarea 2.5: Implementar [PremioGanadorModel](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/models/premio_ganador_model.dart) para asociación de jugadores y premios.
- [x] Tarea 2.6: Diseñar y construir el [DatabaseHelper](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/services/database_helper.dart) (SQLite) con tablas relacionales e índices para consultas rápidas.

### Fase 3: Motor de Juego y Barajador Criptográfico
- [x] Tarea 3.1: Desarrollar servicio de barajeo [BarajadorService](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/services/barajador_service.dart) con algoritmo Fisher-Yates y entropía criptográfica (`Random.secure()`).
- [x] Tarea 3.2: Desarrollar [PartidaController](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/controllers/partida_controller.dart) con temporizador dinámico, pausa, reanudación, avance de cartas y modo intermedio.
- [x] Tarea 3.3: Implementar lógica de repetición de las últimas *N* cartas cantadas (visual y por voz).
- [x] Tarea 3.4: Implementar arranque de partida obligatorio con el pregón *"¡Se va y se corre!"*.

### Fase 4: Servicios de Voz (TTS y Reconocimiento STT)
- [x] Tarea 4.1: Desarrollar [CantadorTtsService](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/services/cantador_tts_service.dart) con modulación de velocidad, entonación festiva y anuncio de número + nombre + copla.
- [x] Tarea 4.2: Desarrollar [EscuchaVozService](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/services/escucha_voz_service.dart) con `speech_to_text` en modo continuo.
- [x] Tarea 4.3: Implementar detector fonético para palabras clave ("Chorro", "Cuatro esquinas", "Centro/Centrito", "Lotería").
- [x] Tarea 4.4: Implementar comando por voz *"Finalizar Sesión"* con validación estricta de partida activa (no finaliza si hay partida en curso).
- [x] Tarea 4.5: Conectar detección de voz con pausa automática del juego y disparo del modal de ganadores.
- [x] Tarea 4.6: Validar la regla de cierre: "Lotería" solo se adjudica como premio final.
- [x] Tarea 4.7: Implementar descarte por botón y voz de *"Aún no hay ganador"* / falsa alarma para reanudar el juego sin registrar ganador.
- [x] Tarea 4.8: Implementar consulta por voz *"¿Qué queda?"* anunciando los premios pendientes de la partida.

### Fase 5: Experiencia de Usuario (UI/UX) y Gestos Táctiles
- [x] Tarea 5.1: Crear sistema de diseño temático [AppTheme](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/core/app_theme.dart) (Rosa Mexicano, Cempasúchil, Verde Bandera).
- [x] Tarea 5.2: Diseñar la carta de lotería con estética de grabado/tarjeta clásica en [CartaLoteriaWidget](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/views/widgets/carta_loteria_widget.dart).
- [x] Tarea 5.3: Construir la pantalla principal de juego [PartidaScreen](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/views/screens/partida_screen.dart) con:
  - Swipe horizontal: izquierda (siguiente carta) y derecha (repetir carta).
  - Tap: pausar / reanudar con feedback háptico.
  - Long Press: registrar ganador inmediato.
  - Swipe vertical: arriba (¿Qué queda?) y abajo (intermedio de convivencia).
  - Drag & Drop: arrastrar cartas del carrusel de historial al centro para inspeccionarlas o re-cantarlas.
- [x] Tarea 5.4: Construir el diálogo interactivo [RegistroGanadorDialog](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/views/dialogs/registro_ganador_dialog.dart) para múltiples ganadores simultáneos, alta rápida de jugadores y botón de *"Aún no hay ganador"*.

### Fase 6: Jornadas y Registro Continuo de Jugadores
- [x] Tarea 6.1: Diseñar pantalla de inicio de Jornada en [JornadaScreen](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/views/screens/jornada_screen.dart) con métricas en tiempo real.
- [x] Tarea 6.2: Implementar módulo de Jugadores con gestos táctiles (Drag & Drop en `ReorderableListView`, Dismissible para ver ficha y Pull-to-refresh).
- [x] Tarea 6.3: Permitir incorporación de jugadores en cualquier momento de la jornada sin alterar la integridad histórica.

### Fase 7: Consultas, Edición y Emisión de Reportes PDF
- [x] Tarea 7.1: Construir pantalla de Historial de Consultas en [HistorialConsultasScreen](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/views/screens/historial_consultas_screen.dart).
- [x] Tarea 7.2: Construir pantallas de Detalle con capacidad de Edición en [DetalleJornadaScreen](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/views/screens/detalle_jornada_screen.dart) y [DetallePartidaScreen](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/views/screens/detalle_partida_screen.dart).
- [x] Tarea 7.3: Desarrollar generador de PDF editorial mexicano oficial en [PdfReportService](file:///e:/Flutter/Proyectos/LoteriaMexicana/lib/services/pdf_report_service.dart) con acta de partida, ranking y firmas.
- [x] Tarea 7.4: Integrar botón directo de exportación, vista previa e impresión de PDF en todas las pantallas de consulta y detalle.

### Fase 8: Validación Final
- [x] Tarea 8.1: Verificación de compilación y análisis estático con `flutter analyze` (**0 issues encontrados**).
