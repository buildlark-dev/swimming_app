/// Cuál de sus planes manda hoy. **Una pregunta, una respuesta** (decisión D8).
///
/// Ella puede tener dos cosas a la vez: el mes de prueba que eligió cuando no
/// era de nadie, y el plan que su entrenador le publicó después de aceptarla.
/// FR-036 no pide solo que gane el del entrenador: pide que la respuesta sea
/// **idéntica en cada lectura**.
///
/// El historial del proyecto en eso no deja lugar a dudas: `alVolverLaRed` tuvo
/// prueba y ningún oyente durante siete features, `sinContestar` tuvo la regla
/// correcta y nadie la llamaba, y la feature 011 tuvo que inventar un cerrojo
/// sobre `hub.dart` para que no pasara una cuarta vez. Una función correcta que
/// una de cuatro pantallas se olvida de llamar es ese defecto exactamente.
///
/// Así que esto es una función pura, se llama desde **un solo sitio**
/// —`EstadoNadador`, que es lo que las cuatro pantallas leen— y
/// `la_demostracion_esta_cableada_test.dart` comprueba que nadie la
/// reimplemente por su cuenta.
///
/// ## Por qué no se llama `queTocaHoy`
///
/// Ese nombre está tomado, y por una pregunta distinta: `calculo/sesion_del_dia.dart`
/// resuelve **qué sesión** le toca dentro de un plan. Esta resuelve **qué
/// plan**. Las pantallas necesitan las dos, y dos funciones del mismo nombre no
/// se pueden importar juntas sin prefijo. La investigación D8 la nombró
/// `queTocaHoy`; el nombre cambió al escribirla, y el archivo conserva el que
/// la lista de tareas le dio.
///
/// ## El orden, y por qué es ese
///
/// 1. **El plan de él que cubre hoy.** FR-036: gana el suyo, que está hecho
///    para ella.
/// 2. **Su mes de prueba corriendo.** Si el de él no cubre hoy —terminó el mes
///    pasado, por ejemplo— y el suyo sí, lo que toca es el suyo.
/// 3. **El plan de él que no cubre hoy.** Sigue siendo su plan, y la pantalla
///    dice «no quedan sesiones por delante», que es verdad. Devolver [Nada]
///    aquí sería una regresión disfrazada de limpieza.
/// 4. **Su mes vencido.** Se lee, no se entrena (FR-029, FR-030).
/// 5. [Nada].
///
/// «Cubre hoy» es el tramo entre su primera y su última sesión **con fecha**,
/// y no «tiene una sesión hoy»: un día de descanso dentro del plan de él sigue
/// siendo un día de su plan. Si fuera lo otro, los días que él no programa nada
/// ella recibiría la sesión del mes de prueba, y tendría media semana de un
/// programa y media de otro.
library;

import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';

/// Qué plan manda hoy.
sealed class QueToca {
  const QueToca();

  /// El plan que hay que mirar, si hay uno.
  Plan? get plan => null;

  /// Su mes de prueba, si tiene uno —gane o no—.
  ///
  /// **Lo lleva incluso cuando manda el del entrenador** (FR-035): unirse a una
  /// comunidad no borra ni esconde su mes, así que la respuesta carga con él
  /// para que las pantallas lo puedan seguir ofreciendo a la lectura.
  MesDeDemostracion? get demostracion => null;
}

/// El plan de su entrenador. **Gana siempre que cubra hoy** (FR-036).
class ElDelEntrenador extends QueToca {
  // El mes va posicional y no con nombre porque los parámetros con nombre no
  // pueden ser privados en Dart, y el campo tiene que serlo: el getter
  // público `demostracion` ocuparía su nombre.
  const ElDelEntrenador(this._plan, [this._demostracion]);

  final Plan _plan;
  final MesDeDemostracion? _demostracion;

  @override
  Plan get plan => _plan;

  @override
  MesDeDemostracion? get demostracion => _demostracion;
}

/// Su mes de prueba, corriendo.
class ElDeDemostracion extends QueToca {
  const ElDeDemostracion(this._mes);

  final MesDeDemostracion _mes;

  @override
  Plan get plan => _mes.plan;

  @override
  MesDeDemostracion? get demostracion => _mes;
}

/// Su mes de prueba, ya acabado. **Se lee, no se entrena.**
///
/// Es su propio caso y no un `Nada`, porque son dos cosas distintas: aquí hay
/// un plan y hay lo que ella anotó, y FR-030 dice que lo siga viendo y lo pueda
/// exportar. Un `Nada` le borraría su propio pasado de la pantalla.
class ElDeDemostracionVencido extends QueToca {
  const ElDeDemostracionVencido(this._mes);

  final MesDeDemostracion _mes;

  @override
  Plan get plan => _mes.plan;

  @override
  MesDeDemostracion? get demostracion => _mes;
}

/// No tiene plan de ninguna clase.
class Nada extends QueToca {
  const Nada();
}

/// Qué plan manda en [hoy]. Pura, y toma el día como argumento.
QueToca quePlanToca({
  Plan? delEntrenador,
  MesDeDemostracion? demostracion,
  required DateTime hoy,
}) {
  final suMesCorre =
      demostracion != null &&
      !demostracion.haTerminado(hoy) &&
      !_soloElDia(hoy).isBefore(_soloElDia(demostracion.empieza));

  if (delEntrenador != null && _cubre(delEntrenador, hoy)) {
    return ElDelEntrenador(delEntrenador, demostracion);
  }

  if (suMesCorre) return ElDeDemostracion(demostracion);

  if (delEntrenador != null) {
    return ElDelEntrenador(delEntrenador, demostracion);
  }

  if (demostracion != null && demostracion.haTerminado(hoy)) {
    return ElDeDemostracionVencido(demostracion);
  }

  return const Nada();
}

/// Si [hoy] cae dentro del tramo del plan.
///
/// Del día de su primera sesión con fecha al de la última, los dos incluidos.
/// Las sesiones **sin fecha** no entran: no se puede decir que tocan hoy ni que
/// tocan mañana, y suponerlo sería inventar (regla R3 de la feature 003).
bool _cubre(Plan plan, DateTime hoy) {
  final fechas = [
    for (final sesion in plan.sesiones)
      if (sesion.fecha != null) _soloElDia(sesion.fecha!),
  ]..sort();

  if (fechas.isEmpty) return false;

  final dia = _soloElDia(hoy);
  return !dia.isBefore(fechas.first) && !dia.isAfter(fechas.last);
}

DateTime _soloElDia(DateTime fecha) =>
    DateTime(fecha.year, fecha.month, fecha.day);
