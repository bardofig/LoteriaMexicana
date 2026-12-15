import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../controllers/club_controller.dart';
import '../../core/app_theme.dart';
import '../../core/reglas_preset_catalogo.dart';
import '../../domain/patron_matcher.dart';
import '../../models/regla_premio_model.dart';
import '../../services/cantador_tts_service.dart';
import '../widgets/patron_4x4_preview.dart';

/// Editor Visual Interactivo 4x4 para crear o personalizar cualquier regla/patrón ganador.
class EditorPatron4x4Screen extends StatefulWidget {
  final ClubController clubController;
  final ReglaPremioModel? reglaExistente;

  const EditorPatron4x4Screen({
    super.key,
    required this.clubController,
    this.reglaExistente,
  });

  @override
  State<EditorPatron4x4Screen> createState() => _EditorPatron4x4ScreenState();
}

class _EditorPatron4x4ScreenState extends State<EditorPatron4x4Screen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nombreCtrl;
  late TextEditingController _fraseCtrl;
  late TextEditingController _montoCtrl;
  late Set<int> _celdasSeleccionadas;
  late bool _activa;
  late bool _permiteRotaciones;
  late bool _permiteTraslaciones;
  late bool _incluirDiagonales;
  late bool _finalizaPartida;
  late String _colorHex;

  static const List<String> _paleta = [
    '#E4007C',
    '#006847',
    '#0D47A1',
    '#EF6C00',
    '#00838F',
    '#6A1B9A',
    '#AD1457',
    '#D32F2F',
  ];

  @override
  void initState() {
    super.initState();
    final r = widget.reglaExistente;
    _nombreCtrl = TextEditingController(text: r?.nombre ?? '');
    _fraseCtrl = TextEditingController(text: r?.fraseCanto ?? '');
    _montoCtrl = TextEditingController(
      text: r?.montoSugerido != null ? r!.montoSugerido!.toStringAsFixed(0) : '',
    );
    _celdasSeleccionadas = Set<int>.from(r?.celdasBase ?? const [0, 1, 2, 3]);
    _activa = r?.activa ?? true;
    _permiteRotaciones = r?.permiteRotaciones ?? false;
    _permiteTraslaciones = r?.permiteTraslaciones ?? false;
    _incluirDiagonales = r?.incluirDiagonales ?? false;
    _finalizaPartida = r?.finalizaPartida ?? false;
    _colorHex = r?.colorHex ?? '#E4007C';
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _fraseCtrl.dispose();
    _montoCtrl.dispose();
    super.dispose();
  }

  Color _parseColor(String hex) {
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppTheme.rosaMexicano;
    }
  }

  ReglaPremioModel _construirModeloTemporal() {
    final existente = widget.reglaExistente;
    final nombre = _nombreCtrl.text.trim().isEmpty
        ? 'Patrón Personalizado'
        : _nombreCtrl.text.trim();
    final frase = _fraseCtrl.text.trim().isEmpty ? '¡$nombre!' : _fraseCtrl.text.trim();
    final codigo = existente?.codigo ??
        nombre
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
            .replaceAll(RegExp(r'^_|_$'), '');

    return ReglaPremioModel(
      id: existente?.id ?? 'regla_${DateTime.now().millisecondsSinceEpoch}',
      codigo: codigo.isEmpty ? 'personalizada' : codigo,
      nombre: nombre,
      fraseCanto: frase,
      activa: _activa,
      ordenPrioridad:
          existente?.ordenPrioridad ?? (widget.clubController.reglas.length + 1),
      montoSugerido: double.tryParse(_montoCtrl.text.trim()),
      celdasBase: (_celdasSeleccionadas.toList()..sort()),
      permiteRotaciones: _permiteRotaciones,
      permiteTraslaciones: _permiteTraslaciones,
      incluirDiagonales: _incluirDiagonales,
      finalizaPartida: _finalizaPartida,
      esPreset: existente?.esPreset ?? false,
      colorHex: _colorHex,
    );
  }

  void _aplicarPlantilla(List<int> celdas, {bool rot = false, bool tras = false, bool diag = false}) {
    HapticFeedback.selectionClick();
    setState(() {
      _celdasSeleccionadas = Set<int>.from(celdas);
      _permiteRotaciones = rot;
      _permiteTraslaciones = tras;
      _incluirDiagonales = diag;
    });
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_celdasSeleccionadas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona al menos 1 casilla en la cuadrícula 4×4.'),
          backgroundColor: AppTheme.rojoLindo,
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    final modelo = _construirModeloTemporal();
    await widget.clubController.guardarRegla(modelo);
    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorTema = _parseColor(_colorHex);
    final previewModel = _construirModeloTemporal();
    final mascaras = PatronMatcher.generarMascarasValidas(previewModel);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.reglaExistente == null
              ? 'Nuevo Patrón 4×4'
              : 'Editar: ${widget.reglaExistente!.nombre}',
        ),
        actions: [
          if (widget.reglaExistente != null && !widget.reglaExistente!.esPreset)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Eliminar Regla',
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('¿Eliminar regla de premio?'),
                    content: Text(
                        'Se eliminará "${widget.reglaExistente!.nombre}" del catálogo del club.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancelar')),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.rojoLindo),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Eliminar',
                            style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                );
                if (ok == true && mounted) {
                  await widget.clubController.eliminarRegla(widget.reglaExistente!.id);
                  if (mounted) Navigator.pop(context, true);
                }
              },
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Datos básicos del premio
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _nombreCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del Premio / Figura',
                        hintText: 'Ej. Lotería, Siete, Centro, Chorro...',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Ingresa un nombre para la regla'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _fraseCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Canto de Voz (TTS)',
                              hintText: 'Ej. ¡Buenas!, ¡Llena!, ¡Lotería!',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: colorTema,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.volume_up),
                          tooltip: 'Probar canto por voz',
                          onPressed: () {
                            final texto = _fraseCtrl.text.trim().isNotEmpty
                                ? _fraseCtrl.text.trim()
                                : '¡${_nombreCtrl.text.trim()}!';
                            CantadorTtsService.instance.cantarAvisoPremio(texto);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: ['¡Lotería!', '¡Buenas!', '¡Llena!', '¡Centro!', '¡Siete!', '¡Chorro!']
                          .map(
                            (chip) => ActionChip(
                              label: Text(chip, style: const TextStyle(fontSize: 12)),
                              onPressed: () => setState(() => _fraseCtrl.text = chip),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _montoCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Premio sugerido \$ (opcional)',
                        prefixIcon: Icon(Icons.attach_money),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Color distintivo:',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      children: _paleta.map((hex) {
                        final col = _parseColor(hex);
                        final selected = _colorHex == hex;
                        return GestureDetector(
                          onTap: () => setState(() => _colorHex = hex),
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: col,
                            child: selected
                                ? const Icon(Icons.check, color: Colors.white, size: 18)
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Editor Visual Interactivo 4x4
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Editor Visual 4×4',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${_celdasSeleccionadas.length} / 16 casillas',
                          style: TextStyle(
                            color: colorTema,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Toca las casillas para dibujar el patrón ganador.',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 280),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: GridView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: 16,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                            ),
                            itemBuilder: (_, idx) {
                              final activa = _celdasSeleccionadas.contains(idx);
                              return InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    if (activa) {
                                      _celdasSeleccionadas.remove(idx);
                                    } else {
                                      _celdasSeleccionadas.add(idx);
                                    }
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  decoration: BoxDecoration(
                                    color: activa ? colorTema : Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: activa
                                          ? colorTema
                                          : Colors.grey.shade300,
                                      width: 2,
                                    ),
                                    boxShadow: activa
                                        ? [
                                            BoxShadow(
                                              color: colorTema.withValues(alpha: 0.3),
                                              blurRadius: 6,
                                              offset: const Offset(0, 3),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${idx + 1}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: activa
                                            ? Colors.white
                                            : Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Plantillas rápidas:',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        ActionChip(
                          label: const Text('Llena'),
                          onPressed: () =>
                              _aplicarPlantilla(ReglasPresetCatalogo.celdasLlena),
                        ),
                        ActionChip(
                          label: const Text('Centro'),
                          onPressed: () =>
                              _aplicarPlantilla(ReglasPresetCatalogo.celdasCentro),
                        ),
                        ActionChip(
                          label: const Text('4 Esquinas'),
                          onPressed: () =>
                              _aplicarPlantilla(ReglasPresetCatalogo.celdasEsquinas),
                        ),
                        ActionChip(
                          label: const Text('Siete Clásico'),
                          onPressed: () =>
                              _aplicarPlantilla(ReglasPresetCatalogo.celdasSieteClasico),
                        ),
                        ActionChip(
                          label: const Text('Siete Diagonal'),
                          onPressed: () => _aplicarPlantilla(
                              ReglasPresetCatalogo.celdasSieteDiagonal),
                        ),
                        ActionChip(
                          label: const Text('Chorro'),
                          onPressed: () => _aplicarPlantilla(
                            ReglasPresetCatalogo.celdasChorroHorizontal,
                            rot: true,
                            tras: true,
                            diag: true,
                          ),
                        ),
                        ActionChip(
                          label: const Text('Cruz X'),
                          onPressed: () =>
                              _aplicarPlantilla(ReglasPresetCatalogo.celdasCruzX),
                        ),
                        ActionChip(
                          label: const Text('Marco'),
                          onPressed: () =>
                              _aplicarPlantilla(ReglasPresetCatalogo.celdasMarco),
                        ),
                        ActionChip(
                          label: const Text('Limpiar'),
                          onPressed: () => _aplicarPlantilla(const []),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Opciones de orientación y comportamiento
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      title: const Text('Premio Activo'),
                      subtitle: const Text('Se evaluará automáticamente durante las partidas'),
                      value: _activa,
                      activeThumbColor: AppTheme.verdeBandera,
                      onChanged: (v) => setState(() => _activa = v),
                    ),
                    SwitchListTile(
                      title: const Text('Permitir Rotaciones (90°, 180°, 270°)'),
                      subtitle: const Text('Válido en cualquier orientación rotada'),
                      value: _permiteRotaciones,
                      activeThumbColor: colorTema,
                      onChanged: (v) => setState(() => _permiteRotaciones = v),
                    ),
                    SwitchListTile(
                      title: const Text('Permitir Traslaciones (cualquier fila/col)'),
                      subtitle: const Text('Útil para Chorro o figuras desplazables'),
                      value: _permiteTraslaciones,
                      activeThumbColor: colorTema,
                      onChanged: (v) => setState(() => _permiteTraslaciones = v),
                    ),
                    SwitchListTile(
                      title: const Text('Incluir Diagonales'),
                      subtitle: const Text('Agrega las 2 diagonales completas de 4 casillas'),
                      value: _incluirDiagonales,
                      activeThumbColor: colorTema,
                      onChanged: (v) => setState(() => _incluirDiagonales = v),
                    ),
                    SwitchListTile(
                      title: const Text('Finaliza la Partida (Premio Mayor)'),
                      subtitle: const Text('Al ganarse este premio, termina la ronda actual'),
                      value: _finalizaPartida,
                      activeThumbColor: AppTheme.rosaMexicano,
                      onChanged: (v) => setState(() => _finalizaPartida = v),
                    ),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Combinaciones válidas generadas: ${mascaras.length}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (mascaras.isNotEmpty)
                            SizedBox(
                              height: 58,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: mascaras.length,
                                separatorBuilder: (_, __) => const SizedBox(width: 8),
                                itemBuilder: (_, i) {
                                  final celdas =
                                      PatronMatcher.mascaraACeldas(mascaras[i]).toSet();
                                  return Patron4x4Preview(
                                    celdasActivas: celdas,
                                    colorActivo: colorTema,
                                    size: 54,
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: colorTema,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              icon: const Icon(Icons.save, color: Colors.white),
              label: const Text(
                'GUARDAR PATRÓN DE PREMIO',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              onPressed: _guardar,
            ),
          ],
        ),
      ),
    );
  }
}
