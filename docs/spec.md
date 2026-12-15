# Especificación Técnica (SDD): Sistema de Lotería Mexicana para Android

## 1. Visión General del Producto
Aplicación móvil en **Flutter** para **Android** diseñada para gestionar jornadas tradicionales de Lotería Mexicana con asistencia por voz en tiempo real, barajador inteligente con equidad probabilística, registro dinámico de jugadores, detección de palabras clave mediante reconocimiento de voz continuo (STT), validación de premios y emisión de reportes estadísticos en PDF.

---

## 2. Reglas del Dominio y Mecánicas de Juego

### 2.1 Jerarquía y Categorías de Premios por Partida
En cada partida tradicional se juegan diferentes modalidades de premios antes del premio mayor. El flujo de validación sigue un orden canónico:
1. **Centro / Centrito**: Las 4 casillas centrales de la tabla (en tablas de 4x4, posiciones: fila 2-3, col 2-3).
2. **Cuatro Esquinas**: Las 4 casillas de los extremos de la tabla (superior izquierda, superior derecha, inferior izquierda, inferior derecha).
3. **Siete**: Llenado completo de la Fila 1 (horizontal superior) junto con la Columna 4 (vertical derecha).
4. **Lotería (Premio Mayor)**: Llenado total de la tabla (las 16 cartas). **Regla inviolable**: "Lotería" da por terminada la partida y debe ser la última categoría premiada. Si quedan categorías previas pendientes o desiertas, se solicita confirmación al administrador de la partida.

### 2.2 Barajeo Criptográfico y Equidad
- Baraja oficial de **54 cartas tradicionales** mexicanas.
- Barajeo mediante **Fisher-Yates** alimentado por `Random.secure()` para garantizar entropía estocástica real.
- Historial de semillas para auditoría de partidas y prevención de patrones cíclicos.
- Se mantiene el registro ordenado exacto de las cartas cantadas durante la partida.

### 2.3 Sistema de Jornada y Partidas
- **Jornada (Session)**: Contenedor global de una sesión de juego (puede durar horas o días). Contiene múltiples partidas sucesivas y el acumulado de puntos/premios.
- **Partida (Game Match)**: Instancia única de 54 cartas barajadas, con su propio tiempo, velocidad, cartas cantadas y ganadores asignados.
- **Gestión Dinámica de Jugadores**: Los participantes pueden registrarse al inicio de la jornada o incorporarse/retirarse en cualquier momento entre partidas o durante una partida en pausa.

### 2.4 Control de Cantado, Inicio y Repetición
- **Inicio Tradicional de Partida**: Cada partida arranca invariablemente con el grito de salida clásico mexicano por TTS: *"¡Se va y se corre!"* antes de entonar la primera carta.
- **Configurador de Velocidad**: Deslizador milimétrico (de 1.5 a 10.0 segundos por carta) con presets (Principiante: 5s, Normal: 3.5s, Rápido: 2s) configurable en caliente sin reiniciar la partida.
- **Intermedios de Convivencia**: Soporte para pausas prolongadas entre partidas o a mitad de una sesión (para comer, botanear o convivir) sin perder el estado acumulado ni apagar la pantalla.
- **Pausa Automática y Manual**: Pausa inmediata ante detección de palabras clave o toque en pantalla.
- **Modo Repetición Inteligente**: Permite volver a cantar o visualizar las últimas *N* cartas (1, 2, 3, 5 cartas solicitadas por los jugadores en la mesa).
- **TTS (Text-to-Speech)**: Síntesis de voz en español neutro/mexicano con opción de pronunciar el número, nombre ("¡El Gallo!", "¡El Catrín!") y opcionalmente la copla o verso popular mexicano.

### 2.5 Escucha Activa y Detección de Palabras Clave (STT)
- Escucha continua en tiempo real en segundo plano.
- **Interacción Total por Voz (Manos Libres / Bidireccional)**:
  - Todo se puede operar mediante comandos de voz y el sistema responde vocalmente (TTS) a cada acción.
  - **Alta de Jugadores por Voz**: Al decir *"Agregar jugador"* o *"Registrar jugador"*, la app pregunta por voz: *"¿Cuál es el nombre del nuevo participante?"*, escucha la respuesta y lo agrega confirmando vocalmente.
  - **Identificación Contextual y Propuesta Inteligente de Ganadores**:
    - Conforme transcurre la sesión, el motor fonético analiza la frase del grito (por ejemplo: *"¡Siete Don Pepe!"* o *"¡Lotería Lupita!"*) y las asociaciones frecuentes de la partida.
    - Si detecta o intuye el nombre de un participante registrado, **propone el nombre por voz y en pantalla** (*"¿Ganó Don Pepe?"*), pre-seleccionándolo con la etiqueta `Sugerido ⭐`.
    - **Regla Inviolable**: Nunca se da por hecho automáticamente; siempre queda como propuesta abierta para que el usuario o mesa confirme con un toque o por voz, o elija a otro jugador si fue alguien más.
  - **Simplificación de Dinámica**: No se gestionan importes de dinero, montos ganados, apuestas ni posiciones en mesa. Los jugadores gestionan sus tablas y dinero de forma física independiente.
  - **Objetivo Central**: Registrar con precisión quién ganó qué categoría (Lotería, Siete, 4 Esquinas, Centro) y generar el reporte/PDF consolidado.
- **Suite Integral de Gestos Táctiles y Hápticos**:
  - **Swipe Horizontal (Deslizamiento)**:
    - *Swipe hacia la izquierda*: Adelantar a la siguiente carta de inmediato.
    - *Swipe hacia la derecha*: Repetir la carta anterior auditiva y visualmente.
  - **Tap (Toque)**: Pausar / Reanudar instantáneo con vibración háptica media.
  - **Long Press (Presión sostenida)**: Disparar modal de ganador asignado a la carta actual.
  - **Swipe Vertical**:
    - *Swipe hacia arriba*: Desplegar hoja de auditoría de premios en juego ("¿Qué queda?").
    - *Swipe hacia abajo*: Activar o salir de la pausa de intermedio de convivencia.
  - **Drag and Drop (Arrastrar y Soltar)**:
    - Arrastrar cartas del carrusel de historial para inspeccionarlas o re-cantarlas.
    - Reordenamiento libre de jugadores en la lista de participantes.
  - **Swipe to Dismiss / Action (Deslizar elemento)**:
    - Deslizar jugador en la lista para editar o desactivar.
  - **Feedback Háptico (HapticFeedback)**: Respuestas táctiles sutiles en cada gesto para una sensación física realista y placentera.
- **Regla Inviolable de Cierre de Sesión**:
  - No se puede finalizar la sesión/jornada si la última partida está en juego o inconclusa.
  - La partida debe haber concluido formalmente con su ganador de "Lotería" registrado.
  - Si se dicta "Finalizar Sesión" mientras una partida está abierta, la app notificará visual y auditivamente que primero debe culminar la partida actual.
- **Protocolo de pausa y registro de ganadores**:
  1. Al detectar la palabra clave de premio, se detiene el temporizador y el cantador de inmediato emite un timbre/campana característico.
  2. Se abre una hoja modal interactiva:
     - Indica la palabra clave detectada.
     - Permite definir la cantidad de ganadores concurrentes (1, 2, 3 o más en caso de empate/múltiples voces).
     - Selección rápida con búsqueda predictiva de los jugadores de la jornada o alta instantánea de un jugador nuevo.
     - Verificación visual de las cartas cantadas hasta el momento para validar la tabla ganadora.
     - Guardado y reanudación automática o manual.

---

## 3. Modelo de Datos Propuesto (Base para Autorización)

De acuerdo a las reglas del usuario, **siempre nos basaremos en los models para guardar y leer información de la base de datos**. A continuación se presenta el esquema propuesto para su revisión y autorización:

```dart
// 1. Jugador
class JugadorModel {
  final String id;
  final String nombre;
  final String? alias;
  final String? telefono;
  final DateTime fechaRegistro;
  final bool activo;
}

// 2. Jornada
class JornadaModel {
  final String id;
  final String titulo;
  final DateTime fechaInicio;
  final DateTime? fechaFin;
  final String estado; // 'activa', 'pausada', 'finalizada'
  final List<String> jugadoresIds;
  final String? notas;
}

// 3. Partida
class PartidaModel {
  final String id;
  final String jornadaId;
  final int numeroPartida; // Partida 1, 2, 3...
  final DateTime fechaInicio;
  final DateTime? fechaFin;
  final double velocidadSegundos;
  final String estado; // 'en_progreso', 'pausada', 'finalizada', 'cancelada'
  final List<int> cartasBarajadas; // Índices 1..54 en el orden sorteado
  final List<int> cartasCantadas;  // Índices 1..54 que ya salieron
  final int cartaActualIndex;
}

// 4. Registro de Ganador de Premio
class PremioGanadorModel {
  final String id;
  final String partidaId;
  final String jornadaId;
  final String tipoPremio; // 'centro', 'cuatro_esquinas', 'chorro', 'loteria'
  final String jugadorId;
  final String nombreJugador;
  final int cartaCorteNumero; // Número de carta en la que cantó
  final String cartaCorteNombre;
  final DateTime fechaHora;
  final double? montoPremio;
}

// 5. Carta de Lotería
class CartaLoteriaModel {
  final int numero;          // 1 a 54
  final String nombre;        // 'El Gallo', 'El Diablito'...
  final String copla;         // 'El que le cantó a San Pedro...'
  final String assetImagen;   // Ruta del recurso gráfico
  final String colorHex;      // Color temático representativo
}
```

---

## 4. Arquitectura de Software
- **Patrón:** Clean Architecture con enfoque por Features (Domain, Data, Presentation).
- **Manejo de Estado:** Riverpod / ValueNotifier / BLoC desacoplado para alta reactividad en tiempo real sin lag en audio/STT.
- **Persistencia Local:** SQLite (`sqflite`) para máxima robustez relacional en Android, integridad referencial y consultas analíticas de ganadores.
- **Generación de PDF:** Paquete `pdf` y `printing` con diseño editorial profesional (papel membretado mexicano, marcas de agua tradicionales, resumen por jornada, desglose de partidas, podio de ganadores y firmas).
- **UX/UI:**
  - Tema Festivo Mexicano Premium (Paleta inspirada en papel picado: Rosa Mexicano `#E4007C`, Amarillo Cempasúchil `#FFB300`, Verde Bandera `#006847`, Blanco Hueso `#F9F6F0` y Azul Añil `#0047AB`).
  - Gestos táctiles (Drag and Drop para mover jugadores, deslizamientos para repetir cartas, toques hápticos).
  - Modalidades adaptables para pantalla completa en Android (evita que la pantalla se apague con `wakelock_plus`).

---

## 5. Reportes y Consultas (con Vista Detalle, Edición y PDF)
1. **Historial de Jornadas y Partidas**:
   - Cada consulta en lista permite tocar para ver el detalle pormenorizado.
   - En el detalle se puede editar información (corregir nombres de ganadores, agregar notas, ajustar montos).
   - Botón directo y prominente para generar y previsualizar/imprimir el PDF del reporte.
2. **Reporte Estadístico de la Jornada**:
   - Tabla de posiciones (Leaderboard) con medallas.
   - Total de Loterías, Chorros, Cuatro Esquinas y Centros ganados por jugador.
   - Cartas más frecuentes de corte ganador.
   - Duración total de la jornada y tiempo promedio por partida.
