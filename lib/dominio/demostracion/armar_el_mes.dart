/// Armar el mes de demostración: estructura + su piscina + un día de inicio.
///
/// **Esto corre en el teléfono de ella, y no en el servidor** (decisión D1). No
/// es una preferencia de arquitectura: es lo único que cumple SC-007. Una menor
/// sin autorización de su acudiente tiene que poder entrenar sin que **ni un
/// campo** suyo salga del dispositivo, y un mes generado en el servidor sería un
/// mes escrito en el servidor.
///
/// Por eso aquí no hay Flutter, no hay Firebase y no hay reloj: `empieza` llega
/// como argumento para que una prueba pueda sujetar el día, y la función es
/// **pura y total**. Dos llamadas con los mismos argumentos dan el mismo mes
/// (FR-015, SC-004), que es lo que permite decirle que su mes no cambió solo.
///
/// ---
///
/// **Lo que esta función no sabe de ella, y es deliberado** (FR-013, SC-006).
/// Toma su identificador —para saber de quién es el mes— y la longitud de su
/// piscina, que es el único dato del perfil que cambia el plan. Nada más: no hay
/// diagnóstico técnico, no hay lesiones, no hay historial. Un plan derivado de
/// una estructura que él firmó antes de que ella existiera **no puede estar
/// modelado sobre ella**, y lo honesto es no tener dónde ponerlo.
///
/// **Los cuatro microciclos se distinguen por sus fechas y por nada más**, y eso
/// también es deliberado. El motor compone un microciclo a partir de la
/// estructura, y en la estructura no hay nada que varíe de una semana a otra:
/// inventar aquí una progresión semanal sería escribir metodología que el motor
/// no tiene, justo lo que el principio IV prohíbe. Si la metodología llega a
/// decir cómo progresan cuatro microciclos de un mesociclo, eso entra en el
/// motor y este mes lo hereda sin tocar nada de aquí.
library;

import 'package:natacion_app/dominio/auditoria/auditoria.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/biblioteca/indice_terminos.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';

/// Cuatro. Un mes son cuatro microciclos, porque la metodología cuenta en
/// microciclos y un mes del calendario no se divide en ellos (FR-017).
const int microciclosDeUnMes = diasDeUnMesDeDemostracion ~/ 7;

/// Lo que sale de armar el mes.
///
/// **Es un tipo sellado y no un `MesDeDemostracion` a secas** porque el motor
/// puede negarse, y devolver un mes a medias para no complicar la firma sería
/// precisamente lo que `Generador` evita validando antes de repartir. Que se
/// niegue debería ser imposible —`confirmarEstructura` comprueba la fase, la
/// frecuencia y la duración antes de guardar la estructura—, y si pasa, lo que
/// hay que enseñarle es por qué, no un mes vacío.
sealed class ResultadoDelMes {
  const ResultadoDelMes();
}

class MesArmado extends ResultadoDelMes {
  const MesArmado({
    required this.mes,
    this.supuestos = const <Supuesto>[],
    this.vaciosDeBiblioteca = const <VacioDeBiblioteca>[],
    this.avisos = const <String>[],
  });

  final MesDeDemostracion mes;

  /// Los supuestos que el motor declara, tal cual. Se guardan con el mes para
  /// que lo que ella lee diga de qué estimaciones depende.
  final List<Supuesto> supuestos;

  /// Lo que la Biblioteca no tenía. **No se rellena con nada aproximado.**
  final List<VacioDeBiblioteca> vaciosDeBiblioteca;

  final List<String> avisos;
}

class NoSePudoArmar extends ResultadoDelMes {
  const NoSePudoArmar(this.impedimentos);

  final List<Impedimento> impedimentos;
}

/// Los días de una semana de entrenamiento, a partir de [empieza].
///
/// Días consecutivos desde el que ella eligió: el mes empieza el día que dijo y
/// no el lunes siguiente (FR-018).
///
/// **Con más de siete sesiones por semana, dos por día**, que es exactamente lo
/// que `ValidacionPeticion` contempla —«Alto Rendimiento hace dobles sesiones:
/// no necesita un día por sesión»—. Diez sesiones salen en cinco días, dos y
/// dos, porque el motor pone la sesión *i* en el día *i* de la lista.
List<DateTime> diasDeLaSemana({
  required DateTime empieza,
  required int sesiones,
}) {
  if (sesiones <= 7) {
    return [for (var i = 0; i < sesiones; i++) empieza.add(Duration(days: i))];
  }

  final dias = <DateTime>[];
  for (var d = 0; dias.length < sesiones; d++) {
    final dia = empieza.add(Duration(days: d));
    dias.add(dia);
    if (dias.length < sesiones) dias.add(dia);
  }
  return dias;
}

/// Arma el mes. Pura y total: ni reloj, ni azar, ni red.
ResultadoDelMes armarElMes({
  required EstructuraDeDemostracion estructura,
  required String nadadorId,
  required int longitudPiscina,
  required DateTime empieza,
  required Biblioteca biblioteca,
  required String versionMetodologia,
  IndiceTerminos? indice,
}) {
  final motor = Generador(biblioteca: biblioteca, indice: indice);

  final microciclos = <Microciclo>[];
  final sesiones = <Sesion>[];
  final supuestos = <Supuesto>[];
  final vacios = <VacioDeBiblioteca>[];
  final avisos = <String>[];

  for (var semana = 0; semana < microciclosDeUnMes; semana++) {
    final arranca = empieza.add(Duration(days: 7 * semana));

    final peticion = PeticionGeneracion(
      // Todo de la estructura, que es lo que él firmó.
      categoria: estructura.categoria,
      estiloObjetivo: estructura.estiloObjetivo,
      pruebaObjetivo: estructura.pruebaObjetivo,
      faseAtr: estructura.faseAtr,
      componenteAcentuado: estructura.componenteAcentuado,
      duracionSesionMinutos: estructura.duracionSesionMinutos,
      diasDisponibles: diasDeLaSemana(
        empieza: arranca,
        sesiones: estructura.diasPorSemana,
      ),
      // El único dato de ella que entra: su piscina.
      longitudPiscina: longitudPiscina,
      // **Y nada más de ella.** Sin diagnóstico no se inventan errores
      // (sección 7 de la metodología), y sin lesiones no se simula criterio
      // clínico. Que no haya dónde ponerlos es lo que hace cierto el aviso de
      // que este plan es para su categoría y no para ella.
    );

    final resultado = motor.generar(peticion);

    switch (resultado) {
      case GeneracionImposible(impedimentos: final impedimentos):
        // **Nada a medias.** Si una semana no se puede componer, no hay mes:
        // entregarle tres semanas y un hueco sería peor que decirle que no se
        // pudo.
        return NoSePudoArmar(impedimentos);

      case MicrocicloGenerado(plan: final semanal):
        final id = 'mc-${semana + 1}';
        final suyo = semanal.microciclos.first;

        microciclos.add(
          Microciclo(
            id: id,
            // El nombre lo pone el motor a partir del componente acentuado:
            // la metodología exige nombrar por lo que se acentúa, no
            // «Semana 2».
            nombre: suyo.nombre,
            orden: semana + 1,
            objetivo: suyo.objetivo,
          ),
        );
        // **Numeradas aquí**, en el orden del mes y no de la semana: el
        // identificador de una sesión es lo que sus registros apuntan, y
        // dejarlo para quien la guarde significaba que entre elegir el mes y
        // volver a leerlo sus anotaciones no apuntaban a nada.
        for (final sesion in semanal.sesiones) {
          sesiones.add(
            sesion.copiarCon(
              id: idDeSesionDeDemostracion(sesiones.length),
              microcicloId: id,
            ),
          );
        }

        supuestos.addAll(resultado.supuestos);
        vacios.addAll(resultado.vaciosDeBiblioteca);
        avisos.addAll(resultado.avisos);
    }
  }

  final plan = Plan(
    // **El identificador del plan es el de ella**, y no es un atajo.
    //
    // Un mes de demostración no tiene documento en `planes/`: el plan vive
    // dentro del mes, en `mesesDeDemostracion/{nadadorId}`, cuyo
    // identificador es ella. Y sus registros tienen que llevar un `planId`
    // que alguien pueda encontrar: con este, el respaldo de la regla del día
    // de la sesión sabe dónde mirar y FR-023 se cumple por el camino que ya
    // existe, sin una colección nueva.
    //
    // Sin esto, el mes recién compuesto tendría `id: null` y el primer
    // registro que ella escribiera saldría con `planId: ''`.
    id: nadadorId,
    nombre: estructura.titulo,
    categoria: estructura.categoria,
    estiloObjetivo: estructura.estiloObjetivo,
    pruebaObjetivo: estructura.pruebaObjetivo,
    longitudPiscina: longitudPiscina,
    fechaInicio: empieza,
    fechaFin: sesiones.isEmpty ? null : sesiones.last.fecha,
    faseAtr: estructura.faseAtr,
    microciclos: microciclos,
    sesiones: sesiones,
    // **Nace publicado e inmutable**, y por eso «solo lectura al vencer» no es
    // un estado al que haya que llegar: es el único que tuvo (FR-029).
    estado: EstadoPlan.publicado,
    // `OrigenPlan` no se amplía (decisión D6). `origen` registra **cómo se
    // compuso** —automáticamente, igual que cualquier plan generado—, y que
    // esto sea una demostración es un hecho del envoltorio, no de la
    // composición. Un sexto valor obligaría a revisar cada `switch` sobre el
    // enum para contestar una pregunta que no es la que `origen` hace.
    origen: OrigenPlan.automatico,
    versionMetodologia: versionMetodologia,
  );

  // La misma instantánea de auditoría que guarda un plan firmado, en el mismo
  // formato (feature 001): qué criterios cumplía el día que nació.
  final revisado = Auditoria().evaluar(plan);

  return MesArmado(
    mes: MesDeDemostracion(
      nadadorId: nadadorId,
      estructuraId: estructura.id,
      estructuraVersion: estructura.version,
      confirmadaPor: estructura.confirmadaPor,
      componenteAcentuado: estructura.componenteAcentuado,
      empieza: empieza,
      plan: plan,
      longitudPiscina: longitudPiscina,
      versionMetodologia: versionMetodologia,
      auditoria: <String, dynamic>{
        'cumpleTodo': revisado.apruebaSinBloqueos,
        'criterios': {
          for (final criterio in revisado.criterios)
            criterio.id: criterio.cumple,
        },
      },
    ),
    supuestos: supuestos,
    vaciosDeBiblioteca: vacios,
    avisos: avisos,
  );
}
