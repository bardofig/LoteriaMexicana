import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/app_theme.dart';
import '../../core/cartas_catalogo.dart';
import '../../domain/evaluador_ganadores_engine.dart';
import 'patron_4x4_preview.dart';

/// Acciones posibles al confirmar el modal de ganador en vivo.
enum AccionPostGanador {
  continuarPartida,
  siguientePartida,
  finalizarSesion,
}

/// Modal festivo de alto impacto visual para anunciar ganadores detectados
/// en tiempo real, mostrando la tabla ganadora 4x4 con sus casillas marcadas.
class AnuncioGanadorModal extends StatefulWidget {
  final ResultadoEvaluacionCarta resultado;
  final Set<int> cartasCantadas;
  final Map<int, int>? posicionesCartas;
  final int? autoReanudarSegundos;

  const AnuncioGanadorModal({
    super.key,
    required this.resultado,
    required this.cartasCantadas,
    this.posicionesCartas,
    this.autoReanudarSegundos,
  });

  @override
  State<AnuncioGanadorModal> createState() => _AnuncioGanadorModalState();
}

class _AnuncioGanadorModalState extends State<AnuncioGanadorModal> {
  int _indiceGanadorSeleccionado = 0;
  int? _segundosRestantes;
  Timer? _timerAuto;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    if (!widget.resultado.finalizaPartida &&
        widget.autoReanudarSegundos != null &&
        widget.autoReanudarSegundos! > 0) {
      _segundosRestantes = widget.autoReanudarSegundos;
      _timerAuto = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        if ((_segundosRestantes ?? 0) <= 1) {
          t.cancel();
          Navigator.pop(context, AccionPostGanador.continuarPartida);
        } else {
          setState(() => _segundosRestantes = _segundosRestantes! - 1);
        }
      });
    }
  }

  @override
  void dispose() {
    _timerAuto?.cancel();
    super.dispose();
  }

  void _cancelarAutoReanudacion() {
    if (_timerAuto != null) {
      _timerAuto?.cancel();
      _timerAuto = null;
      setState(() => _segundosRestantes = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hallazgos = widget.resultado.hallazgos;
    final actual = hallazgos[_indiceGanadorSeleccionado.clamp(0, hallazgos.length - 1)];
    final cartaCorte = CartasCatalogo.obtenerPorNumero(widget.resultado.cartaCorteNumero);
    final esEmpate = hallazgos.length > 1;
    final finaliza = widget.resultado.finalizaPartida;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Cabecera festiva de alto impacto
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: finaliza
                      ? const [AppTheme.rosaMexicano, Color(0xFF880E4F)]
                      : const [AppTheme.verdeBandera, Color(0xFF004D33)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.amarilloCempasuchil,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      finaliza ? Icons.emoji_events : Icons.celebration,
                      color: Colors.black87,
                      size: 30,
                    ),
                  ).animate().scale(duration: 450.ms, curve: Curves.elasticOut),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          esEmpate
                              ? '¡EMPATE DETECTADO! (${hallazgos.length})'
                              : actual.regla.fraseCanto.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Carta de corte: #${cartaCorte.numero} ${cartaCorte.nombre}',
                          style: const TextStyle(
                            color: AppTheme.amarilloCempasuchil,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Selector si hubo múltiples ganadores/empate
            if (hallazgos.length > 1)
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  itemCount: hallazgos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final h = hallazgos[idx];
                    final selected = idx == _indiceGanadorSeleccionado;
                    return ChoiceChip(
                      selected: selected,
                      selectedColor: AppTheme.rosaMexicano,
                      label: Text(
                        '${h.socio.nombre} (T#${h.tabla.numeroTabla})',
                        style: TextStyle(
                          color: selected ? Colors.white : Colors.black87,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onSelected: (_) {
                        _cancelarAutoReanudacion();
                        setState(() => _indiceGanadorSeleccionado = idx);
                      },
                    );
                  },
                ),
              ),

            // Detalle del ganador y tabla 4x4 marcada
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.amarilloCempasuchil.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: AppTheme.amarilloCempasuchil, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppTheme.rosaMexicano,
                            child: Text(
                              actual.socio.nombre.isNotEmpty
                                  ? actual.socio.nombre[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  actual.socio.nombre,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '${actual.regla.nombre} • ${actual.tabla.etiqueta}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.verdeBandera,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Patron4x4Preview(
                            celdasActivas: actual.celdasGanadoras.toSet(),
                            colorActivo: AppTheme.rosaMexicano,
                            size: 52,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 4,
                      children: const [
                        _LeyendaCelda(
                          color: AppTheme.doradoPremio,
                          texto: 'Patrón ganador',
                        ),
                        _LeyendaCelda(
                          color: AppTheme.verdeBandera,
                          texto: 'Ya salió',
                        ),
                        _LeyendaCelda(
                          color: Colors.black54,
                          texto: 'No requerida',
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 330),
                      child: AspectRatio(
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
                            final cartaNum = actual.tabla.casillas[idx];
                            final carta = CartasCatalogo.obtenerPorNumero(cartaNum);
                            final esGanadora =
                                actual.celdasGanadoras.contains(idx);
                            final estaMarcada =
                                widget.cartasCantadas.contains(cartaNum);
                            final posSalida = widget.posicionesCartas?[cartaNum];

                            return Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: esGanadora
                                      ? AppTheme.doradoPremio
                                      : (estaMarcada
                                          ? AppTheme.verdeBandera
                                          : Colors.grey.shade400),
                                  width: esGanadora ? 3.5 : 1.2,
                                ),
                                boxShadow: esGanadora
                                    ? [
                                        BoxShadow(
                                          color: AppTheme.doradoPremio
                                              .withValues(alpha: 0.85),
                                          blurRadius: 10,
                                          spreadRadius: 1,
                                        ),
                                        BoxShadow(
                                          color: AppTheme.rosaMexicano
                                              .withValues(alpha: 0.45),
                                          blurRadius: 6,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  border: esGanadora
                                      ? Border.all(color: Colors.white, width: 1.5)
                                      : null,
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(5),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.asset(
                                        carta.assetImagen,
                                        fit: BoxFit.cover,
                                      ),
                                      if (!esGanadora)
                                        Container(
                                          color: Colors.black.withValues(
                                            alpha: estaMarcada ? 0.50 : 0.68,
                                          ),
                                        ),
                                      if (esGanadora) ...[
                                        Positioned(
                                          top: 3,
                                          left: 3,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 4, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: Colors.black
                                                  .withValues(alpha: 0.85),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              border: Border.all(
                                                color: AppTheme.doradoPremio,
                                                width: 0.8,
                                              ),
                                            ),
                                            child: Text(
                                              posSalida != null
                                                  ? 'Pos #$posSalida'
                                                  : '#${carta.numero}',
                                              style: const TextStyle(
                                                color: AppTheme.doradoPremio,
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Center(
                                          child: Container(
                                            width: 32,
                                            height: 32,
                                            decoration: BoxDecoration(
                                              color: AppTheme.rosaMexicano,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: AppTheme.doradoPremio,
                                                width: 2.5,
                                              ),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Colors.black54,
                                                  blurRadius: 6,
                                                ),
                                              ],
                                            ),
                                            child: const Icon(
                                              Icons.check_rounded,
                                              color: Colors.white,
                                              size: 20,
                                            ),
                                          )
                                              .animate(
                                                onPlay: (c) =>
                                                    c.repeat(reverse: true),
                                              )
                                              .scale(
                                                begin: const Offset(0.94, 0.94),
                                                end: const Offset(1.08, 1.08),
                                                duration: 650.ms,
                                              ),
                                        ),
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom: 0,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 3, vertical: 2),
                                            color: AppTheme.doradoPremio,
                                            child: Text(
                                              carta.nombre,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                color: Colors.black,
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ] else if (estaMarcada) ...[
                                        Positioned(
                                          top: 3,
                                          right: 3,
                                          child: Container(
                                            width: 18,
                                            height: 18,
                                            decoration: const BoxDecoration(
                                              color: AppTheme.verdeBandera,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.check,
                                              color: Colors.white,
                                              size: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Botones de acción explícita
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: finaliza
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.verdeBandera,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.replay, color: Colors.white),
                          label: const Text(
                            'SIGUIENTE PARTIDA (BARAJAR NUEVO)',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                          onPressed: () => Navigator.pop(
                              context, AccionPostGanador.siguientePartida),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.rosaMexicano,
                            side: const BorderSide(color: AppTheme.rosaMexicano),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: const Icon(Icons.picture_as_pdf),
                          label: const Text(
                            'FINALIZAR SESIÓN DE LOTERÍA Y GENERAR PDF',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          onPressed: () => Navigator.pop(
                              context, AccionPostGanador.finalizarSesion),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.verdeBandera,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.play_arrow, color: Colors.white),
                          label: Text(
                            _segundosRestantes != null
                                ? 'CONFIRMAR Y CONTINUAR (${_segundosRestantes}s)'
                                : 'CONFIRMAR Y CONTINUAR PARTIDA',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                          onPressed: () {
                            _cancelarAutoReanudacion();
                            Navigator.pop(
                                context, AccionPostGanador.continuarPartida);
                          },
                        ),
                        if (_segundosRestantes != null)
                          TextButton(
                            onPressed: _cancelarAutoReanudacion,
                            child: const Text('Mantener en pausa'),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeyendaCelda extends StatelessWidget {
  final Color color;
  final String texto;

  const _LeyendaCelda({
    required this.color,
    required this.texto,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          texto,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
