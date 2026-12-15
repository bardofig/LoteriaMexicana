import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../core/app_theme.dart';
import '../../core/cartas_catalogo.dart';
import '../../controllers/club_controller.dart';
import '../../controllers/partida_controller.dart';
import '../../controllers/jornada_controller.dart';
import '../../domain/evaluador_ganadores_engine.dart';
import '../../models/carta_loteria_model.dart';
import '../../models/jugador_model.dart';
import '../../models/partida_model.dart';
import '../../services/cantador_tts_service.dart';
import '../../services/escucha_voz_service.dart';
import '../../services/pdf_report_service.dart';
import '../widgets/anuncio_ganador_modal.dart';
import '../widgets/carta_loteria_widget.dart';
import '../dialogs/registro_ganador_dialog.dart';
import '../widgets/verificacion_loteria_dialog.dart';
import '../widgets/verificador_cartas_sheet.dart';
import '../widgets/reporte_ganadores_dialog.dart';

/// Pantalla de juego en vivo ("Mesa de Cantado") para la Lotería Mexicana.
/// Equipada con detección automática en tiempo real, diseño responsive (móvil/tablet/TV)
/// y suite integral de gestos táctiles (Swipe, Tap, Long Press, Drag & Drop).
class PartidaScreen extends StatefulWidget {
  final PartidaController controller;
  final JornadaController jornadaController;
  final ClubController? clubController;
  final Future<void> Function()? onFinalizarSesionSolicitada;

  const PartidaScreen({
    super.key,
    required this.controller,
    required this.jornadaController,
    this.clubController,
    this.onFinalizarSesionSolicitada,
  });

  @override
  State<PartidaScreen> createState() => _PartidaScreenState();
}

class _PartidaScreenState extends State<PartidaScreen> with WidgetsBindingObserver {
  final ScrollController _scrollCarrusel = ScrollController();
  CartaLoteriaModel? _cartaInspeccionada;
  bool _estabaCantandoAntesDeMinimizar = false;
  String? _textoEscuchadoEnVivo;
  Timer? _timerTextoEscuchado;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    try {
      WakelockPlus.enable();
    } catch (_) {}
    widget.controller.addListener(_onPartidaUpdate);
    widget.controller.onGanadoresAutomaticosDetectados = _manejarGanadoresAutomaticos;
    _sincronizarMotorAutomatico();
    if (EscuchaVozService.instance.estaActivo) {
      _iniciarEscuchaVoz();
    }

    // Reanudar automáticamente si la partida ya estaba en curso (al volver a la pantalla)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.controller.cartasCantadas.isNotEmpty &&
          widget.controller.estado != EstadoPartida.finalizada &&
          widget.controller.estado != EstadoPartida.cantando) {
        widget.controller.reanudar();
      }
    });
  }

  void _sincronizarMotorAutomatico() {
    final clubCtrl = widget.clubController;
    if (clubCtrl == null) return;
    final sociosMap = {
      for (final j in widget.jornadaController.jugadores) j.id: j,
    };
    widget.controller.configurarMotorAutomatico(
      reglasActivas: clubCtrl.reglasActivas,
      tablasActivas: clubCtrl.tablasActivas,
      sociosPorId: sociosMap,
      autoReanudarSegundos: clubCtrl.club.autoReanudarSegundos,
    );
  }

  Future<void> _manejarGanadoresAutomaticos(
    ResultadoEvaluacionCarta resultado,
  ) async {
    if (!mounted) return;
    await widget.jornadaController.recargarDatosJornada();
    if (!mounted) return;

    final accion = await showDialog<AccionPostGanador>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AnuncioGanadorModal(
        resultado: resultado,
        cartasCantadas: widget.controller.cartasCantadas.toSet(),
        posicionesCartas: widget.controller.posicionesCartasCantadas,
        autoReanudarSegundos: widget.controller.autoReanudarSegundos,
      ),
    );

    if (!mounted) return;

    switch (accion) {
      case AccionPostGanador.continuarPartida:
        widget.controller.reanudar();
        break;
      case AccionPostGanador.siguientePartida:
        await _iniciarSiguientePartida();
        break;
      case AccionPostGanador.finalizarSesion:
        Navigator.of(context).pop();
        if (widget.onFinalizarSesionSolicitada != null) {
          await widget.onFinalizarSesionSolicitada!();
        }
        break;
      case null:
        break;
    }
  }

  Future<void> _iniciarSiguientePartida() async {
    final j = widget.jornadaController.jornadaActual;
    if (j == null) return;
    await widget.jornadaController.recargarDatosJornada();
    final nuevoNum = widget.jornadaController.partidas.length + 1;
    final nuevaCtrl = PartidaController(
      jornadaId: j.id,
      numeroPartida: nuevoNum,
      velocidadInicial: widget.clubController?.club.velocidadDefaultSegundos ??
          widget.controller.velocidadSegundos,
    );
    nuevaCtrl.setIncluirCopla(
      widget.clubController?.club.incluirCoplaDefault ??
          widget.controller.incluirCopla,
    );
    await nuevaCtrl.inicializarPartida();
    await widget.jornadaController.recargarDatosJornada();

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PartidaScreen(
          controller: nuevaCtrl,
          jornadaController: widget.jornadaController,
          clubController: widget.clubController,
          onFinalizarSesionSolicitada: widget.onFinalizarSesionSolicitada,
        ),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      // Al salir de la app o pasar a segundo plano: DETENER
      if (widget.controller.estado == EstadoPartida.cantando) {
        _estabaCantandoAntesDeMinimizar = true;
        widget.controller.pausar();
      }
    } else if (state == AppLifecycleState.resumed) {
      // Al volver a la pantalla de la partida: CONTINUAR DONDE IBA
      if (_estabaCantandoAntesDeMinimizar && mounted) {
        _estabaCantandoAntesDeMinimizar = false;
        widget.controller.reanudar();
      }
    }
  }

  void _onPartidaUpdate() {
    if (mounted) setState(() {});
  }

  void _iniciarEscuchaVoz() {
    final escucha = EscuchaVozService.instance;

    // Sincronizar participantes registrados para reconocimiento fonético
    escucha.actualizarJugadoresConocidos(
      widget.jornadaController.jugadores.map((j) => j.nombre).toList(),
    );

    escucha.onTextoEscuchado = (texto) {
      if (mounted) {
        setState(() {
          _textoEscuchadoEnVivo = texto;
        });
        _timerTextoEscuchado?.cancel();
        _timerTextoEscuchado = Timer(const Duration(seconds: 3), () {
          if (mounted) setState(() => _textoEscuchadoEnVivo = null);
        });
      }
    };

    escucha.onPremioDetectado = (premio, texto, jugadorSugeridoNombre, cartaSugerida) async {
      if (widget.controller.estado != EstadoPartida.finalizada) {
        final premioStr = _mapearPremioVoz(premio);

        // Si el premio ya fue ganado previamente en esta partida y no es acumulable:
        final ganadoresPrevios = widget.controller.ganadoresRegistrados
            .where((g) => g.tipoPremio == premioStr)
            .toList();

        if (ganadoresPrevios.isNotEmpty && premioStr != 'loteria') {
          final nombres = ganadoresPrevios.map((g) => g.nombreJugador).join(', ');
          await CantadorTtsService.instance.cantarAvisoPremio(
            "${_nombrePremioLegible(premioStr)} ya fue ganado por $nombres",
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('El premio ${_nombrePremioLegible(premioStr)} ya lo ganó $nombres.'),
                backgroundColor: Colors.orange,
                duration: const Duration(seconds: 3),
              ),
            );
          }
          return;
        }

        HapticFeedback.heavyImpact();
        await widget.controller.pausar();

        JugadorModel? sugerido;
        if (jugadorSugeridoNombre != null) {
          try {
            sugerido = widget.jornadaController.jugadores.firstWhere(
              (j) => j.nombre.toLowerCase().contains(jugadorSugeridoNombre.toLowerCase()),
            );
          } catch (_) {}
        }

        await _mostrarDialogoRegistroGanador(
          tipoPremioInicial: premioStr,
          jugadorSugerido: sugerido,
          cartaGanadoraSugerida: cartaSugerida,
        );
      }
    };

    escucha.onPausarPartidaDetectado = () async {
      if (widget.controller.estado == EstadoPartida.cantando) {
        HapticFeedback.mediumImpact();
        await widget.controller.pausar();
        await CantadorTtsService.instance.cantarPausaGeneral();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Partida pausada ("Pausa"). Di "Continuar partida" o toca para seguir.'),
              backgroundColor: AppTheme.amarilloCempasuchil,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    };

    escucha.onContinuarPartidaDetectado = () async {
      if (widget.controller.estado == EstadoPartida.pausada ||
          widget.controller.estado == EstadoPartida.intermedio) {
        HapticFeedback.mediumImpact();
        Navigator.of(context, rootNavigator: true).maybePop();
        await CantadorTtsService.instance.cantarContinuarPartida();
        widget.controller.reanudar();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Continuando partida!'),
              backgroundColor: AppTheme.verdeBandera,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else if (widget.controller.estado == EstadoPartida.noIniciada) {
        HapticFeedback.heavyImpact();
        widget.controller.comenzarPartida();
      }
    };

    escucha.onIniciarPartidaDetectado = () {
      if (widget.controller.estado == EstadoPartida.noIniciada) {
        HapticFeedback.heavyImpact();
        widget.controller.comenzarPartida();
      }
    };

    escucha.onSolicitarNuevaPartidaDetectado = () async {
      // Si la partida está en curso o pausada (no finalizada y ya tiene cartas o está iniciada):
      if (widget.controller.estado != EstadoPartida.finalizada &&
          (widget.controller.cartasCantadas.isNotEmpty ||
              widget.controller.estado == EstadoPartida.cantando ||
              widget.controller.estado == EstadoPartida.pausada)) {
        HapticFeedback.heavyImpact();
        await widget.controller.pausar();
        await CantadorTtsService.instance.cantarAvisoPremio("¿Deseas cancelar la partida actual para iniciar una nueva?");

        escucha.activarModoConfirmacion(onRespuesta: (confirmada) async {
          if (confirmada) {
            HapticFeedback.heavyImpact();
            Navigator.of(context, rootNavigator: true).maybePop();
            await widget.controller.reiniciarConNuevaPartida();
            await CantadorTtsService.instance.cantarAvisoPremio("Partida cancelada. ¡Iniciando nueva partida!");
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Partida anterior cancelada. ¡Nueva partida lista!'),
                  backgroundColor: AppTheme.verdeBandera,
                  duration: Duration(seconds: 3),
                ),
              );
            }
          } else {
            HapticFeedback.lightImpact();
            Navigator.of(context, rootNavigator: true).maybePop();
            await CantadorTtsService.instance.cantarContinuarPartida();
            widget.controller.reanudar();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Continuando con la partida actual.'),
                  backgroundColor: AppTheme.amarilloCempasuchil,
                  duration: Duration(seconds: 2),
                ),
              );
            }
          }
        });

        // Diálogo interactivo visual
        if (mounted) {
          showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.help_outline, color: AppTheme.rosaMexicano),
                  SizedBox(width: 8),
                  Text('¿Nueva Partida?'),
                ],
              ),
              content: const Text(
                '¿Deseas cancelar la partida actual para iniciar una nueva?\n\n(Puedes responder por voz diciendo "Sí" o "No", o tocar una opción)',
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    escucha.cancelarModoConfirmacion();
                    Navigator.of(ctx).pop();
                    CantadorTtsService.instance.cantarContinuarPartida();
                    widget.controller.reanudar();
                  },
                  child: const Text('No, Continuar Actual', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.rojoLindo),
                  onPressed: () async {
                    escucha.cancelarModoConfirmacion();
                    Navigator.of(ctx).pop();
                    await widget.controller.reiniciarConNuevaPartida();
                    await CantadorTtsService.instance.cantarAvisoPremio("Partida cancelada. ¡Iniciando nueva partida!");
                  },
                  child: const Text('Sí, Cancelar y Nueva', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          );
        }
      } else {
        await widget.controller.reiniciarConNuevaPartida();
      }
    };

    escucha.onFinalizarSesionDetectado = () {
      widget.jornadaController.solicitarFinalizarSesion();
    };

    escucha.onAunNoHayGanadorDetectado = () {
      if (widget.controller.estado == EstadoPartida.pausada) {
        Navigator.of(context, rootNavigator: true).maybePop();
        widget.controller.descartarFalsaAlarma();
      }
    };

    escucha.onConsultaPremiosPendientes = () {
      widget.controller.anunciarPremiosPendientes();
    };

    escucha.onSolicitarAgregarJugadorPorVoz = () async {
      HapticFeedback.mediumImpact();
      await widget.controller.pausar();
      await CantadorTtsService.instance.preguntarNombreNuevoJugador();
      escucha.activarModoCapturaNombre();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Diga el nombre del nuevo participante...'),
            backgroundColor: AppTheme.azulAnil,
            duration: Duration(seconds: 4),
          ),
        );
      }
    };

    escucha.onNombreJugadorDictado = (nombre) async {
      HapticFeedback.heavyImpact();
      await widget.jornadaController.registrarJugador(nombre: nombre);
      escucha.actualizarJugadoresConocidos(
        widget.jornadaController.jugadores.map((j) => j.nombre).toList(),
      );
      await CantadorTtsService.instance.confirmarJugadorAgregado(nombre);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Jugador "$nombre" agregado por voz.'),
            backgroundColor: AppTheme.verdeBandera,
          ),
        );
      }
    };

    escucha.iniciarEscuchaContinua().then((_) {
      if (mounted) setState(() {});
    });
  }

  String _mapearPremioVoz(TipoPremioVoz tipo) {
    switch (tipo) {
      case TipoPremioVoz.centro:
        return 'centro';
      case TipoPremioVoz.cuatroEsquinas:
        return 'cuatro_esquinas';
      case TipoPremioVoz.siete:
        return 'siete';
      case TipoPremioVoz.loteria:
        return 'loteria';
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.onGanadoresAutomaticosDetectados = null;
    if (widget.controller.estado == EstadoPartida.cantando) {
      widget.controller.pausar();
    }
    CantadorTtsService.instance.detener();
    widget.controller.removeListener(_onPartidaUpdate);
    _scrollCarrusel.dispose();
    EscuchaVozService.instance.detenerEscucha();
    super.dispose();
  }

  Future<void> _mostrarDialogoRegistroGanador({
    String tipoPremioInicial = 'siete',
    JugadorModel? jugadorSugerido,
    CartaLoteriaModel? cartaGanadoraSugerida,
  }) async {
    final cartaInicial = cartaGanadoraSugerida ?? widget.controller.cartaActual;

    // Si tenemos una propuesta identificada, proponerla por voz; si no, preguntar abiertamente
    if (jugadorSugerido != null) {
      await CantadorTtsService.instance.proponerGanadorPorVoz(
        jugadorSugerido.nombre,
        _nombrePremioLegible(tipoPremioInicial),
      );
    } else {
      await CantadorTtsService.instance.preguntarQuienGano(_nombrePremioLegible(tipoPremioInicial));
    }

    final resultado = await showDialog<RegistroGanadoresResultado>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => RegistroGanadorDialog(
        tipoPremioInicial: tipoPremioInicial,
        jugadoresDisponibles: widget.jornadaController.jugadores,
        jugadorSugerido: jugadorSugerido,
        cartaGanadoraInicial: cartaInicial,
        cartasCantadasNumeros: widget.controller.cartasCantadas,
        onCrearJugadorNuevo: (nombre) async {
          final nuevo = await widget.jornadaController.registrarJugador(nombre: nombre);
          EscuchaVozService.instance.actualizarJugadoresConocidos(
            widget.jornadaController.jugadores.map((j) => j.nombre).toList(),
          );
          return nuevo;
        },
      ),
    );

    if (resultado != null) {
      if (resultado.tipoPremio == 'loteria') {
        // 1. Mostrar PRIMERO el reporte de verificación con cartas sin cantar
        final nombresJugadores = resultado.ganadores.map((g) => g.nombre).join(', ');
        final bool? loteriaAceptada = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => VerificacionLoteriaDialog(
            aspirantes: resultado.ganadores,
            cartaGanadora: resultado.cartaGanadora,
            cartasCantadas: widget.controller.cartasCantadas
                .map((n) => CartasCatalogo.obtenerPorNumero(n))
                .toList(),
            cartasSinCantar: widget.controller.cartasSinCantar,
            numeroPartida: widget.controller.numeroPartida,
          ),
        );

        if (loteriaAceptada != true) {
          // El usuario NO aceptó (falsa alarma / error en tabla).
          // El jugador que cantó lotería no gana y la partida continúa donde se quedó.
          await widget.controller.descartarFalsaAlarma(tipoPremio: 'la Lotería');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Lotería de $nombresJugadores rechazada. Se reanuda la partida.'),
                duration: const Duration(seconds: 3),
                backgroundColor: AppTheme.amarilloCempasuchil,
              ),
            );
            widget.controller.reanudar();
          }
          return;
        }

        // Si SÍ fue aceptada: se registran los ganadores oficiales de Lotería
        for (final ganador in resultado.ganadores) {
          await widget.controller.registrarGanador(
            tipoPremio: resultado.tipoPremio,
            jugadorId: ganador.id,
            nombreJugador: ganador.nombre,
            cartaGanadora: resultado.cartaGanadora,
          );
          await CantadorTtsService.instance.felicitarGanador(
            ganador.nombre,
            "la Lotería con ${resultado.cartaGanadora.nombre}",
          );
        }
        await widget.controller.finalizarPartida();
        await widget.jornadaController.recargarDatosJornada();

        // 2. Y DESPUÉS se muestra automáticamente el Reporte Consolidado por Nombre con botón PDF
        if (mounted) {
          await _mostrarReporteGanadoresFinal();
        }
        return;
      }

      // Para los demás premios (centro, cuatro esquinas, siete)
      for (final ganador in resultado.ganadores) {
        await widget.controller.registrarGanador(
          tipoPremio: resultado.tipoPremio,
          jugadorId: ganador.id,
          nombreJugador: ganador.nombre,
          cartaGanadora: resultado.cartaGanadora,
        );
        // Felicitar al ganador por voz mencionando la carta ganadora
        await CantadorTtsService.instance.felicitarGanador(
          ganador.nombre,
          "${_nombrePremioLegible(resultado.tipoPremio)} con ${resultado.cartaGanadora.nombre}",
        );
      }
      await widget.jornadaController.recargarDatosJornada();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '¡${resultado.ganadores.length > 1 ? "Premios registrados coincidentes con" : "Premio registrado con"} #${resultado.cartaGanadora.numero} ${resultado.cartaGanadora.nombre}!',
            ),
            duration: const Duration(seconds: 3),
            backgroundColor: AppTheme.verdeBandera,
          ),
        );
        widget.controller.reanudar();
      }
    } else {
      await widget.controller.descartarFalsaAlarma(tipoPremio: _nombrePremioLegible(tipoPremioInicial));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Falsa alarma descartada. Continúa la partida.'),
            duration: Duration(seconds: 2),
            backgroundColor: AppTheme.amarilloCempasuchil,
          ),
        );
      }
    }
  }

  Future<void> _mostrarReporteGanadoresFinal() async {
    final c = widget.controller;
    final partidaModel = widget.jornadaController.partidas.firstWhere(
      (p) => p.id == c.partidaId,
      orElse: () => PartidaModel(
        id: c.partidaId ?? 'partida_${c.numeroPartida}',
        jornadaId: widget.jornadaController.jornadaActual?.id ?? 'jornada_activa',
        numeroPartida: c.numeroPartida,
        fechaInicio: DateTime.now(),
        fechaFin: DateTime.now(),
        velocidadSegundos: c.velocidadSegundos,
        estado: 'finalizada',
        cartasBarajadas: c.cartasCantadas,
        cartasCantadas: c.cartasCantadas,
        cartaActualIndex: c.cartasCantadas.length,
      ),
    );

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => ReporteGanadoresDialog(
        partida: partidaModel,
        premios: c.ganadoresRegistrados,
        cartasSinCantar: c.cartasSinCantar,
        onGenerarPdf: () async {
          await PdfReportService.imprimirReportePartida(
            partida: partidaModel,
            premios: c.ganadoresRegistrados,
          );
        },
        onCerrar: () {
          Navigator.of(ctx).pop();
          Navigator.of(context).maybePop();
        },
      ),
    );
  }

  String _nombrePremioLegible(String tipo) {
    switch (tipo) {
      case 'centro':
        return 'el Centro';
      case 'cuatro_esquinas':
        return 'las Cuatro Esquinas';
      case 'siete':
        return 'Siete';
      case 'loteria':
        return 'la Lotería';
      default:
        return 'el premio';
    }
  }

  void _mostrarModalPremiosPendientes() {
    HapticFeedback.lightImpact();
    widget.controller.anunciarPremiosPendientes();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final pendientes = widget.controller.premiosPendientes;
        final ganados = widget.controller.ganadoresRegistrados;

        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Premios de la Partida',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.rosaMexicano),
                  ),
                  IconButton(
                    icon: const Icon(Icons.volume_up, color: AppTheme.rosaMexicano),
                    onPressed: () => widget.controller.anunciarPremiosPendientes(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('En juego:', style: TextStyle(fontWeight: FontWeight.bold)),
              Wrap(
                spacing: 8,
                children: pendientes.map((p) {
                  return Chip(
                    backgroundColor: AppTheme.amarilloCempasuchil.withValues(alpha: 0.2),
                    label: Text(_nombrePremioLegible(p).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold)),
                    avatar: const Icon(Icons.hourglass_bottom, size: 16, color: Colors.amber),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              const Text('Ya cantados y ganados:', style: TextStyle(fontWeight: FontWeight.bold)),
              if (ganados.isEmpty)
                const Text('Aún no se ha ganado ningún premio.', style: TextStyle(color: Colors.grey))
              else
                ...ganados.map((g) {
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.check_circle, color: AppTheme.verdeBandera),
                    title: Text('${g.nombreJugador} - ${g.tipoPremio.toUpperCase()}'),
                    subtitle: Text('Carta: #${g.cartaCorteNumero} ${g.cartaCorteNombre}'),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _mostrarVerificadorCartas() async {
    HapticFeedback.lightImpact();
    final c = widget.controller;
    if (c.estado == EstadoPartida.cantando) {
      await c.pausar();
    }
    if (!mounted) return;
    await VerificadorCartasSheet.mostrar(
      context,
      cartasCantadas: c.cartasCantadas,
      numeroPartida: c.numeroPartida,
      onImprimirPdf: c.partidaId != null
          ? () async {
              await widget.jornadaController.recargarDatosJornada();
              final partidaModel = widget.jornadaController.partidas.firstWhere(
                (p) => p.id == c.partidaId,
              );
              await PdfReportService.imprimirReportePartida(
                partida: partidaModel,
                premios: c.ganadoresRegistrados,
              );
            }
          : null,
      onInspeccionarCarta: (carta) {
        setState(() => _cartaInspeccionada = carta);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final cartaMostrada = _cartaInspeccionada ?? c.cartaActual;
    final bool esPantallaCompleta = c.estado == EstadoPartida.cantando && _cartaInspeccionada == null;

    final Widget contenido = (esPantallaCompleta && cartaMostrada != null)
        ? _buildVistaInmersivaPantallaCompleta(c, cartaMostrada)
        : _buildVistaEstandar(c, cartaMostrada, esPantallaCompleta);

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (c.estado == EstadoPartida.cantando) {
          c.pausar();
        }
      },
      child: contenido,
    );
  }

  Widget _buildVistaEstandar(PartidaController c, CartaLoteriaModel? cartaMostrada, bool esPantallaCompleta) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Partida #${c.numeroPartida}'),
        actions: [
          IconButton(
            icon: Icon(
              EscuchaVozService.instance.estaActivo ? Icons.mic : Icons.mic_off,
              color: EscuchaVozService.instance.estaActivo ? AppTheme.verdeBandera : Colors.white60,
            ),
            tooltip: 'Control por voz opcional (toca para activar/desactivar)',
            onPressed: () async {
              HapticFeedback.lightImpact();
              if (EscuchaVozService.instance.estaActivo) {
                await EscuchaVozService.instance.detenerEscucha();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Micrófono desactivado (modo 100% offline).'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                  setState(() {});
                }
              } else {
                _iniciarEscuchaVoz();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Micrófono de voz activado.'),
                      duration: Duration(seconds: 2),
                      backgroundColor: AppTheme.verdeBandera,
                    ),
                  );
                  setState(() {});
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.fact_check),
            tooltip: 'Verificar cartas y posiciones',
            onPressed: _mostrarVerificadorCartas,
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Emitir PDF de la partida',
            onPressed: () async {
              if (c.partidaId != null) {
                final partidaModel = await widget.jornadaController.recargarDatosJornada().then((_) {
                  return widget.jornadaController.partidas.firstWhere((p) => p.id == c.partidaId);
                });
                PdfReportService.imprimirReportePartida(
                  partida: partidaModel,
                  premios: c.ganadoresRegistrados,
                );
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Barra superior de estado
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppTheme.rosaMexicano.withValues(alpha: 0.08),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: _mostrarVerificadorCartas,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Cartas: ${c.cartasCantadas.length} / 54',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.fact_check_outlined, size: 15, color: AppTheme.rosaMexicano),
                            ],
                          ),
                          if (c.tablasActivas.isNotEmpty)
                            Text(
                              'Vigilando ${c.tablasActivas.length} tablas activas',
                              style: const TextStyle(fontSize: 11, color: AppTheme.verdeBandera, fontWeight: FontWeight.w600),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: _colorEstado(c.estado), borderRadius: BorderRadius.circular(12)),
                    child: Text(_textoEstado(c.estado), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                  InkWell(
                    onTap: _mostrarModalPremiosPendientes,
                    child: Row(
                      children: [
                        const Icon(Icons.emoji_events, size: 16, color: AppTheme.doradoPremio),
                        const SizedBox(width: 4),
                        Text('Premios: ${c.ganadoresRegistrados.length} (Ver)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, decoration: TextDecoration.underline)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // MARCADOR EN VIVO DE PREMIOS (Muestra qué ya ganaron y qué queda)
            _buildMarcadorPremios(c, esInmersiva: false),

            // PILL FLOTANTE DE VOZ EN TIEMPO REAL
            if (_textoEscuchadoEnVivo != null)
              _buildPillTextoEscuchado(),

            // Pista visual o aviso de toque para pausar
            if (esPantallaCompleta)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 4),
                color: AppTheme.rosaMexicano.withValues(alpha: 0.12),
                child: const Center(
                  child: Text(
                    '¡CANTANDO! Toca la carta para Pausar y ver opciones',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.rosaMexicano),
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(vertical: 4),
                color: Colors.amber.shade50,
                child: const Center(
                  child: Text(
                    'Gestos: Toque = Pausa/Reanudar | Desliza ← Siguiente | Desliza → Repetir',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.brown),
                  ),
                ),
              ),

            // ÁREA CENTRAL: CARTA (PANTALLA COMPLETA O REDUCIDA)
            Expanded(
              child: DragTarget<CartaLoteriaModel>(
                onAcceptWithDetails: (details) {
                  HapticFeedback.mediumImpact();
                  setState(() {
                    _cartaInspeccionada = details.data;
                  });
                },
                builder: (context, candidateData, rejectedData) {
                  final isHovered = candidateData.isNotEmpty;

                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      if (_cartaInspeccionada != null) {
                        setState(() => _cartaInspeccionada = null);
                      } else {
                        if (c.estado == EstadoPartida.cantando) {
                          c.pausar();
                        } else if (c.estado == EstadoPartida.pausada) {
                          c.reanudar();
                        }
                      }
                    },
                    onLongPress: () {
                      HapticFeedback.heavyImpact();
                      c.pausar();
                      _mostrarDialogoRegistroGanador();
                    },
                    onHorizontalDragEnd: (details) {
                      final v = details.primaryVelocity ?? 0;
                      if (v < -200) {
                        HapticFeedback.lightImpact();
                        c.avanzarSiguienteCarta();
                      } else if (v > 200) {
                        HapticFeedback.lightImpact();
                        c.repetirUltimasCartas(cantidad: 1);
                      }
                    },
                    onVerticalDragEnd: (details) {
                      final v = details.primaryVelocity ?? 0;
                      if (v < -200) {
                        _mostrarModalPremiosPendientes();
                      } else if (v > 200) {
                        HapticFeedback.mediumImpact();
                        c.pausar(esIntermedio: true);
                      }
                    },
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: c.estado == EstadoPartida.noIniciada
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.style, size: 80, color: AppTheme.rosaMexicano),
                                  const SizedBox(height: 16),
                                  const Text('¡Baraja Lista y Mezclada!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 8),
                                  const Text('Presiona o di "¡Se va y se corre!" para arrancar', style: TextStyle(color: Colors.grey)),
                                  const SizedBox(height: 24),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.verdeBandera,
                                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                                    ),
                                    icon: const Icon(Icons.play_arrow, color: Colors.white, size: 28),
                                    label: const Text('¡SE VA Y SE CORRE!', style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
                                    onPressed: () => c.comenzarPartida(),
                                  ),
                                ],
                              )
                            : cartaMostrada != null
                                ? AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                    decoration: BoxDecoration(
                                      border: isHovered ? Border.all(color: AppTheme.amarilloCempasuchil, width: 4) : null,
                                      borderRadius: BorderRadius.circular(esPantallaCompleta ? 24 : 20),
                                    ),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: esPantallaCompleta ? 12 : 24,
                                      vertical: esPantallaCompleta ? 8 : 12,
                                    ),
                                    child: AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 280),
                                      child: CartaLoteriaWidget(
                                        key: ValueKey(cartaMostrada.numero),
                                        carta: cartaMostrada,
                                        width: 230,
                                        height: 340,
                                        mostrarCopla: true,
                                        esPantallaCompleta: false,
                                      ),
                                    ),
                                  )
                                : const CircularProgressIndicator(),
                      ),
                    ),
                  );
                },
              ),
            ),

            // DEMÁS OPCIONES: SE OCULTAN EN PANTALLA COMPLETA Y SE MUESTRAN AL PAUSAR O HABER GANADOR
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 300),
              crossFadeState: esPantallaCompleta ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              secondChild: const SizedBox.shrink(),
              firstChild: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // CARRUSEL CON DRAG AND DROP (Draggable Cards)
                  Container(
                    height: 105,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    color: Colors.grey.shade100,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Historial (Arrastra una carta al centro para inspeccionar):', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
                              if (_cartaInspeccionada != null)
                                TextButton(
                                  style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                                  onPressed: () => setState(() => _cartaInspeccionada = null),
                                  child: const Text('Ver Carta Actual', style: TextStyle(fontSize: 11, color: AppTheme.rosaMexicano)),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Expanded(
                          child: c.cartasCantadas.isEmpty
                              ? const Center(child: Text('Aún no han salido cartas', style: TextStyle(fontSize: 12, color: Colors.grey)))
                              : ListView.builder(
                                  controller: _scrollCarrusel,
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  itemCount: c.cartasCantadas.length,
                                  itemBuilder: (context, index) {
                                    final posicion = c.cartasCantadas.length - index;
                                    final numero = c.cartasCantadas[posicion - 1];
                                    final carta = CartasCatalogo.obtenerPorNumero(numero);

                                    return Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                                      child: Stack(
                                        children: [
                                          Draggable<CartaLoteriaModel>(
                                            data: carta,
                                            feedback: Material(
                                              color: Colors.transparent,
                                              child: Opacity(
                                                opacity: 0.85,
                                                child: CartaLoteriaWidget(carta: carta, width: 80, height: 115, esCartaPequena: true),
                                              ),
                                            ),
                                            childWhenDragging: Opacity(
                                              opacity: 0.4,
                                              child: CartaLoteriaWidget(carta: carta, width: 58, height: 80, esCartaPequena: true),
                                            ),
                                            child: CartaLoteriaWidget(carta: carta, width: 58, height: 80, esCartaPequena: true),
                                          ),
                                          Positioned(
                                            top: 2,
                                            left: 2,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                              decoration: BoxDecoration(
                                                color: Colors.black87,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                '#$posicion',
                                                style: const TextStyle(
                                                  color: AppTheme.amarilloCempasuchil,
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),

                  // CONTROLES INFERIORES: VELOCIDAD, REPETIR, PAUSA/REANUDAR, INTERMEDIO, PREMIO
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, -2)),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.speed, size: 18, color: AppTheme.rosaMexicano),
                            const SizedBox(width: 6),
                            Text(
                              '${c.velocidadSegundos.toStringAsFixed(1)}s',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                              icon: const Icon(Icons.remove_circle_outline),
                              color: AppTheme.rosaMexicano,
                              tooltip: 'Reducir 0.5s',
                              onPressed: c.velocidadSegundos > 0.5
                                  ? () {
                                      HapticFeedback.selectionClick();
                                      c.setVelocidad(c.velocidadSegundos - 0.5);
                                    }
                                  : null,
                            ),
                            Expanded(
                              child: Slider(
                                value: c.velocidadSegundos.clamp(0.5, 15.0),
                                min: 0.5,
                                max: 15.0,
                                divisions: 29,
                                activeColor: AppTheme.rosaMexicano,
                                label: '${c.velocidadSegundos.toStringAsFixed(1)}s',
                                onChanged: (val) => c.setVelocidad(val),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                              icon: const Icon(Icons.add_circle_outline),
                              color: AppTheme.rosaMexicano,
                              tooltip: 'Aumentar 0.5s',
                              onPressed: c.velocidadSegundos < 15.0
                                  ? () {
                                      HapticFeedback.selectionClick();
                                      c.setVelocidad(c.velocidadSegundos + 0.5);
                                    }
                                  : null,
                            ),
                          ],
                        ),
                        if (c.estado == EstadoPartida.finalizada) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.verdeBandera),
                                  icon: const Icon(Icons.replay, color: Colors.white),
                                  label: const Text('Siguiente Partida', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  onPressed: _iniciarSiguientePartida,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.rosaMexicano,
                                    side: const BorderSide(color: AppTheme.rosaMexicano),
                                  ),
                                  icon: const Icon(Icons.picture_as_pdf),
                                  label: const Text('Finalizar Sesión'),
                                  onPressed: () async {
                                    Navigator.of(context).pop();
                                    if (widget.onFinalizarSesionSolicitada != null) {
                                      await widget.onFinalizarSesionSolicitada!();
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ] else
                          Wrap(
                            alignment: WrapAlignment.spaceEvenly,
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(foregroundColor: AppTheme.azulAnil, side: const BorderSide(color: AppTheme.azulAnil)),
                                icon: const Icon(Icons.replay, size: 18),
                                label: const Text('Repetir'),
                                onPressed: c.cartasCantadas.isEmpty ? null : () => c.repetirUltimasCartas(cantidad: 1),
                              ),
                              if (c.estado == EstadoPartida.cantando)
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.amarilloCempasuchil),
                                  icon: const Icon(Icons.pause, color: Colors.black87),
                                  label: const Text('Pausar', style: TextStyle(color: Colors.black87)),
                                  onPressed: () => c.pausar(),
                                )
                              else if (c.estado == EstadoPartida.pausada || c.estado == EstadoPartida.intermedio)
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.verdeBandera),
                                  icon: const Icon(Icons.play_arrow, color: Colors.white),
                                  label: const Text('Reanudar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  onPressed: () => c.reanudar(),
                                ),
                              if (c.estado != EstadoPartida.cantando)
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(foregroundColor: AppTheme.verdeBandera, side: const BorderSide(color: AppTheme.verdeBandera)),
                                  icon: const Icon(Icons.skip_next, size: 18),
                                  label: const Text('Siguiente'),
                                  onPressed: () => c.avanzarManual(),
                                ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(foregroundColor: AppTheme.rosaMexicano, side: const BorderSide(color: AppTheme.rosaMexicano)),
                                icon: const Icon(Icons.fact_check, size: 18),
                                label: const Text('Verificar'),
                                onPressed: _mostrarVerificadorCartas,
                              ),
                              IconButton(
                                tooltip: 'Intermedio de Convivencia',
                                icon: const Icon(Icons.restaurant, color: Colors.orange),
                                onPressed: () => c.pausar(esIntermedio: true),
                              ),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.rosaMexicano),
                                icon: const Icon(Icons.emoji_events, color: Colors.white, size: 18),
                                label: const Text('¡Premio!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                onPressed: () {
                                  HapticFeedback.heavyImpact();
                                  c.pausar();
                                  _mostrarDialogoRegistroGanador();
                                },
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVistaInmersivaPantallaCompleta(PartidaController c, CartaLoteriaModel cartaMostrada) {
    return Scaffold(
      backgroundColor: const Color(0xFF14141E),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            c.pausar();
          },
          onLongPress: () {
            HapticFeedback.heavyImpact();
            c.pausar();
            _mostrarDialogoRegistroGanador();
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. CARTA GIGANTE CENTRADA (PROPORCIÓN DE LOTERÍA TRADICIONAL 0.65)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 22.0),
                  child: AspectRatio(
                    aspectRatio: 0.65,
                    child: Hero(
                      tag: 'carta_actual_${cartaMostrada.numero}',
                      child: CartaLoteriaWidget(
                        carta: cartaMostrada,
                        esPantallaCompleta: true,
                        mostrarCopla: false,
                      ),
                    ),
                  ),
                ),
              ),

              // 2. HUD SUPERIOR FLOTANTE
              Positioned(
                top: 14,
                left: 14,
                right: 14,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.70),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white24, width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.style, size: 16, color: AppTheme.amarilloCempasuchil),
                              const SizedBox(width: 6),
                              Text(
                                'Partida #${c.numeroPartida}  •  ${c.cartasCantadas.length} / 54',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.70),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white24, width: 1),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    EscuchaVozService.instance.estaActivo ? Icons.mic : Icons.mic_off,
                                    color: EscuchaVozService.instance.estaActivo ? AppTheme.verdeBandera : Colors.white54,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    EscuchaVozService.instance.estaActivo ? 'Mic ACTIVO' : 'MUTE',
                                    style: TextStyle(
                                      color: EscuchaVozService.instance.estaActivo ? AppTheme.verdeBandera : Colors.white54,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () {
                                HapticFeedback.mediumImpact();
                                c.pausar();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.90),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.pause, color: Colors.white, size: 16),
                                    SizedBox(width: 4),
                                    Text('Pausar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Marcador de premios en vivo en pantalla completa
                    _buildMarcadorPremios(c, esInmersiva: true),
                    if (_textoEscuchadoEnVivo != null)
                      _buildPillTextoEscuchado(),
                  ],
                ),
              ),

              // 3. PISTA INFERIOR FLOTANTE
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: const Text(
                      '¡CANTANDO!  •  Toca en cualquier parte para pausar y ver opciones',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Marcador interactivo y visual de premios obtenidos vs pendientes.
  Widget _buildMarcadorPremios(PartidaController c, {bool esInmersiva = false}) {
    final premiosLista = c.reglasActivas.isNotEmpty
        ? c.reglasActivas
            .map((r) => {'tipo': r.codigo, 'nombre': r.nombre, 'reglaId': r.id})
            .toList()
        : const [
            {'tipo': 'centro', 'nombre': 'Centro', 'reglaId': ''},
            {'tipo': 'cuatro_esquinas', 'nombre': '4 Esquinas', 'reglaId': ''},
            {'tipo': 'siete', 'nombre': 'Siete', 'reglaId': ''},
            {'tipo': 'loteria', 'nombre': 'Lotería', 'reglaId': ''},
          ];

    final chips = premiosLista.map((item) {
      final tipo = item['tipo']!;
      final nombre = item['nombre']!;
      final reglaId = item['reglaId']!;
      final ganadores = c.ganadoresRegistrados
          .where((g) =>
              (reglaId.isNotEmpty && g.reglaPremioId == reglaId) ||
              g.tipoPremio == tipo)
          .toList();
      final bool ganado = ganadores.isNotEmpty;

      if (ganado) {
        final nombres = ganadores.map((g) => g.nombreJugador).join(', ');
        return InkWell(
          onTap: _mostrarModalPremiosPendientes,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: esInmersiva
                  ? AppTheme.verdeBandera.withValues(alpha: 0.90)
                  : AppTheme.verdeBandera.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: esInmersiva ? Colors.white70 : AppTheme.verdeBandera,
                width: 1.2,
              ),
              boxShadow: esInmersiva
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      )
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.emoji_events,
                  size: 15,
                  color: AppTheme.amarilloCempasuchil,
                ),
                const SizedBox(width: 5),
                Text(
                  '$nombre: $nombres',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: esInmersiva ? Colors.white : AppTheme.verdeBandera,
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        return InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            c.pausar();
            _mostrarDialogoRegistroGanador(tipoPremioInicial: tipo);
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: esInmersiva
                  ? Colors.black.withValues(alpha: 0.65)
                  : Colors.amber.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: esInmersiva ? Colors.white24 : Colors.amber.shade300,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.hourglass_empty,
                  size: 13,
                  color: esInmersiva ? Colors.amberAccent : Colors.orange.shade800,
                ),
                const SizedBox(width: 4),
                Text(
                  '$nombre (En juego)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: esInmersiva ? Colors.white70 : Colors.brown.shade800,
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }).toList();

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: esInmersiva ? 6 : 12,
        vertical: 4,
      ),
      color: esInmersiva ? Colors.transparent : Colors.grey.shade50,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: chips
              .map((chip) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: chip,
                  ))
              .toList(),
        ),
      ),
    );
  }

  /// Pill flotante animado para retroalimentación en vivo de voz.
  Widget _buildPillTextoEscuchado() {
    if (_textoEscuchadoEnVivo == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B).withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.verdeBandera, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.mic, color: AppTheme.verdeBandera, size: 16),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '🎙️ Escuchado: "${_textoEscuchadoEnVivo!}"',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _colorEstado(EstadoPartida estado) {
    switch (estado) {
      case EstadoPartida.noIniciada:
        return Colors.blueGrey;
      case EstadoPartida.iniciando:
        return AppTheme.amarilloCempasuchil;
      case EstadoPartida.cantando:
        return AppTheme.verdeBandera;
      case EstadoPartida.pausada:
        return Colors.orange;
      case EstadoPartida.intermedio:
        return Colors.deepPurple;
      case EstadoPartida.finalizada:
        return AppTheme.rojoLindo;
    }
  }

  String _textoEstado(EstadoPartida estado) {
    switch (estado) {
      case EstadoPartida.noIniciada:
        return 'LISTA';
      case EstadoPartida.iniciando:
        return '¡SE VA!';
      case EstadoPartida.cantando:
        return 'CANTANDO';
      case EstadoPartida.pausada:
        return 'PAUSA';
      case EstadoPartida.intermedio:
        return 'INTERMEDIO';
      case EstadoPartida.finalizada:
        return 'FINALIZADA';
    }
  }
}
