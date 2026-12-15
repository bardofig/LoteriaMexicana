import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../core/cartas_catalogo.dart';
import '../../models/carta_loteria_model.dart';
import '../../models/jugador_model.dart';

/// Resultado del diálogo de ganadores.
class RegistroGanadoresResultado {
  final String tipoPremio;
  final List<JugadorModel> ganadores;
  final CartaLoteriaModel cartaGanadora;

  RegistroGanadoresResultado({
    required this.tipoPremio,
    required this.ganadores,
    required this.cartaGanadora,
  });
}

/// Diálogo interactivo simplificado para registrar ganadores al cantar premio.
/// Enfocado exclusivamente en quién ganó qué cosa y la carta coincidente con la que ganaron.
class RegistroGanadorDialog extends StatefulWidget {
  final String tipoPremioInicial;
  final List<JugadorModel> jugadoresDisponibles;
  final JugadorModel? jugadorSugerido;
  final CartaLoteriaModel? cartaGanadoraInicial;
  final List<int> cartasCantadasNumeros;
  final Future<JugadorModel> Function(String nombre) onCrearJugadorNuevo;

  const RegistroGanadorDialog({
    super.key,
    required this.tipoPremioInicial,
    required this.jugadoresDisponibles,
    this.jugadorSugerido,
    this.cartaGanadoraInicial,
    this.cartasCantadasNumeros = const [],
    required this.onCrearJugadorNuevo,
  });

  @override
  State<RegistroGanadorDialog> createState() => _RegistroGanadorDialogState();
}

class _RegistroGanadorDialogState extends State<RegistroGanadorDialog> {
  late String _tipoPremioSeleccionado;
  int _cantidadGanadoresDeseada = 1;
  final List<JugadorModel> _ganadoresSeleccionados = [];
  final TextEditingController _nuevoJugadorController = TextEditingController();

  late CartaLoteriaModel _cartaGanadoraSeleccionada;

  final List<String> _tiposPremios = [
    'centro',
    'cuatro_esquinas',
    'siete',
    'loteria',
  ];

  @override
  void initState() {
    super.initState();
    _tipoPremioSeleccionado = widget.tipoPremioInicial;
    _cartaGanadoraSeleccionada = widget.cartaGanadoraInicial ?? CartasCatalogo.cartas.first;
    if (widget.jugadorSugerido != null) {
      _ganadoresSeleccionados.add(widget.jugadorSugerido!);
    }
  }

  @override
  void dispose() {
    _nuevoJugadorController.dispose();
    super.dispose();
  }

  String _nombrePremio(String tipo) {
    switch (tipo) {
      case 'centro':
        return 'Centro';
      case 'cuatro_esquinas':
        return '4 Esquinas';
      case 'siete':
        return 'Siete (Fila 1 + Col 4)';
      case 'loteria':
        return '¡LOTERÍA!';
      default:
        return tipo;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      titlePadding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: const BoxDecoration(
          color: AppTheme.rosaMexicano,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Row(
          children: [
            const Icon(Icons.emoji_events, color: AppTheme.doradoPremio, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '¡CANTARON PREMIO!',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner de propuesta predictiva por voz si existe
            if (widget.jugadorSugerido != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.amarilloCempasuchil.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.amarilloCempasuchil),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.auto_awesome, color: AppTheme.amarilloCempasuchil, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Propuesta identificada: ${widget.jugadorSugerido!.nombre} ⭐\n(Confirma o selecciona otro participante)',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Selector de tipo de premio
            const Text(
              'Premio Cantado:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: _tiposPremios.map((tipo) {
                final esSeleccionado = _tipoPremioSeleccionado == tipo;
                return ChoiceChip(
                  label: Text(_nombrePremio(tipo)),
                  selected: esSeleccionado,
                  selectedColor: tipo == 'loteria' ? AppTheme.doradoPremio : AppTheme.amarilloCempasuchil,
                  labelStyle: TextStyle(
                    color: esSeleccionado ? Colors.black87 : Colors.grey.shade700,
                    fontWeight: esSeleccionado ? FontWeight.bold : FontWeight.normal,
                  ),
                  onSelected: (val) {
                    if (val) {
                      setState(() => _tipoPremioSeleccionado = tipo);
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Carta Ganadora (Coincidente para todos los ganadores simultáneos)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Carta con la que ganaron:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.verdeBandera.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('Coincidente', style: TextStyle(fontSize: 10, color: AppTheme.verdeBandera, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppTheme.amarilloCempasuchil,
                    child: Text(
                      '${_cartaGanadoraSeleccionada.numero}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _cartaGanadoraSeleccionada.nombre,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Text(
                          'Todos los ganadores de este corte coinciden con esta carta',
                          style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<CartaLoteriaModel>(
                    tooltip: 'Cambiar carta ganadora',
                    icon: const Icon(Icons.swap_horiz, color: AppTheme.azulAnil),
                    onSelected: (carta) {
                      setState(() => _cartaGanadoraSeleccionada = carta);
                    },
                    itemBuilder: (ctx) {
                      final cartasOpciones = widget.cartasCantadasNumeros.isNotEmpty
                          ? widget.cartasCantadasNumeros
                              .reversed
                              .map((n) => CartasCatalogo.obtenerPorNumero(n))
                              .toList()
                          : CartasCatalogo.cartas;
                      return cartasOpciones.map((c) {
                        return PopupMenuItem(
                          value: c,
                          child: Text('#${c.numero} ${c.nombre}'),
                        );
                      }).toList();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Selector de cantidad de ganadores concurrentes
            const Text(
              '¿Cuántos ganadores hubo? (Voces simultáneas):',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 6),
            Row(
              children: [1, 2, 3, 4].map((num) {
                final esSeleccionado = _cantidadGanadoresDeseada == num;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: Text('$num'),
                    selected: esSeleccionado,
                    onSelected: (val) {
                      setState(() {
                        _cantidadGanadoresDeseada = num;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Lista de jugadores disponibles para seleccionar
            Text(
              'Selecciona los ganadores (${_ganadoresSeleccionados.length}/$_cantidadGanadoresDeseada):',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 8),

            Container(
              constraints: const BoxConstraints(maxHeight: 160),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(12),
              ),
              child: widget.jugadoresDisponibles.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('No hay jugadores registrados aún. Agrega uno abajo.'),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: widget.jugadoresDisponibles.length,
                      itemBuilder: (context, index) {
                        final jugador = widget.jugadoresDisponibles[index];
                        final estaSeleccionado = _ganadoresSeleccionados.any((j) => j.id == jugador.id);

                        return CheckboxListTile(
                          dense: true,
                          title: Text(jugador.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                          value: estaSeleccionado,
                          onChanged: (bool? valor) {
                            setState(() {
                              if (valor == true) {
                                if (!_ganadoresSeleccionados.any((j) => j.id == jugador.id)) {
                                  _ganadoresSeleccionados.add(jugador);
                                }
                              } else {
                                _ganadoresSeleccionados.removeWhere((j) => j.id == jugador.id);
                              }
                            });
                          },
                        );
                      },
                    ),
            ),
            const SizedBox(height: 12),

            // Botón de agregar jugador rápido al vuelo
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nuevoJugadorController,
                    decoration: const InputDecoration(
                      hintText: 'Nombre de nuevo jugador...',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    backgroundColor: AppTheme.verdeBandera,
                  ),
                  onPressed: () async {
                    final texto = _nuevoJugadorController.text.trim();
                    if (texto.isNotEmpty) {
                      final nuevo = await widget.onCrearJugadorNuevo(texto);
                      setState(() {
                        _ganadoresSeleccionados.add(nuevo);
                        _nuevoJugadorController.clear();
                      });
                    }
                  },
                  child: const Text('Agregar', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: AppTheme.rojoLindo),
          icon: const Icon(Icons.cancel_outlined),
          label: const Text('Aún no hay ganador (Falsa alarma)'),
          onPressed: () {
            Navigator.pop(context, null);
          },
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.rosaMexicano,
          ),
          icon: const Icon(Icons.check_circle, color: Colors.white),
          label: const Text('Confirmar Ganadores', style: TextStyle(color: Colors.white)),
          onPressed: _ganadoresSeleccionados.isEmpty
              ? null
              : () {
                  Navigator.pop(
                    context,
                    RegistroGanadoresResultado(
                      tipoPremio: _tipoPremioSeleccionado,
                      ganadores: _ganadoresSeleccionados,
                      cartaGanadora: _cartaGanadoraSeleccionada,
                    ),
                  );
                },
        ),
      ],
    );
  }
}
