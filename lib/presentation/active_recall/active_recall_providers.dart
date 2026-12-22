import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/repositorios/repositorio_atenciones_drift.dart';
import '../../data/local/repositorios/repositorio_eventos_reproductivos_drift.dart';
import '../../data/local/repositorios/repositorio_jornadas_drift.dart';
import '../../data/local/repositorios/repositorio_ordenos_drift.dart';
import '../../domain/repositorios/repositorio_atenciones.dart';
import '../../domain/repositorios/repositorio_eventos_reproductivos.dart';
import '../../domain/repositorios/repositorio_jornadas.dart';
import '../../domain/repositorios/repositorio_ordenos.dart';
import '../animales/animales_view_model.dart';

final atencionesRecallProvider = Provider<RepositorioAtenciones>(
  (ref) => RepositorioAtencionesDrift(ref.watch(baseDeDatosProvider)),
);
final jornadasRecallProvider = Provider<RepositorioJornadas>(
  (ref) => RepositorioJornadasDrift(ref.watch(baseDeDatosProvider)),
);
final eventosRecallProvider = Provider<RepositorioEventosReproductivos>(
  (ref) => RepositorioEventosReproductivosDrift(ref.watch(baseDeDatosProvider)),
);
final ordenosRecallProvider = Provider<RepositorioOrdenos>(
  (ref) => RepositorioOrdenosDrift(ref.watch(baseDeDatosProvider)),
);
final relojRecallProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
