import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../core/cartas_catalogo.dart';
import '../../domain/carta_ocr_matcher.dart';
import '../../models/carta_loteria_model.dart';

/// Hoja modal interactiva para consultar en pausa qué cartas ya salieron,
/// en qué posición exacta (1..54) y cuáles faltan por cantar.
class VerificadorCartasSheet extends StatefulWidget {
  final List<int> cartasCantadas;
  final int numeroPartida;
  final VoidCallback? onImprimirPdf;
  final void Function(CartaLoteriaModel carta)? onInspeccionarCarta;

  const VerificadorCartasSheet({
    super.key,
    required this.cartasCantadas,
    required this.numeroPartida,
    this.onImprimirPdf,
    this.onInspeccionarCarta,
  });

  static Future<void> mostrar(
    BuildContext context, {
    required List<int> cartasCantadas,
    required int numeroPartida,
    VoidCallback? onImprimirPdf,
    void Function(CartaLoteriaModel carta)? onInspeccionarCarta,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => VerificadorCartasSheet(
        cartasCantadas: cartasCantadas,
        numeroPartida: numeroPartida,
        onImprimirPdf: onImprimirPdf,
        onInspeccionarCarta: onInspeccionarCarta,
      ),
    );
  }

  @override
  State<VerificadorCartasSheet> createState() => _VerificadorCartasSheetState();
}

class _VerificadorCartasSheetState extends State<VerificadorCartasSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  String _busqueda = '';
  bool _masRecientesPrimero = true;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  bool _coincideFiltro(CartaLoteriaModel carta, int? posicion) {
    if (_busqueda.trim().isEmpty) return true;
    final q = CartaOcrMatcher.normalizar(_busqueda);
    final nombreNorm = CartaOcrMatcher.normalizar(carta.nombre);
    return nombreNorm.contains(q) ||
        '${carta.numero}' == q ||
        (posicion != null && '$posicion' == q);
  }

  @override
  Widget build(BuildContext context) {
    final totalSalieron = widget.cartasCantadas.length;
    final totalFaltan = 54 - totalSalieron;

    final posiciones = <int, int>{};
    for (int i = 0; i < widget.cartasCantadas.length; i++) {
      posiciones[widget.cartasCantadas[i]] = i + 1;
    }

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.84,
      maxChildSize: 0.95,
      minChildSize: 0.50,
      builder: (context, scrollCtrl) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.fact_check, color: AppTheme.rosaMexicano),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Control de Cartas • Partida #${widget.numeroPartida}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Han salido $totalSalieron de 54 cartas (Faltan $totalFaltan)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.onImprimirPdf != null)
                    IconButton(
                      icon: const Icon(Icons.picture_as_pdf,
                          color: AppTheme.verdeBandera),
                      tooltip: 'Exportar estado a PDF',
                      onPressed: widget.onImprimirPdf,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Verificar carta por nombre, #carta o #posición...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _busqueda = v),
              ),
              const SizedBox(height: 8),
              TabBar(
                controller: _tabCtrl,
                labelColor: AppTheme.rosaMexicano,
                indicatorColor: AppTheme.rosaMexicano,
                tabs: [
                  Tab(text: 'Salieron ($totalSalieron)'),
                  Tab(text: 'Faltan ($totalFaltan)'),
                  const Tab(text: 'Todas (54)'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _buildListaSalieron(scrollCtrl, posiciones),
                    _buildListaSinSalir(scrollCtrl, posiciones),
                    _buildListaTodas(scrollCtrl, posiciones),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildListaSalieron(
    ScrollController scrollCtrl,
    Map<int, int> posiciones,
  ) {
    if (widget.cartasCantadas.isEmpty) {
      return const Center(
        child: Text(
          'Aún no ha salido ninguna carta en esta partida.',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    final indices = List<int>.generate(
      widget.cartasCantadas.length,
      (i) => _masRecientesPrimero ? (widget.cartasCantadas.length - 1 - i) : i,
    );

    final elementos = indices
        .map((idx) {
          final num = widget.cartasCantadas[idx];
          return MapEntry(idx + 1, CartasCatalogo.obtenerPorNumero(num));
        })
        .where((e) => _coincideFiltro(e.value, e.key))
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ActionChip(
                avatar: const Icon(Icons.swap_vert, size: 16),
                label: Text(
                  _masRecientesPrimero
                      ? 'Más reciente primero'
                      : 'Orden de salida (1 → ${widget.cartasCantadas.length})',
                  style: const TextStyle(fontSize: 11),
                ),
                onPressed: () =>
                    setState(() => _masRecientesPrimero = !_masRecientesPrimero),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: scrollCtrl,
            itemCount: elementos.length,
            itemBuilder: (_, i) {
              final pos = elementos[i].key;
              final carta = elementos[i].value;
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  onTap: widget.onInspeccionarCarta != null
                      ? () {
                          Navigator.pop(context);
                          widget.onInspeccionarCarta!(carta);
                        }
                      : null,
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset(
                      carta.assetImagen,
                      width: 38,
                      height: 52,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: Text(
                    carta.nombre,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('Carta oficial #${carta.numero}'),
                  trailing: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.verdeBandera.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.verdeBandera),
                    ),
                    child: Text(
                      'Posición #$pos',
                      style: const TextStyle(
                        color: AppTheme.verdeBandera,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildListaSinSalir(
    ScrollController scrollCtrl,
    Map<int, int> posiciones,
  ) {
    final faltantes = CartasCatalogo.cartas
        .where((c) => !posiciones.containsKey(c.numero))
        .where((c) => _coincideFiltro(c, null))
        .toList();

    if (faltantes.isEmpty) {
      return const Center(
        child: Text(
          'No hay cartas pendientes con ese filtro.',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      controller: scrollCtrl,
      padding: const EdgeInsets.only(top: 8),
      itemCount: faltantes.length,
      itemBuilder: (_, i) {
        final carta = faltantes[i];
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                carta.assetImagen,
                width: 38,
                height: 52,
                fit: BoxFit.cover,
              ),
            ),
            title: Text(
              carta.nombre,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('Carta oficial #${carta.numero}'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Sin salir',
                style: TextStyle(
                  color: Colors.black54,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildListaTodas(
    ScrollController scrollCtrl,
    Map<int, int> posiciones,
  ) {
    final todas = CartasCatalogo.cartas
        .where((c) => _coincideFiltro(c, posiciones[c.numero]))
        .toList();

    return ListView.builder(
      controller: scrollCtrl,
      padding: const EdgeInsets.only(top: 8),
      itemCount: todas.length,
      itemBuilder: (_, i) {
        final carta = todas[i];
        final pos = posiciones[carta.numero];
        final salio = pos != null;

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            onTap: salio && widget.onInspeccionarCarta != null
                ? () {
                    Navigator.pop(context);
                    widget.onInspeccionarCarta!(carta);
                  }
                : null,
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: ColorFiltered(
                colorFilter: salio
                    ? const ColorFilter.mode(
                        Colors.transparent, BlendMode.multiply)
                    : const ColorFilter.mode(
                        Colors.black38, BlendMode.darken),
                child: Image.asset(
                  carta.assetImagen,
                  width: 38,
                  height: 52,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            title: Text(
              '#${carta.numero} ${carta.nombre}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: salio ? null : Colors.grey.shade700,
              ),
            ),
            trailing: salio
                ? Chip(
                    backgroundColor:
                        AppTheme.verdeBandera.withValues(alpha: 0.14),
                    side: const BorderSide(color: AppTheme.verdeBandera),
                    label: Text(
                      'Salió #$pos',
                      style: const TextStyle(
                        color: AppTheme.verdeBandera,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  )
                : const Chip(
                    label: Text(
                      'Pendiente',
                      style: TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                  ),
          ),
        );
      },
    );
  }
}
