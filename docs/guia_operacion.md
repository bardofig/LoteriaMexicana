# Guía Oficial de Operación: Lotería Mexicana Tradicional

## 1. Introducción
La aplicación **Lotería Mexicana** para Android combina la calidez del juego tradicional mexicano con tecnología de vanguardia: asistencia continua por voz bidireccional, barajeo criptográfico con equidad estadística, gestos táctiles fluidos y generación instantánea de actas e informes en formato PDF.

---

## 2. Comandos y Operación por Voz (Manos Libres)
La app cuenta con **reconocimiento de voz continuo** en segundo plano. No necesitas tocar la pantalla durante la mayor parte de la sesión; la app escucha las órdenes y contesta vocalmente con el cantador:

| Comando por Voz | Respuesta del Cantador (TTS) | Acción del Sistema |
| :--- | :--- | :--- |
| **"¡Se va y se corre!"** | *"¡Se va y se corre!"* | Arranca formalmente el cantado de la partida y saca la primera carta. |
| **"Agregar jugador"** / **"Añadir jugador"** | *"¿Cuál es el nombre del nuevo jugador?"* | Pausa temporalmente y activa el micrófono en modo escucha de nombre. Al dictar el nombre, responde: *"Jugador [Nombre] agregado"* y lo registra en la base de datos. |
| **"Siete"** / **"Centro"** / **"Cuatro esquinas"** / **"Lotería"** (ej. *"¡Centro con la Dama!"*) | *"¡Atención! Cantaron [Premio] con [Carta]."* (o propone: *"¿Fue [Nombre] quien ganó?"*) | Pausa instantánea con aviso auditivo, abre el panel de ganadores, pre-selecciona la carta ganadora detectada y si detectó el nombre del jugador, lo pre-selecciona como propuesta. |
| **"Aún no hay ganador"** / **"Falsa alarma"** | *"Enterado, continúa en juego [Premio]. ¡Seguimos!"* | Descarta la pausa, mantiene el premio pendiente y reanuda el cantado de inmediato sin registrar ningún ganador. |
| **"¿Qué queda?"** / **"Premios pendientes"** | *"Quedan en juego: [Lista de premios pendientes]"* | Informa vocalmente las categorías que aún no han sido ganadas en la partida en curso. |
| **"Pausa"** / **"Pausar"** | *"Partida en pausa."* | Pausa inmediatamente el cantado de cartas por cualquier motivo (esperar a un jugador, servir botana, etc.). |
| **"Continuar Partida"** / **"Continuar"** | *"¡Continuamos con la partida!"* | Reanuda el cantado de cartas desde donde se quedó. |
| **"Finalizar Sesión"** | *"Sesión de lotería finalizada. ¡Felicidades a todos los ganadores!"* | **Regla:** Solo procede si la última partida ya concluyó con su premio de Lotería. Si la partida sigue activa, advierte: *"No se puede finalizar la sesión mientras la partida siga en curso"*. |

---

## 3. Suite de Gestos Táctiles y Hápticos
La interfaz ha sido diseñada para operarse mediante gestos intuitivos en la pantalla de juego:

- **Toque Simple (Tap) sobre la Carta**: Pausa o reanuda el cantado en caliente, con vibración física sutil.
- **Deslizar hacia la Izquierda ($\leftarrow$)**: Avanzar a la siguiente carta de inmediato (sin esperar el temporizador).
- **Deslizar hacia la Derecha ($\rightarrow$)**: Repetir la carta anterior visual y auditivamente.
- **Deslizar hacia Arriba ($\uparrow$)**: Desplegar la hoja modal de premios en juego (*"¿Qué queda?"*).
- **Deslizar hacia Abajo ($\downarrow$)**: Activar o salir de la pausa de **Intermedio de Convivencia** (ideal para pausas de botana o comida sin perder el estado).
- **Mantener Presionado (Long Press)**: Abrir directamente el diálogo de registro de ganador para la carta actual.
- **Arrastrar y Soltar (Drag & Drop)**: Arrastra cualquier carta del carrusel inferior de historial hacia el centro para inspeccionarla en tamaño grande o re-cantarla.
- **Reordenamiento de Jugadores**: En la pantalla de Jornada, arrastra los nombres para reflejar el acomodo de los participantes en la mesa.
- **Gestos sobre Tarjeta de Jugador (Dismissible)**:
  - Desliza hacia la **derecha** ($\rightarrow$): Abre la ficha de detalle del jugador.
  - Desliza hacia la **izquierda** ($\leftarrow$): Solicita confirmación para eliminar al participante.
  - **Botón de Basura Directo**: Cada participante cuenta con un ícono rojo de papelera para eliminarlo de inmediato con confirmación previa.

---

## 4. Reglas del Dominio y Flujo de Juego
1. **Dinámica Simplificada**: Los jugadores manejan su dinero, apuestas y tablas físicas directamente. La aplicación se concentra en dictar las cartas, arbitrar los premios y emitir el reporte oficial.
2. **Jerarquía Canónica de Premios**:
   - **Centro / Centrito**: Las 4 casillas centrales de la tabla.
   - **Cuatro Esquinas**: Los 4 extremos de la tabla.
   - **Siete**: Llenado completo de la Fila 1 (horizontal superior) junto con la Columna 4 (vertical derecha).
   - **Lotería**: Llenado completo de la tabla (16 cartas). **Es el premio mayor que concluye la partida**.
3. **Múltiples Ganadores y Coincidencia Obligatoria de Carta**: Si dos o más participantes cantan el mismo premio al mismo tiempo, el diálogo permite registrar a 2, 3 o más ganadores simultáneos. **Regla de Coincidencia**: Todos los ganadores del corte deben coincidir y quedan guardados con la misma carta ganadora (ej. si ganaron con *La Dama*, ambos participantes quedan registrados con la carta #30 La Dama).
4. **Detección de Carta Ganadora por Voz**: Si al gritar el premio se menciona la carta de corte (ej. *"¡Centro con la Dama!"*, *"¡Siete con el Borracho!"*), el sistema reconoce la carta automáticamente y la asigna como la carta ganadora coincidente.
5. **Propuesta Inteligente de Ganadores**: Conforme transcurre la partida, el analizador fonético identifica si en el grito venía el nombre de un participante registrado (*"¡Siete Don Pepe!"*), proponiéndolo por voz y pre-marcándolo como `Sugerido ⭐`. **Nunca se da por hecho automáticamente**, siempre queda como propuesta abierta para validar.
6. **Protección Anti-Eco Acústico al Registrar Jugador por Voz**: Al solicitar registrar un jugador con voz, el sistema **silencia el micrófono durante la formulación de la pregunta del cantador** e impone un periodo de gracia acústica de 750ms. Además, cuenta con un filtro léxico estricto que descarta palabras del sistema (como *"cuál es el nombre"*, *"nuevo jugador"*, etc.) y un debounce anti-duplicados, garantizando que el altavoz del teléfono nunca se registre a sí mismo.

---

## 5. Consultas, Edición y Reportes Oficiales en PDF
- **Acceso al Historial**: Toca el ícono de historial en la barra superior para ver todas las Jornadas y Partidas jugadas.
- **Detalle, Edición y Ficha de Jugador**: Al tocar cualquier participante o consulta se abre su ficha detallada donde se pueden:
  - **Editar Información**: Modificar nombre y alias/apodo directamente.
  - **Eliminar Participante**: Borrar al jugador duplicado o no deseado con confirmación segura.
  - **Emitir Ficha PDF**: Botón que genera instantáneamente el documento PDF individual del jugador con su historial de victorias y montos.
- **Botón de Reporte PDF General**: Presente en la pantalla de Partida, Jornada y Consultas. Al presionarlo genera instantáneamente el documento PDF oficial con membrete folclórico mexicano, ranking de ganadores, historial de cartas de corte y líneas de firmas de conformidad.

