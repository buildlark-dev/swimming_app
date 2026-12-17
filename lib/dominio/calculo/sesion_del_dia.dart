/// Qué sesión le toca hoy al nadador.
///
/// FR-002: se muestra la sesión que corresponde a la fecha actual y, cuando no
/// haya, **cuál es la siguiente y cuándo**. Nunca una pantalla vacía: decirle a
/// alguien que llegó a la piscina que no hay nada, sin más, es dejarlo sin saber
/// si descansa hoy o si algo falló.
library;

import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';

/// Lo que el nadador encuentra al abrir la app.
sealed class QueTocaHoy {
  const QueTocaHoy();
}

/// Hay sesión hoy.
class SesionDeHoy extends QueTocaHoy {
  const SesionDeHoy(this.sesion);

  final Sesion sesion;
}

/// Hoy no, pero la siguiente es esta.
class SinSesionHoy extends QueTocaHoy {
  const SinSesionHoy({required this.siguiente, required this.cuando});

  final Sesion siguiente;
  final DateTime cuando;

  /// Cuántos días faltan, contando desde hoy.
  int diasDesde(DateTime hoy) =>
      _soloFecha(cuando).difference(_soloFecha(hoy)).inDays;
}

/// El plan terminó, o no tiene sesiones con fecha.
class SinSesionesPorDelante extends QueTocaHoy {
  const SinSesionesPorDelante();
}

/// Resuelve qué le toca al nadador en [hoy], dentro de su plan.
///
/// **Es una puerta a [queTocaDeEstas], no una regla aparte.** Lo único que esta
/// decisión miraba del plan eran sus sesiones, así que la feature 026 la
/// ensanchó para contestar sobre el conjunto sobre el que ya trabajaba, sin
/// cambiar ni una de sus reglas. El `Análisis` del entrenador lee un macrociclo
/// entero con sus mesociclos aplanados, y necesitaba la misma respuesta sobre
/// esa lista; escribir una segunda regla para aquella pantalla habría sido el
/// defecto de la feature 009 otra vez, el que hacía que el Home dijera «Hoy no
/// hay sesión» un día que sí tenía.
///
/// **Y no vale limitarla al mesociclo de ahora**: en un hueco entre bloques la
/// próxima sesión vive en otro mesociclo, así que una regla con ese alcance
/// contestaría «no queda ninguna» sobre quien tiene veinte por delante.
QueTocaHoy queTocaHoy(Plan plan, DateTime hoy) =>
    queTocaDeEstas(plan.sesiones, hoy);

/// Qué toca en [hoy] de entre [sesiones], vengan del plan que vengan.
///
/// Las sesiones **sin fecha** no entran: no se puede decir que tocan hoy ni que
/// tocan mañana, y suponerlo sería inventar (regla R3).
QueTocaHoy queTocaDeEstas(List<Sesion> sesiones, DateTime hoy) {
  final conFecha = sesiones.where((s) => s.fecha != null).toList()
    ..sort((a, b) => a.fecha!.compareTo(b.fecha!));

  if (conFecha.isEmpty) return const SinSesionesPorDelante();

  final dia = _soloFecha(hoy);

  for (final sesion in conFecha) {
    if (_soloFecha(sesion.fecha!) == dia) return SesionDeHoy(sesion);
  }

  for (final sesion in conFecha) {
    if (_soloFecha(sesion.fecha!).isAfter(dia)) {
      return SinSesionHoy(siguiente: sesion, cuando: sesion.fecha!);
    }
  }

  return const SinSesionesPorDelante();
}

/// La siguiente sesión con fecha **posterior** a [hoy], si queda alguna.
///
/// **No es lo que contesta [queTocaHoy]**, y la diferencia es justo lo que
/// hacía falta: `queTocaHoy` dice qué le toca hoy, y cuando hoy *hay* sesión no
/// dice nada de la que viene. Lo encontró el hallazgo 8 del recorrido de la
/// PWA: en cuanto ella marca la de hoy, lo que necesita saber es cuándo es la
/// siguiente, y la pantalla no tenía por dónde preguntarlo.
///
/// Nula cuando no queda ninguna: el plan se acabó, o las que quedan no tienen
/// fecha y suponerles un día sería inventar (regla R3).
///
/// Como [queTocaHoy], es una puerta a la versión que trabaja sobre un conjunto.
Sesion? laSesionQueViene(Plan plan, DateTime hoy) =>
    laQueVieneDeEstas(plan.sesiones, hoy);

/// La siguiente de [sesiones] con fecha **posterior** a [hoy], si queda alguna.
Sesion? laQueVieneDeEstas(List<Sesion> sesiones, DateTime hoy) {
  final dia = _soloFecha(hoy);

  final porDelante =
      sesiones
          .where((s) => s.fecha != null && _soloFecha(s.fecha!).isAfter(dia))
          .toList()
        ..sort((a, b) => a.fecha!.compareTo(b.fecha!));

  return porDelante.isEmpty ? null : porDelante.first;
}

/// Descarta la hora: dos sesiones del mismo día son del mismo día aunque una
/// diga las 6:00 y otra las 18:00.
DateTime _soloFecha(DateTime fecha) =>
    DateTime(fecha.year, fecha.month, fecha.day);
