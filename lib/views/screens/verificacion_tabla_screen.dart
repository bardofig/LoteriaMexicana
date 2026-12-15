import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../controllers/club_controller.dart';
import '../../core/app_theme.dart';
import '../../core/cartas_catalogo.dart';
import '../../models/jugador_model.dart';
import '../../models/tabla_loteria_model.dart';
import '../../services/escaner_tabla_service.dart';

/// Pantalla de Verificación Rápida post-escaneo o edición manual de una Tabla 4x4.
/// Muestra la foto capturada junto a la matriz digitalizada para validar y corregir con un toque.
class VerificacionTablaScreen extends StatefulWidget {
  final ClubController clubController;
  final JugadorModel socio;
  final ResultadoEscaneoTabla? resultadoEscaneo;
  final TablaLoteriaModel? tablaExistente;
  final int numeroTablaSugerido;

  const VerificacionTablaScreen({
    super.key,
    required this.clubController,
    required this.socio,
    this.resultadoEscaneo,
    this.tablaExistente,
    required this.numeroTablaSugerido,
  });

  @override
  State<VerificacionTablaScreen> createState() =>
      _VerificacionTablaScreenState();
}

class _VerificacionTablaScreenState extends State<VerificacionTablaScreen> {
  late TextEditingController _numeroCtrl;
  late TextEditingController _aliasCtrl;
  late List<int> _casillas;
  late List<CeldaEscaneada?> _diagnosticoCeldas;
  late bool _activaEnSesion;
  String? _fotoPath;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final existente = widget.tablaExistente;
    final escaneo = widget.resultadoEscaneo;

    _numeroCtrl = TextEditingController(
      text: '${existente?.numeroTabla ?? widget.numeroTablaSugerido}',
    );
    _aliasCtrl = TextEditingController(text: existente?.alias ?? '');
    _activaEnSesion = existente?.activaEnSesion ?? true;
    _fotoPath = escaneo?.fotoRecortadaPath ?? existente?.fotoReferenciaPath;

    if (escaneo != null) {
      _diagnosticoCeldas = List<CeldaEscaneada?>.from(escaneo.celdas);
      _casillas = escaneo.celdas
          .asMap()
          .entries
          .map((e) => e.value.cartaNumero ?? (e.key + 1))
          .toList();
    } else if (existente != null && existente.casillas.length == 16) {
      _casillas = List<int>.from(existente.casillas);
      _diagnosticoCeldas = List<CeldaEscaneada?>.filled(16, null);
    } else {
      _casillas = List<int>.generate(16, (i) => i + 1);
      _diagnosticoCeldas = List<CeldaEscaneada?>.filled(16, null);
    }
  }

  @override
  void dispose() {
    _numeroCtrl.dispose();
    _aliasCtrl.dispose();
    super.dispose();
  }

  Set<int> _cartasDuplicadas() {
    final conteo = <int, int>{};
    for (final c in _casillas) {
      conteo[c] = (conteo[c] ?? 0) + 1;
    }
    return conteo.entries
        .where((e) => e.value > 1)
        .map((e) => e.key)
        .toSet();
  }

  Future<void> _seleccionarCartaParaCelda(int index) async {
    HapticFeedback.selectionClick();
    final duplicadas = _cartasDuplicadas();
    final seleccion = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _SelectorCartaSheet(
        cartaActual: _casillas[index],
        cartasUsadas: _casillas.toSet(),
        esCeldaDuplicada: duplicadas.contains(_casillas[index]),
      ),
    );

    if (seleccion != null && mounted) {
      setState(() {
        _casillas[index] = seleccion;
        _diagnosticoCeldas[index] = CeldaEscaneada(
          indice: index,
          cartaNumero: seleccion,
          confianza: 1.0,
          metodo: MetodoReconocimiento.ocr,
          requiereRevision: false,
        );
      });
    }
  }

  Future<void> _guardarTabla() async {
    final duplicadas = _cartasDuplicadas();
    if (duplicadas.isNotEmpty) {
      final nombres = duplicadas
          .map((n) => '#$n ${CartasCatalogo.obtenerPorNumero(n).nombre}')
          .join(', ');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Corrige las cartas duplicadas antes de guardar: $nombres',
          ),
          backgroundColor: AppTheme.rojoLindo,
        ),
      );
      return;
    }

    final numTabla =
        int.tryParse(_numeroCtrl.text.trim()) ?? widget.numeroTablaSugerido;

    setState(() => _guardando = true);
    HapticFeedback.mediumImpact();

    final tabla = TablaLoteriaModel(
      id: widget.tablaExistente?.id ??
          'tabla_${DateTime.now().millisecondsSinceEpoch}',
      socioId: widget.socio.id,
      numeroTabla: numTabla,
      alias: _aliasCtrl.text.trim().isNotEmpty ? _aliasCtrl.text.trim() : null,
      casillas: List<int>.from(_casillas),
      activaEnSesion: _activaEnSesion,
      fotoReferenciaPath: _fotoPath,
      fechaRegistro: widget.tablaExistente?.fechaRegistro ?? DateTime.now(),
    );

    await widget.clubController.guardarTabla(tabla);

    if (mounted) {
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${tabla.etiqueta} guardada para ${widget.socio.nombre}.'),
          backgroundColor: AppTheme.verdeBandera,
        ),
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final duplicadas = _cartasDuplicadas();
    final tieneFoto = _fotoPath != null && File(_fotoPath!).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.resultadoEscaneo != null
              ? 'Verificar Tabla Escaneada'
              : (widget.tablaExistente == null
                  ? 'Nueva Tabla 4×4'
                  : 'Editar ${widget.tablaExistente!.etiqueta}'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: 'Guardar Tabla',
            onPressed: _guardando ? null : _guardarTabla,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final esAncho = constraints.maxWidth >= 760;

          final widgetFoto = tieneFoto
              ? Card(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.photo_camera_back,
                                size: 16, color: AppTheme.rosaMexicano),
                            SizedBox(width: 6),
                            Text(
                              'Foto física de referencia',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: esAncho ? 420 : 190,
                            ),
                            child: Center(
                              child: Image.file(
                                File(_fotoPath!),
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink();

          final widgetMatriz = Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Matriz 4×4 Digital (toca una casilla para corregir)',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                      if (duplicadas.isNotEmpty)
                        Chip(
                          label: Text(
                            '${duplicadas.length} duplicada(s)',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 11),
                          ),
                          backgroundColor: AppTheme.rojoLindo,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AspectRatio(
                    aspectRatio: 0.78,
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 16,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 6,
                        mainAxisSpacing: 6,
                        childAspectRatio: 0.72,
                      ),
                      itemBuilder: (_, idx) {
                        final numCarta = _casillas[idx];
                        final carta = CartasCatalogo.obtenerPorNumero(numCarta);
                        final diag = _diagnosticoCeldas[idx];
                        final esDuplicada = duplicadas.contains(numCarta);
                        final revisar = diag?.requiereRevision ?? false;

                        final Color bordeColor;
                        if (esDuplicada) {
                          bordeColor = AppTheme.rojoLindo;
                        } else if (revisar) {
                          bordeColor = AppTheme.amarilloCempasuchil;
                        } else {
                          bordeColor = AppTheme.verdeBandera;
                        }

                        return InkWell(
                          onTap: () => _seleccionarCartaParaCelda(idx),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: bordeColor, width: 2.5),
                              color: Colors.white,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(7),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.asset(
                                    carta.assetImagen,
                                    fit: BoxFit.cover,
                                  ),
                                  Positioned(
                                    top: 2,
                                    left: 2,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: Colors.black87,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        '#${carta.numero}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (esDuplicada || revisar)
                                    Positioned(
                                      top: 2,
                                      right: 2,
                                      child: Icon(
                                        esDuplicada
                                            ? Icons.error
                                            : Icons.warning_amber_rounded,
                                        size: 16,
                                        color: bordeColor,
                                      ),
                                    ),
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 3, vertical: 2),
                                      color: Colors.black.withValues(alpha: 0.72),
                                      child: Text(
                                        carta.nombre,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );

          final widgetFormulario = Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _numeroCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'No. Tabla',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _aliasCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Alias (opcional)',
                            hintText: 'Ej. Cartón azul',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Activa en la sesión actual'),
                    subtitle: const Text(
                        'Participa en la detección automática de premios'),
                    value: _activaEnSesion,
                    activeThumbColor: AppTheme.verdeBandera,
                    onChanged: (v) => setState(() => _activaEnSesion = v),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.verdeBandera,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      icon: _guardando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.save, color: Colors.white),
                      label: Text(
                        'GUARDAR TABLA PARA ${widget.socio.nombre.toUpperCase()}',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      onPressed: _guardando ? null : _guardarTabla,
                    ),
                  ),
                ],
              ),
            ),
          );

          if (esAncho) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (tieneFoto) ...[
                    Expanded(flex: 4, child: widgetFoto),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 6,
                    child: Column(
                      children: [
                        widgetMatriz,
                        const SizedBox(height: 12),
                        widgetFormulario,
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              if (tieneFoto) ...[
                widgetFoto,
                const SizedBox(height: 10),
              ],
              widgetMatriz,
              const SizedBox(height: 10),
              widgetFormulario,
            ],
          );
        },
      ),
    );
  }
}

class _SelectorCartaSheet extends StatefulWidget {
  final int cartaActual;
  final Set<int> cartasUsadas;
  final bool esCeldaDuplicada;

  const _SelectorCartaSheet({
    required this.cartaActual,
    required this.cartasUsadas,
    required this.esCeldaDuplicada,
  });

  @override
  State<_SelectorCartaSheet> createState() => _SelectorCartaSheetState();
}

class _SelectorCartaSheetState extends State<_SelectorCartaSheet> {
  String _filtro = '';

  @override
  Widget build(BuildContext context) {
    final cartas = CartasCatalogo.cartas.where((c) {
      if (_filtro.trim().isEmpty) return true;
      final q = _filtro.toLowerCase().trim();
      return c.nombre.toLowerCase().contains(q) || '${c.numero}' == q;
    }).toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      maxChildSize: 0.94,
      minChildSize: 0.45,
      builder: (_, scrollCtrl) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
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
              const SizedBox(height: 12),
              const Text(
                'Seleccionar Carta de la Casilla',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              TextField(
                autofocus: false,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Buscar por nombre o número (1-54)...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _filtro = v),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: GridView.builder(
                  controller: scrollCtrl,
                  itemCount: cartas.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.68,
                  ),
                  itemBuilder: (_, idx) {
                    final carta = cartas[idx];
                    final esActual = carta.numero == widget.cartaActual;
                    final yaEnTabla =
                        widget.cartasUsadas.contains(carta.numero) && !esActual;

                    return InkWell(
                      onTap: () => Navigator.pop(context, carta.numero),
                      borderRadius: BorderRadius.circular(10),
                      child: Opacity(
                        opacity: yaEnTabla ? 0.45 : 1.0,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: esActual
                                  ? AppTheme.rosaMexicano
                                  : Colors.grey.shade300,
                              width: esActual ? 3 : 1,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(carta.assetImagen, fit: BoxFit.cover),
                                Positioned(
                                  top: 2,
                                  left: 2,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4, vertical: 1),
                                    color: Colors.black87,
                                    child: Text(
                                      '#${carta.numero}',
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 9),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    color: Colors.black.withValues(alpha: 0.72),
                                    child: Text(
                                      carta.nombre,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 9),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
