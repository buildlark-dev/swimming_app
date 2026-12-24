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
/// Toma su identificador —para saber de quién es el mes—, la longitud de su
/// piscina, que es el único dato del perfil que cambia el *contenido* del plan,
/// y los días de la semana en que entrena, que solo cambian sus *fechas*. Nada
/// más: no hay diagnóstico técnico, no hay lesiones, no hay historial. Un plan
/// derivado de una estructura que él firmó antes de que ella existiera **no
/// puede estar modelado sobre ella**, y lo honesto es no tener dónde ponerlo.
///
/// Que sus días entren no lo contradice: en qué días hay piscina no es un
/// juicio sobre cómo nada, es un hecho del calendario, y es exactamente lo que
/// la pantalla de estructura del entrenador ya le pregunta a él por escrito
/// —«qué días tiene piscina lo sabe usted»—. No preguntárselo a ella no la
/// protegía de nada: le fechaba el mes en días consecutivos (hallazgo 10).
///
/// **Los cuatro microciclos progresan, y el mes no tiene regla propia.** Hasta
/// la feature 014 se distinguían por sus fechas y por nada más, y este archivo
/// explicaba por qué: inventar aquí una progresión semanal sería escribir
/// metodología que el motor no tenía, justo lo que el principio IV prohíbe, y
/// el día que la metodología dijera cómo progresan cuatro microciclos de un
/// mesociclo, eso entraría en el motor y el mes lo heredaría sin tocar nada de
/// aquí.
///
/// Eso es lo que pasó. El entrenador dictó la regla el 2026-12-07 desde su
/// propio macrociclo, vive en `progresion_del_mesociclo.dart`, y lo único que
/// cambia aquí es que cada semana dice cuál es: el mes la hereda.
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
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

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

/// Cuántos días de la semana hacen falta para repartir [sesiones].
///
/// Uno por sesión hasta siete; de ahí en adelante, dobles. **No es una regla
/// nueva**: es la que la pantalla de estructura del entrenador ya aplicaba
/// —`_primerosDias` con `(sesionesPorSemana / 2).ceil()` cuando pasa de
/// siete—, y la que hace que Alto Rendimiento entrene diez sesiones en cinco
/// días y no en diez.
int diasQueHacenFalta(int sesiones) =>
    sesiones <= 7 ? sesiones : (sesiones / 2).ceil();

/// Las fechas de las sesiones de una semana, a partir de [empieza].
///
/// **Los días son los que ella dijo que entrena** (1 = lunes), y antes no se
/// le preguntaban: esta función repartía las sesiones en días *consecutivos*
/// desde el día en que eligió su mes. Una Precompetitivo que elegía un viernes
/// entrenaba viernes, sábado y domingo, y luego cuatro días de nada, cuatro
/// semanas seguidas. Lo encontró el recorrido de la PWA (hallazgo 10), y el
/// fallo no era solo que no preguntara: lo que repartía sola no es entrenable.
///
/// El mes **sigue empezando el día que ella dijo** y no el lunes siguiente
/// (FR-018). La ventana son los siete días contados desde [empieza], que
/// contiene cada día de la semana exactamente una vez, así que su primera
/// sesión cae en su primer día de entrenamiento a partir de hoy.
///
/// **Con más sesiones que días, dos en un día**, que es exactamente lo que
/// `ValidacionPeticion` contempla —«Alto Rendimiento hace dobles sesiones: no
/// necesita un día por sesión»—. El reparto es parejo y las que sobran caen en
/// los primeros días de su semana, porque el motor pone la sesión *i* en el
/// día *i* de la lista y la lista va en orden de calendario.
///
/// Sin ningún día marcado devuelve la lista vacía. Quien llama decide qué
/// hacer con eso, y [armarElMes] se niega antes de llegar aquí.
List<DateTime> diasDeLaSemana({
  required DateTime empieza,
  required int sesiones,
  required List<int> diasQueEntrena,
}) {
  if (sesiones <= 0) return const [];

  final suyos = diasQueEntrena.toSet();
  final dias = <DateTime>[
    for (var i = 0; i < 7; i++)
      if (suyos.contains(empieza.add(Duration(days: i)).weekday))
        empieza.add(Duration(days: i)),
  ];
  if (dias.isEmpty) return const [];

  final porDia = sesiones ~/ dias.length;
  final sobran = sesiones % dias.length;

  return [
    for (var i = 0; i < dias.length; i++)
      for (var n = 0; n < porDia + (i < sobran ? 1 : 0); n++) dias[i],
  ];
}

/// Arma el mes. Pura y total: ni reloj, ni azar, ni red.
ResultadoDelMes armarElMes({
  required EstructuraDeDemostracion estructura,
  required String nadadorId,
  required int longitudPiscina,
  required DateTime empieza,
  required List<int> diasQueEntrena,
  required Biblioteca biblioteca,
  required String versionMetodologia,
  IndiceTerminos? indice,
}) {
  // **Los días se comprueban antes de componer nada.** Repartir cuatro
  // sesiones en dos días marcados sería inventar dobles que la metodología
  // reserva a Alto Rendimiento, y repartir tres en cinco dejaría dos días
  // marcados vacíos sin decirlo. Las dos cosas son silenciosas, y el mes es
  // inmutable y uno por cuenta: no hay segunda oportunidad para arreglarlo.
  final suyos = diasQueEntrena.toSet();
  final hacenFalta = diasQueHacenFalta(estructura.diasPorSemana);
  if (suyos.length != hacenFalta || suyos.any((d) => d < 1 || d > 7)) {
    return NoSePudoArmar([
      Impedimento(
        tipo: TipoImpedimento.frecuenciaImposible,
        campo: 'diasQueEntrena',
        explicacion:
            '${estructura.categoria.nombre} hace '
            '${estructura.diasPorSemana} sesiones por semana, que caben en '
            '$hacenFalta días; vinieron ${suyos.length}.',
      ),
    ]);
  }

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
        diasQueEntrena: diasQueEntrena,
      ),
      // El único dato de ella que entra: su piscina.
      longitudPiscina: longitudPiscina,
      // **Qué semana del mes es esta** (feature 014). De aquí sale la
      // progresión: el volumen sube tres semanas y recorta en la cuarta, y el
      // techo de intensidad sube con ellas. El mes no tiene regla propia: la
      // hereda, que es lo que el comentario de arriba dejó previsto.
      semanaDelMesociclo: semana + 1,
      semanasDelMesociclo: microciclosDeUnMes,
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
