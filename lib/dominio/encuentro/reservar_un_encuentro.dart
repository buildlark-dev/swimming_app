/// Reservar el encuentro del mes (021, US1).
///
/// **Tres puertas, en orden, y la primera negativa gana.** Es la disciplina que
/// `guardarElVideo` ya usa: negarse antes de hacer nada, y que el orden decida
/// qué se le dice.
///
/// El orden no es arbitrario. Decirle a una nadadora del nivel Básico que su mes
/// está gastado implicaría que tenía uno que gastar, y no lo tenía: lo suyo no
/// es una cuota agotada, es un nivel que no incluye encuentros. Por eso la
/// puerta del nivel va primero.
library;

import 'package:natacion_app/dominio/encuentro/encuentro.dart';
import 'package:natacion_app/dominio/encuentro/encuentros_gastados.dart';
import 'package:natacion_app/dominio/encuentro/plazas_de_encuentro.dart';
import 'package:natacion_app/dominio/suscripcion/cuota_del_mes.dart';
import 'package:natacion_app/dominio/suscripcion/suscripcion.dart';

/// Lo que puede pasar al intentar reservar. Sellado: añadir un caso obliga a
/// mirar cada sitio que decide qué enseñar.
sealed class ResultadoDeReservar {
  const ResultadoDeReservar();
}

/// Quedó reservada.
class SeReservoLaPlaza extends ResultadoDeReservar {
  const SeReservoLaPlaza(this.plazaId);
  final String plazaId;
}

/// Su nivel no incluye encuentros. **Habla del NIVEL, nunca de una cuota.**
class SuNivelNoIncluyeEncuentro extends ResultadoDeReservar {
  const SuNivelNoIncluyeEncuentro();
}

/// Ya gastó el encuentro de este mes.
class YaGastoElEncuentroDelMes extends ResultadoDeReservar {
  const YaGastoElEncuentroDelMes(this.proximoMes);
  final DateTime proximoMes;
}

/// Alguien llegó primero. **Ella sigue TENIENDO su encuentro**: lo que falta es
/// una plaza, y confundir esto con [YaGastoElEncuentroDelMes] miente en las dos
/// direcciones —una dice que a ella no le queda nada, la otra que a él no le
/// queda nada—.
class NoQuedaPlazaLibre extends ResultadoDeReservar {
  const NoQuedaPlazaLibre();
}

/// Su suscripción venció. Lo suyo sigue ahí, en solo lectura (I5).
class SuSuscripcionVencio extends ResultadoDeReservar {
  const SuSuscripcionVencio();
}

/// Falló algo técnico. **No se reservó nada.**
class NoSePudoReservar extends ResultadoDeReservar {
  const NoSePudoReservar();
}

/// Intenta reservar [plazaId] para [nadadorId].
///
/// La tercera puerta —si la plaza sigue libre— **la decide la regla de
/// Firestore y no este código**: comprobarlo aquí sería una carrera, porque
/// entre la lectura y la escritura cabe otra reserva. Lo que hace este código es
/// pedir la escritura y creer lo que la regla conteste.
Future<ResultadoDeReservar> reservarUnEncuentro({
  required String nadadorId,

  /// **El identificador de la CUENTA, y no es lo mismo que el de la ficha.**
  ///
  /// La cuota se cuenta por ficha —es de la nadadora— pero lo que se escribe
  /// en `reservadaPor` lo compara la regla con `request.auth.uid`. Mandar uno
  /// donde va el otro deja la reserva muerta sin decir nada, que es como estuvo
  /// hasta el recorrido del 2026-12-24.
  required String cuentaId,
  required String plazaId,
  required PlazaDeEncuentro plaza,
  required Suscripcion? suscripcion,
  required PlazasDeEncuentro plazas,
  required EncuentrosGastados gastados,
  required DateTime ahora,
}) async {
  // Puerta 1: el nivel incluye encuentros.
  if (suscripcion == null) {
    return const SuNivelNoIncluyeEncuentro();
  }
  if (!suscripcion.estaActiva(ahora)) {
    return const SuSuscripcionVencio();
  }
  final nivel = suscripcion.nivelEntregadoA(ahora);
  if (nivel.encuentrosAlMes <= 0) {
    return const SuNivelNoIncluyeEncuentro();
  }

  // Puerta 2: el mes está sin gastar. Se cuenta, no se supone.
  //
  // **La ventana es la del mes de la PLAZA**, no la del momento de reservar
  // (I20): reservar en noviembre para el 2 de diciembre mira diciembre.
  final mes = mesDelEncuentro(plaza);
  final finDelMes = DateTime(mes.year, mes.month + 1);
  final int yaGastados;
  try {
    yaGastados = await gastados.cuantosGastoEn(nadadorId, mes, finDelMes);
  } on Exception {
    return const NoSePudoReservar();
  }
  if (yaGastados >= nivel.encuentrosAlMes) {
    return YaGastoElEncuentroDelMes(
      comienzoDelProximoMes(suscripcion, ahora),
    );
  }

  // Puerta 3: la plaza sigue libre. **Lo decide la regla.**
  final bool quedoSostenida;
  try {
    quedoSostenida = await plazas.reservar(
      plazaId: plazaId,
      // **La CUENTA, no la ficha**: es con `request.auth.uid` con lo que la
      // regla compara `reservadaPor`. El apunte de abajo sí va por ficha,
      // porque la cuota es de la nadadora y no de su cuenta.
      nadadorId: cuentaId,
    );
  } on Exception {
    return const NoSePudoReservar();
  }
  if (!quedoSostenida) {
    return const NoQuedaPlazaLibre();
  }

  // El apunte que gasta el mes va DESPUÉS de que la plaza quede sostenida: al
  // revés le gastaría el encuentro a quien perdió la carrera.
  try {
    await gastados.anotarQueSeGasto(
      nadadorId: nadadorId,
      plazaId: plazaId,
      mes: mes,
    );
  } on Exception {
    return const NoSePudoReservar();
  }

  return SeReservoLaPlaza(plazaId);
}

/// Lo que pasa al soltar una plaza.
sealed class ResultadoDeSoltar {
  const ResultadoDeSoltar();
}

/// La soltó a tiempo: **la plaza queda libre y su encuentro sigue intacto**.
class SeSoltoYConservaElEncuentro extends ResultadoDeSoltar {
  const SeSoltoYConservaElEncuentro();
}

/// La soltó dentro del plazo: la plaza queda libre **y el mes se gastó**.
///
/// No es un castigo ni un juicio sobre ella: es que la media hora ya no se
/// puede reocupar, y el entrenador no tiene que opinar sobre por qué.
class SeSoltoYGastaElEncuentro extends ResultadoDeSoltar {
  const SeSoltoYGastaElEncuentro();
}

/// Falló algo técnico. No se soltó nada.
class NoSePudoSoltar extends ResultadoDeSoltar {
  const NoSePudoSoltar();
}

/// Suelta [plaza], gastando el encuentro solo si ya pasó el plazo.
///
/// El plazo sale de `horasParaSoltarSinGastar` en la fuente única, por
/// [PlazaDeEncuentro.sePuedeSoltarSinGastar]. **Ni este código ni ninguna
/// pantalla llevan el número.**
Future<ResultadoDeSoltar> soltarLaPlaza({
  required String nadadorId,
  required PlazaDeEncuentro plaza,
  required PlazasDeEncuentro plazas,
  required EncuentrosGastados gastados,
  required DateTime ahora,
}) async {
  final aTiempo = plaza.sePuedeSoltarSinGastar(ahora);
  try {
    await plazas.soltar(plaza.id);
  } on Exception {
    return const NoSePudoSoltar();
  }

  if (aTiempo) {
    // Soltó con antelación: se quita el apunte que gastaba el mes, porque no
    // llegó a recibir nada y la plaza vuelve a estar disponible de verdad.
    try {
      await gastados.devolverElEncuentro(
        nadadorId: nadadorId,
        plazaId: plaza.id,
      );
    } on Exception {
      return const NoSePudoSoltar();
    }
    return const SeSoltoYConservaElEncuentro();
  }

  // Pasado el plazo el apunte se queda donde está: la media hora se perdió.
  return const SeSoltoYGastaElEncuentro();
}
