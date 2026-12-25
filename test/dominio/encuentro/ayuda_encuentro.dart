/// Los dobles de la 021, en un sitio para que las pruebas no se los inventen
/// cada una.
library;

import 'package:natacion_app/dominio/encuentro/encuentro.dart';
import 'package:natacion_app/dominio/encuentro/encuentros_gastados.dart';
import 'package:natacion_app/dominio/encuentro/plazas_de_encuentro.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/dominio/suscripcion/suscripcion.dart';

/// Un doble que apunta lo que le piden, para poder afirmar sobre el ORDEN.
class PlazasDeMentira implements PlazasDeEncuentro {
  PlazasDeMentira({this.dejaReservar = true});

  /// Qué contesta `reservar`. Falso es «alguien llegó primero».
  final bool dejaReservar;

  final List<String> loQueSePidio = [];

  @override
  Future<List<PlazaDeEncuentro>> lasQueHay(DateTime desde) async => const [];

  @override
  Future<void> ofrecer(PlazaDeEncuentro cual) async {
    loQueSePidio.add('ofrecer');
  }

  @override
  Future<bool> reservar({
    required String plazaId,
    required String nadadorId,
  }) async {
    // **Se anota CON QUIÉN**, no solo que se pidió: sin el identificador,
    // una prueba no puede distinguir la cuenta de la ficha, y esa confusión
    // dejó la reserva muerta hasta el recorrido del 2026-12-24.
    loQueSePidio.add('reservar:$nadadorId');
    return dejaReservar;
  }

  @override
  Future<void> soltar(String plazaId) async {
    loQueSePidio.add('soltar');
  }

  @override
  Future<void> retirar(String plazaId) async {
    loQueSePidio.add('retirar');
  }
}

class GastadosDeMentira implements EncuentrosGastados {
  GastadosDeMentira({this.yaGastados = 0});

  final int yaGastados;
  final List<String> loQueSePidio = [];

  @override
  Future<int> cuantosGastoEn(
    String nadadorId,
    DateTime desde,
    DateTime hasta,
  ) async {
    loQueSePidio.add('contar($desde..$hasta)');
    return yaGastados;
  }

  @override
  Future<void> anotarQueSeGasto({
    required String nadadorId,
    required String plazaId,
    required DateTime mes,
  }) async {
    // **De quién es el apunte, no solo cuándo.** La cuota es de la ficha y
    // la escritura de la plaza es de la cuenta: sin el identificador aquí,
    // una prueba no puede afirmar que cada cosa fue por su sitio.
    loQueSePidio.add('anotar($mes):$nadadorId');
  }

  @override
  Future<void> devolverElEncuentro({
    required String nadadorId,
    required String plazaId,
  }) async {
    loQueSePidio.add('devolver');
  }
}

/// Una plaza válida, para no repetir el enlace en cada prueba.
PlazaDeEncuentro unaPlaza({
  String id = 'p-1',
  DateTime? empiezaEn,
}) => PlazaDeEncuentro(
  id: id,
  empiezaEn: empiezaEn ?? DateTime(2026, 12, 30, 15),
  enlace: 'https://meet.google.com/abc-defg-hij',
);

/// Una suscripción de un nivel, corriendo.
Suscripcion unaSuscripcion(ClaveDeNivel nivel) => Suscripcion(
  nadadorId: 'u-ana',
  nivel: nivel,
  comienza: DateTime(2026, 12),
  termina: DateTime(2027, 12),
  ciclo: CicloDeCobro.mensual,
);
