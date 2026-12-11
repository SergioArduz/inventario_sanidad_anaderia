import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/modelos_ganaderos.dart';
import '../animales/animales_view_model.dart';
import 'active_recall_providers.dart';
import 'tarjetas_protocolo.dart';

enum ModoRecall { protocolos, miHato }

enum FaseRecall {
  inicio,
  cargando,
  pregunta,
  revelada,
  evaluada,
  resumen,
  error,
}

enum ResultadoRecall { olvidado, bien, facil }

sealed class EventoRecall {
  const EventoRecall();
}

class IniciarSesion extends EventoRecall {
  const IniciarSesion(this.modo);
  final ModoRecall modo;
}

class SeleccionarRespuesta extends EventoRecall {
  const SeleccionarRespuesta(this.respuesta);
  final String respuesta;
}

class EscribirRespuesta extends EventoRecall {
  const EscribirRespuesta(this.respuesta);
  final String respuesta;
}

class RevelarRespuesta extends EventoRecall {
  const RevelarRespuesta();
}

class Autoevaluar extends EventoRecall {
  const Autoevaluar(this.resultado);
  final ResultadoRecall resultado;
}

class SiguienteTarjeta extends EventoRecall {
  const SiguienteTarjeta();
}

class TerminarSesion extends EventoRecall {
  const TerminarSesion();
}

class VolverInicioRecall extends EventoRecall {
  const VolverInicioRecall();
}

const _sinCambio = Object();

class EstadoRecall {
  EstadoRecall({
    this.fase = FaseRecall.inicio,
    this.modo,
    this.pregunta,
    this.categoria,
    List<String> opciones = const [],
    this.respuestaUsuario = '',
    this.respuestaCorrecta,
    this.fuente,
    this.resultado,
    Map<String, Map<ResultadoRecall, int>> resumen = const {},
    List<String> avisos = const [],
    this.error,
    this.respondidas = 0,
  }) : opciones = List.unmodifiable(opciones),
       avisos = List.unmodifiable(avisos),
       resumen = Map.unmodifiable(
         resumen.map(
           (k, v) => MapEntry(k, Map<ResultadoRecall, int>.unmodifiable(v)),
         ),
       );
  final FaseRecall fase;
  final ModoRecall? modo;
  final String? pregunta, categoria, respuestaCorrecta, fuente, error;
  final List<String> opciones, avisos;
  final String respuestaUsuario;
  final ResultadoRecall? resultado;
  final Map<String, Map<ResultadoRecall, int>> resumen;
  final int respondidas;
  EstadoRecall copyWith({
    FaseRecall? fase,
    ModoRecall? modo,
    Object? pregunta = _sinCambio,
    Object? categoria = _sinCambio,
    List<String>? opciones,
    String? respuestaUsuario,
    Object? respuestaCorrecta = _sinCambio,
    Object? fuente = _sinCambio,
    Object? resultado = _sinCambio,
    Map<String, Map<ResultadoRecall, int>>? resumen,
    List<String>? avisos,
    Object? error = _sinCambio,
    int? respondidas,
  }) => EstadoRecall(
    fase: fase ?? this.fase,
    modo: modo ?? this.modo,
    pregunta: identical(pregunta, _sinCambio)
        ? this.pregunta
        : pregunta as String?,
    categoria: identical(categoria, _sinCambio)
        ? this.categoria
        : categoria as String?,
    opciones: opciones ?? this.opciones,
    respuestaUsuario: respuestaUsuario ?? this.respuestaUsuario,
    respuestaCorrecta: identical(respuestaCorrecta, _sinCambio)
        ? this.respuestaCorrecta
        : respuestaCorrecta as String?,
    fuente: identical(fuente, _sinCambio) ? this.fuente : fuente as String?,
    resultado: identical(resultado, _sinCambio)
        ? this.resultado
        : resultado as ResultadoRecall?,
    resumen: resumen ?? this.resumen,
    avisos: avisos ?? this.avisos,
    error: identical(error, _sinCambio) ? this.error : error as String?,
    respondidas: respondidas ?? this.respondidas,
  );
}

final activeRecallProvider =
    NotifierProvider<ActiveRecallViewModel, EstadoRecall>(
      ActiveRecallViewModel.new,
    );

class ActiveRecallViewModel extends Notifier<EstadoRecall> {
  final _azar = Random();
  final List<TarjetaFuente> _pendientes = [];
  TarjetaFuente? _actual;
  String? _correcta;
  int _revision = 0;
  @override
  EstadoRecall build() => EstadoRecall();

  Future<void> onEvent(EventoRecall evento) async {
    switch (evento) {
      case IniciarSesion(:final modo):
        final revision = ++_revision;
        _pendientes.clear();
        _actual = null;
        _correcta = null;
        state = EstadoRecall(fase: FaseRecall.cargando, modo: modo);
        try {
          final avisos = <String>[];
          final tarjetas = modo == ModoRecall.protocolos
              ? tarjetasProtocolo
              : await _tarjetasDelHato(avisos);
          if (!ref.mounted || revision != _revision) return;
          _pendientes.addAll(tarjetas);
          state = state.copyWith(avisos: avisos);
          _avanzar();
        } catch (_) {
          if (ref.mounted && revision == _revision) {
            state = state.copyWith(
              fase: FaseRecall.error,
              error: 'No se pudo preparar el repaso. Inténtalo de nuevo.',
            );
          }
        }
      case SeleccionarRespuesta(:final respuesta):
        if (state.fase == FaseRecall.pregunta &&
            state.opciones.contains(respuesta)) {
          state = state.copyWith(respuestaUsuario: respuesta);
        }
      case EscribirRespuesta(:final respuesta):
        if (state.fase == FaseRecall.pregunta &&
            state.modo == ModoRecall.protocolos) {
          state = state.copyWith(respuestaUsuario: respuesta);
        }
      case RevelarRespuesta():
        if (state.fase == FaseRecall.pregunta &&
            state.respuestaUsuario.trim().isNotEmpty &&
            _correcta != null) {
          state = state.copyWith(
            fase: FaseRecall.revelada,
            respuestaCorrecta: _correcta,
            fuente: _actual!.fuente,
          );
        }
      case Autoevaluar(:final resultado):
        if (state.fase != FaseRecall.revelada || _actual == null) return;
        final resumen = {
          for (final e in state.resumen.entries) e.key: {...e.value},
        };
        final categoria = _actual!.categoria;
        final cuenta = resumen.putIfAbsent(
          categoria,
          () => <ResultadoRecall, int>{},
        );
        cuenta[resultado] = (cuenta[resultado] ?? 0) + 1;
        if (resultado == ResultadoRecall.olvidado) _pendientes.add(_actual!);
        state = state.copyWith(
          fase: FaseRecall.evaluada,
          resultado: resultado,
          resumen: resumen,
          respondidas: state.respondidas + 1,
        );
      case SiguienteTarjeta():
        if (state.fase == FaseRecall.evaluada) _avanzar();
      case TerminarSesion():
        ++_revision;
        _pendientes.clear();
        _actual = null;
        _correcta = null;
        state = state.copyWith(
          fase: FaseRecall.resumen,
          pregunta: null,
          categoria: null,
          opciones: [],
          respuestaCorrecta: null,
          fuente: null,
          respuestaUsuario: '',
          resultado: null,
        );
      case VolverInicioRecall():
        ++_revision;
        _pendientes.clear();
        _actual = null;
        _correcta = null;
        state = EstadoRecall();
    }
  }

  void _avanzar() {
    if (_pendientes.isEmpty) {
      _actual = null;
      _correcta = null;
      state = state.copyWith(
        fase: FaseRecall.resumen,
        pregunta: null,
        categoria: null,
        opciones: [],
        respuestaCorrecta: null,
        fuente: null,
        respuestaUsuario: '',
        resultado: null,
      );
      return;
    }
    _actual = _pendientes.removeAt(0);
    _correcta = _actual!.respuesta;
    final opciones = [_correcta!, ..._actual!.distractores]..shuffle(_azar);
    state = state.copyWith(
      fase: FaseRecall.pregunta,
      pregunta: _actual!.pregunta,
      categoria: _actual!.categoria,
      opciones: opciones,
      respuestaUsuario: '',
      respuestaCorrecta: null,
      fuente: null,
      resultado: null,
    );
  }

  String _nombre(Animal a) =>
      '${(a.nombre?.trim().isNotEmpty ?? false) ? a.nombre!.trim() : 'Animal'} (${a.codigoInterno})';
  String _fecha(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year.toString().padLeft(4, '0')}';

  Future<List<TarjetaFuente>> _tarjetasDelHato(List<String> avisos) async {
    final ahora = ref.read(relojRecallProvider)();
    final animales = await ref
        .read(repositorioAnimalesProvider)
        .listar(soloActivos: true);
    final jornadas = await ref.read(jornadasRecallProvider).listar();
    final eventos = await ref.read(eventosRecallProvider).listar();
    final inicio = DateTime(
      ahora.year,
      ahora.month,
      ahora.day,
    ).subtract(const Duration(days: 6));
    final ordenos = await ref
        .read(ordenosRecallProvider)
        .listar(desde: inicio, hasta: ahora);
    final atenciones = <AtencionAnimal>[];
    for (final animal in animales) {
      atenciones.addAll(
        await ref
            .read(atencionesRecallProvider)
            .listarPorAnimal(animal.idAnimal),
      );
    }
    final porJornada = {for (final j in jornadas) j.idJornada: j};
    final tipos = jornadas
        .map((j) => j.tipoAtencion.trim())
        .where((s) => s.isNotEmpty)
        .toSet();
    final tarjetas = <TarjetaFuente>[];
    for (final animal in animales) {
      final pendientes = atenciones
          .where(
            (a) =>
                a.idAnimal == animal.idAnimal &&
                (a.estadoAtencion.trim().toLowerCase() == 'pendiente' ||
                    (a.fechaProximaIndicada != null &&
                        a.fechaProximaIndicada!.isAfter(ahora))) &&
                porJornada[a.idJornada] != null,
          )
          .toList();
      final tiposPendientes = pendientes
          .map((a) => porJornada[a.idJornada]!.tipoAtencion.trim())
          .where((s) => s.isNotEmpty)
          .toSet();
      if (tiposPendientes.length != 1) continue;
      final correcta = tiposPendientes.single;
      final otras = tipos.difference(tiposPendientes).toList();
      if (otras.isEmpty) continue;
      tarjetas.add(
        TarjetaFuente(
          id: 'atencion-${animal.idAnimal}',
          categoria: 'Sanidad',
          pregunta:
              '¿Qué atención sanitaria pendiente o próxima está registrada para ${_nombre(animal)}?',
          respuesta: correcta,
          distractores: otras.take(3).toList(),
          fuente: 'Atenciones y jornadas registradas en el dispositivo',
        ),
      );
    }
    if (!tarjetas.any((t) => t.categoria == 'Sanidad')) {
      avisos.add(
        'Registra atenciones pendientes y otro tipo de atención para activar este repaso.',
      );
    }
    for (final animal in animales) {
      final candidatos =
          eventos.where((e) => e.idHembra == animal.idAnimal).toList()
            ..sort((a, b) => b.fechaEvento.compareTo(a.fechaEvento));
      if (candidatos.isEmpty ||
          candidatos.first.fechaProbableParto == null ||
          candidatos.first.tipoEvento.trim().toLowerCase() == 'parto') {
        continue;
      }
      final f = candidatos.first.fechaProbableParto!;
      tarjetas.add(
        TarjetaFuente(
          id: 'parto-${animal.idAnimal}',
          categoria: 'Reproducción',
          pregunta:
              '¿Cuál es la fecha estimada de parto de ${_nombre(animal)}?',
          respuesta: '${_fecha(f)} (estimada)',
          distractores: [
            for (final dias in [-7, 7, 14])
              '${_fecha(f.add(Duration(days: dias)))} (estimada)',
          ],
          fuente: 'Fecha probable del último evento reproductivo registrado; es una estimación',
        ),
      );
    }
    if (!tarjetas.any((t) => t.categoria == 'Reproducción')) {
      avisos.add(
        'Registra una fecha probable de parto para activar este repaso.',
      );
    }
    final ids = {for (final a in animales) a.idAnimal: a};
    final totales = <String, double>{};
    for (final o in ordenos) {
      final a = ids[o.idVaca];
      if (a == null ||
          a.sexo.trim().toLowerCase() != 'hembra' ||
          a.categoria.trim().toLowerCase() != 'vaca') {
        continue;
      }
      totales[o.idVaca] = (totales[o.idVaca] ?? 0) + o.litros;
    }
    final ranking = totales.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (ranking.length >= 2 && ranking[0].value > ranking[1].value) {
      final opciones = ranking
          .take(4)
          .map((e) => _nombre(ids[e.key]!))
          .toList();
      tarjetas.add(
        TarjetaFuente(
          id: 'produccion',
          categoria: 'Producción',
          pregunta: '¿Cuál de estas vacas produjo más leche en los últimos 7 días, incluido hoy?',
          respuesta: opciones.first,
          distractores: opciones.skip(1).toList(),
          fuente: 'Suma de ordeños registrados en los últimos 7 días',
        ),
      );
    } else {
      avisos.add(
        'Registra ordeños de al menos dos vacas en los últimos 7 días; debe haber una mayor producción sin empate.',
      );
    }
    return tarjetas;
  }
}
