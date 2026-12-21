/// Lo que el entrenador necesita de un nadador, reunido para leerlo.
///
/// **Es el paso que faltaba.** La metodología cierra un bucle —diagnosticar,
/// modelar, programar, *controlar*, reajustar— y el producto tenía todos los
/// pasos menos el control: la nadadora contesta desde la feature 003 y sus
/// respuestas se escriben en el servidor desde entonces, y nadie se las leía
/// de vuelta. «Un registro que nadie lee no es control.»
///
/// Esta lectura **no se guarda**. Se arma al mirarla, como
/// `ProgresoEnElMacrociclo`: guardarla crearía una segunda copia de algo que
/// el servidor ya tiene, y se quedaría vieja en cuanto ella volviera a
/// contestar.
///
/// Tres cosas que esto **no** hace, cada una por su motivo:
///
/// 1. **No vuelve a calcular la adherencia.** La calcula
///    `ProgresoEnElMacrociclo` desde la feature 009 y aquí se lee. Un segundo
///    cálculo sería una segunda metodología por la puerta de atrás
///    (principio I), y el cerrojo está en
///    `test/dominio/analisis/la_adherencia_no_se_recalcula_test.dart`.
/// 2. **No junta la carga externa con la interna.** Cada sesión y su respuesta
///    viajan en un `RespuestaASesion`, que no tiene ningún miembro que mire a
///    las dos (principio VIII, decisión D8).
/// 3. **No se come un fallo.** Si los registros no se pueden leer, el fallo
///    sube. Una lectura vacía y una ilegible le dicen cosas opuestas a quien
///    está decidiendo qué programar, y convertir la segunda en la primera es
///    el defecto que la feature 009 entregó dos veces.
///
/// Dominio puro: ni Flutter ni Firebase (principio II).
library;

import 'package:natacion_app/dominio/analisis/peticion_de_feedback.dart';
import 'package:natacion_app/dominio/analisis/respuesta_a_sesion.dart';
import 'package:natacion_app/dominio/calculo/progreso_nadador.dart';
import 'package:natacion_app/dominio/calculo/sesion_del_dia.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/macrociclo/progreso_en_el_macrociclo.dart';
import 'package:natacion_app/dominio/macrociclo/registros_del_linaje.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

class LecturaDelNadador {
  LecturaDelNadador({
    required this.nadador,
    required List<Plan> mesociclos,
    required List<RespuestaASesion> respuestas,
    required this.progreso,
    required this.hoy,
    List<RegistroDeSesion> sinSesion = const [],
    List<RegistroDeSesion> molestiasDelMesDePrueba = const [],
  }) : mesociclos = List.unmodifiable(mesociclos),
       respuestas = List.unmodifiable(respuestas),
       sinSesion = List.unmodifiable(sinSesion),
       molestiasDelMesDePrueba = List.unmodifiable(molestiasDelMesDePrueba);

  final Nadador nadador;

  /// El día desde el que se lee.
  ///
  /// **Hacía falta desde la feature 026**: qué sesión encabeza y cuáles están
  /// por venir son preguntas sobre un día concreto, y la lectura no lo tenía
  /// aunque `leerAlNadador` ya lo recibía para el progreso.
  final DateTime hoy;

  /// Sus mesociclos, en el orden del macrociclo.
  final List<Plan> mesociclos;

  /// Una por sesión programada, **empezando por la de hoy** (FR-001).
  ///
  /// Hay una por sesión aunque no la haya contestado: la ausencia es parte de
  /// lo que el entrenador lee.
  ///
  /// **Hasta la feature 026 esto iba de la más reciente a la más antigua**, y
  /// su motivo escrito era «lo que acaba de nadar es lo primero que el
  /// entrenador quiere leer». Eso solo era verdad mientras todas las sesiones
  /// estaban en el pasado, que es justo lo único que sembraban las pruebas. Con
  /// un plan en marcha, descendente por fecha pone **la sesión más lejana**
  /// arriba: en un macrociclo derivado de 42 sesiones, el día uno la de hoy era
  /// la fila 42 de 42, y dos semanas dentro la 36. Su hallazgo 3 pedía
  /// «que la primera que uno encuentre sea la de hoy o la próxima».
  ///
  /// El orden es: la que encabeza, las que ya pasaron de más reciente a más
  /// antigua, las que vienen de más cercana a más lejana, y las que no tienen
  /// fecha.
  final List<RespuestaASesion> respuestas;

  /// Lo que contestó sobre sesiones que **no están en su plan**.
  ///
  /// Hallazgo del recorrido en el Pixel 7. Un registro apuntaba a `s-2` y las
  /// sesiones del plan eran `s0`, `s1`, `s2`; la respuesta —con una molestia
  /// dentro— se caía por el camino sin decir nada, mientras la lista del
  /// `Análisis` marcaba a la nadadora, porque esa consulta mira la colección
  /// de registros y no las sesiones. **Dos pantallas de la misma app diciendo
  /// cosas contrarias.**
  ///
  /// Que llegaran así fue culpa de la herramienta de siembra. Que
  /// desaparecieran era culpa de aquí: el principio VIII dice que un reporte
  /// de dolor **llega al entrenador**, y «llega» no admite caerse por el
  /// camino porque su sesión ya no esté.
  ///
  /// **Se enseñan y no se cuentan.** La adherencia cuenta sesiones
  /// programadas, y una sesión que no está en el plan no se programó.
  final List<RegistroDeSesion> sinSesion;

  /// Lo que contó de dolor durante su mes de prueba (FR-004).
  ///
  /// **Van aparte de `sinSesion` y no dentro**, aunque las dos listas acaben
  /// en la misma sección. Ese grupo se titula «contestó sobre sesiones que ya
  /// no están en su plan», y de una sesión del mes de prueba eso sería falso:
  /// nunca estuvo en su plan, porque ese mes no lo escribió él. Meterlas ahí
  /// habría hecho que la frase de la sección mintiera sobre la mitad de su
  /// contenido, que es la forma de defecto que esta feature existe para quitar.
  ///
  /// Solo las que llevan dolor: lo que el entrenador decidió es que una
  /// molestia le llegue, no el mes entero.
  final List<RegistroDeSesion> molestiasDelMesDePrueba;

  /// Las huérfanas que además llevan un reporte de dolor, **y las de su mes de
  /// prueba**. Son las que no se pueden perder.
  ///
  /// Las dos cosas en una lista porque el principio VIII les da una sección y
  /// no dos: lo que el entrenador necesita es verlas, y cada entrada dice de
  /// dónde salió.
  List<RegistroDeSesion> get molestiasSinSesion => [
    ...sinSesion.where((r) => r.tieneMolestia),
    ...molestiasDelMesDePrueba,
  ];

  /// Si este registro es de su mes de prueba (FR-004).
  ///
  /// **Lo dice el identificador de plan del registro**, que es el de la propia
  /// nadadora: no hay documento en `planes/` que le corresponda, el del mes es
  /// el suyo y el del plan también. Está en el registro, así que no hace falta
  /// ni una lectura más ni un campo nuevo, y es la misma señal que el resumen
  /// del entrenador usa para no contar «en uso» lo que ella no tocó.
  ///
  /// **No se compara contra `miembroDesde`**, que contestaría otra pregunta.
  /// Midiendo salió que las dos no son equivalentes: con ella aceptada y sin
  /// plan entregado todavía, lo que entrena sigue siendo su mes, así que un
  /// registro de demostración **puede ser posterior** a cuando entró. «De antes
  /// de que entrara» sería falso justo en el caso donde un entrenador nuevo más
  /// quiere leerlo bien. Lo que el registro acredita es de qué plan es, no una
  /// relación.
  bool esDeSuMesDePrueba(RegistroDeSesion registro) =>
      nadador.id != null && registro.planId == nadador.id;

  /// Dónde va, calculado por la feature 009. Aquí solo se lee.
  final ProgresoEnElMacrociclo progreso;

  /// La sesión que se presenta primero, o ninguna si no hay sesiones (FR-001).
  ///
  /// Hoy si hay sesión hoy; si no, la más cercana por delante; si tampoco,
  /// la más reciente de las que ya pasaron.
  ///
  /// **Quién lo decide no se escribe aquí.** Lo contesta `queTocaDeEstas`, la
  /// misma regla que le dice al nadador qué le toca, ensanchada en la feature
  /// 026 para contestar sobre un conjunto de sesiones. Una segunda regla para
  /// esta pantalla sería el defecto que el recorrido de la feature 009 pagó: el
  /// Home decía «Hoy no hay sesión» un día que sí tenía, porque dos sitios
  /// elegían distinto.
  ///
  /// Es un getter y no un campo a propósito: así no puede discrepar de
  /// `respuestas`.
  RespuestaASesion? get laQueEncabeza {
    final cual = switch (queTocaDeEstas(_lasSesiones, _hoy)) {
      SesionDeHoy(:final sesion) => sesion,
      SinSesionHoy(:final siguiente) => siguiente,
      SinSesionesPorDelante() => _laMasRecienteYaPasada,
    };
    if (cual == null) return null;

    for (final respuesta in respuestas) {
      if (identical(respuesta.sesion, cual)) return respuesta;
    }
    return null;
  }

  /// Si la que encabeza es la de hoy de verdad, y no la próxima (FR-005).
  ///
  /// La pantalla lee este estado en vez de comparar fechas por su cuenta:
  /// llamar «hoy» a una sesión futura sería afirmar algo falso, y el criterio
  /// de qué día es cuál no se duplica (principio IV).
  bool get laQueEncabezaEsLaDeHoy =>
      queTocaDeEstas(_lasSesiones, _hoy) is SesionDeHoy;

  /// Si lo que encabeza está **por delante**: es la de hoy, o es la próxima.
  ///
  /// Falso cuando no queda ninguna y encabeza la más reciente ya entrenada.
  ///
  /// **Existe porque el recorrido del 2026-12-17 encontró que faltaba.** La
  /// marca tenía dos estados y la regla tiene tres, así que no ser la de hoy se
  /// leía como «es la próxima», y Análisis anunciaba como próxima una sesión
  /// del 22 de noviembre un 17 de diciembre. Una pasada no lleva marca, y eso
  /// ya estaba escrito en el contrato: lo que no había era quién lo supiera.
  ///
  /// Se deriva de la misma regla compartida que las otras dos, no de una
  /// comparación de fechas escrita aquí.
  bool get laQueEncabezaEstaPorDelante =>
      queTocaDeEstas(_lasSesiones, _hoy) is! SinSesionesPorDelante;

  /// Las que ya pasaron, **de la más reciente a la más antigua** (FR-002).
  ///
  /// Contestadas o no: una sesión que se saltó está en el pasado, y su silencio
  /// es parte de lo que el entrenador lee. Plegarla con lo que está por venir
  /// escondería justo la ausencia que tiene que ver.
  ///
  /// Es un getter y no un campo a propósito: así no puede discrepar de
  /// `respuestas`.
  List<RespuestaASesion> get lasQueYaPasaron {
    final encabeza = laQueEncabeza;
    return [
      for (final r in respuestas)
        if (!identical(r, encabeza) &&
            r.sesion.fecha != null &&
            _soloLaFecha(r.sesion.fecha!).isBefore(_hoy))
          r,
    ]..sort((a, b) => b.sesion.fecha!.compareTo(a.sesion.fecha!));
  }

  /// Las que vienen **menos la que encabeza**, de la más cercana a la más
  /// lejana (FR-008).
  ///
  /// Es el grupo que la pantalla presenta plegado, y **el conteo de esa línea
  /// es la longitud de esta lista** (FR-009): no hay un número guardado que
  /// pueda discrepar de lo que el grupo abre.
  ///
  /// Es un getter y no un campo a propósito: así no puede discrepar de
  /// `respuestas`.
  List<RespuestaASesion> get lasQueVienen {
    final encabeza = laQueEncabeza;
    return [
      for (final r in respuestas)
        if (!identical(r, encabeza) &&
            r.sesion.fecha != null &&
            !_soloLaFecha(r.sesion.fecha!).isBefore(_hoy))
          r,
    ]..sort((a, b) => a.sesion.fecha!.compareTo(b.sesion.fecha!));
  }

  /// Las que no tienen fecha (FR-006).
  ///
  /// **Están, y están fuera del grupo de las que vienen.** No se sabe que estén
  /// por delante, y meterlas en un grupo que dice «programadas» sería la app
  /// afirmando que lo están. «No se sabe» no es «no».
  ///
  /// Es un getter y no un campo a propósito: así no puede discrepar de
  /// `respuestas`.
  List<RespuestaASesion> get lasSinFecha => [
    for (final r in respuestas)
      if (r.sesion.fecha == null) r,
  ];

  DateTime get _hoy => _soloLaFecha(hoy);

  List<Sesion> get _lasSesiones => [for (final r in respuestas) r.sesion];

  Sesion? get _laMasRecienteYaPasada {
    Sesion? ultima;
    for (final sesion in _lasSesiones) {
      if (sesion.fecha == null) continue;
      if (ultima == null ||
          sesion.fecha!.isAfter(ultima.fecha!)) {
        ultima = sesion;
      }
    }
    return ultima;
  }

  /// Lo que dijo que le dolía. **Aparte del resto**, que es lo que exige el
  /// principio VIII: un reporte de dolor dentro del flujo de observaciones
  /// solo se encuentra si alguien lee todas las observaciones de todas las
  /// sesiones.
  ///
  /// Es un getter y no un campo a propósito: así no puede discrepar de
  /// `respuestas`.
  List<RespuestaASesion> get conMolestia =>
      respuestas.where((r) => r.tieneMolestia).toList();

  /// Lo que pidió que mirara y él todavía no ha visto (FR-017).
  ///
  /// Es un getter y no un campo para que no pueda discrepar de `respuestas`.
  List<RespuestaASesion> get esperandoQueLasMire =>
      respuestas.where((r) => r.esperaQueLaMire).toList();

  /// Cuántas de las programadas completó, leído de `progreso`.
  Adherencia get adherencia => progreso.adherencia;

  /// Si no dijo nada de ninguna sesión.
  ///
  /// **No es lo mismo que no haberse podido leer**, y por eso esto es una
  /// pregunta sobre una lectura que existe: cuando no se pudo leer no hay
  /// lectura a la que preguntárselo, porque el fallo subió.
  bool get noHaContestadoNada => respuestas.every((r) => !r.fueContestada);

  /// Bajo qué versión de metodología se construyó lo que se está leyendo
  /// (FR-004).
  ///
  /// Sale del plan y no de una constante: una constante diría la versión de
  /// hoy sobre un plan firmado hace tres meses.
  String? get versionMetodologia {
    for (final mesociclo in mesociclos) {
      final version = mesociclo.versionMetodologia;
      if (version != null && version.isNotEmpty) return version;
    }
    return null;
  }
}

/// Arma la lectura de un nadador.
///
/// Los registros se piden **por el linaje de versiones** y no por el plan
/// actual. Un reajuste crea un plan nuevo con identificador nuevo, y los
/// registros apuntan a donde se escribieron: leer solo el plan actual devuelve
/// cero sobre una nadadora que entrenó, pinta la pantalla y no falla. Eso es
/// `b7a5120` de la feature 009, encontrado en el Pixel 7.
Future<LecturaDelNadador> leerAlNadador({
  required Nadador nadador,
  required List<Plan> mesociclos,
  required RepositorioRegistros registros,
  required RepositorioPlanes planes,
  required DateTime hoy,
  RepositorioPeticionesDeFeedback? peticiones,
}) async {
  final nadadorId = nadador.id ?? '';

  final todos = <RegistroDeSesion>[];
  for (final mesociclo in mesociclos) {
    todos.addAll(
      await registrosDelLinaje(
        mesociclo: mesociclo,
        nadadorId: nadadorId,
        registros: registros,
        planes: planes,
      ),
    );
  }

  // **Las molestias de su mes de prueba, que no llegaban** (feature 027).
  //
  // El comentario de `sinSesion`, unas líneas más abajo, describe este mismo
  // defecto y lo describe desde la feature 026: «dos pantallas de la misma app
  // diciendo cosas contrarias, con el dato en el servidor». Aquella arregló los
  // huérfanos de **sus** planes. Los del mes de prueba ni siquiera llegaban
  // hasta aquí, porque el bucle de arriba pregunta por los mesociclos de su
  // macrociclo y el identificador de plan de un registro de demostración es el
  // de la propia nadadora.
  //
  // Así que la lista la seguía marcando —`quienesReportaron` filtra por
  // nadadora y nunca mira el plan— y al abrirla no había nada: una marca que
  // no lleva a ninguna parte.
  //
  // **Solo las que llevan dolor.** Lo que el entrenador decidió es que una
  // molestia le llegue, no que le llegue el mes entero: treinta filas de un mes
  // que él no escribió serían exactamente la mezcla que esta feature quita. Un
  // dolor es del cuerpo de ella y no de un plan, y por eso no se queda fuera.
  //
  // **Una consulta más, y no es la regresión de D10.** D10 era sobre su
  // *lista*, donde preguntar nadadora por nadadora serían N lecturas para
  // dibujar una pantalla. Esto es su *lectura de una nadadora*, que ya hace una
  // consulta por mesociclo: esta es una más sobre una pantalla que ya es de
  // una sola persona, y la lista no se toca.
  final molestiasDeSuMesDePrueba = <RegistroDeSesion>[
    if (nadadorId.isNotEmpty)
      for (final registro in await registros.obtenerDePlan(
        nadadorId,
        // El plan del mes es el suyo: así es como lo guarda la feature 013.
        nadadorId,
      ))
        if (registro.tieneMolestia) registro,
  ];

  // Por sesión. `registrosDelLinaje` ya deja uno por sesión y por mesociclo,
  // con la versión más nueva ganando; esto junta los mesociclos.
  final porSesion = <String, RegistroDeSesion>{};
  for (final registro in todos) {
    porSesion.putIfAbsent(registro.sesionId, () => registro);
  }

  // Lo que pidió que mirara, si hay de dónde leerlo.
  //
  // **Una consulta por nadadora y no una por mesociclo**, y no es solo por el
  // coste: una petición apunta a la versión del plan en la que ella estaba
  // cuando preguntó, así que preguntar por los mesociclos de ahora perdería
  // de vista las de antes de un reajuste. Es la misma forma del defecto que
  // `registrosDelLinaje` arregla para los registros, y aquí se esquiva
  // leyendo las suyas de una vez y emparejándolas por identificador de sesión,
  // que es lo que un reajuste conserva.
  final peticionPorSesion = <String, PeticionDeFeedback>{};
  if (peticiones != null) {
    for (final peticion in await peticiones.deNadador(nadadorId)) {
      peticionPorSesion[peticion.sesionId] = peticion;
    }
  }

  final respuestas = <RespuestaASesion>[
    for (final mesociclo in mesociclos)
      for (final sesion in mesociclo.sesiones)
        RespuestaASesion(
          sesion: sesion,
          registro: sesion.id == null ? null : porSesion[sesion.id],
          peticion: sesion.id == null ? null : peticionPorSesion[sesion.id],
        ),
  ];

  // Lo que contestó sobre sesiones que no están en el plan.
  //
  // **No se tiran.** Desaparecían en silencio, y la lista del `Análisis`
  // seguía marcando a la nadadora porque esa consulta mira la colección de
  // registros y no las sesiones: dos pantallas de la misma app diciendo cosas
  // contrarias, con el dato en el servidor. Lo encontró el recorrido.
  final programadas = <String>{
    for (final respuesta in respuestas)
      if (respuesta.sesion.id != null) respuesta.sesion.id!,
  };

  final sinSesion = <RegistroDeSesion>[
    for (final registro in porSesion.values)
      if (!programadas.contains(registro.sesionId)) registro,
  ]..sort((a, b) => b.registradoEn.compareTo(a.registradoEn));

  // **No entran en `todos`**, que es lo que alimenta
  // `ProgresoEnElMacrociclo`: una sesión que no está en su plan no se
  // programó, así que no cuenta para la adherencia. Es la misma frase que
  // `sinSesion` ya lleva escrita —«se enseñan y no se cuentan»— y el cerrojo
  // de `la_adherencia_no_se_recalcula_test.dart` sigue en pie.
  molestiasDeSuMesDePrueba.sort(
    (a, b) => b.registradoEn.compareTo(a.registradoEn),
  );

  final lectura = LecturaDelNadador(
    nadador: nadador,
    mesociclos: mesociclos,
    respuestas: respuestas,
    hoy: hoy,
    sinSesion: sinSesion,
    molestiasDelMesDePrueba: molestiasDeSuMesDePrueba,
    progreso: ProgresoEnElMacrociclo(
      mesociclos: mesociclos,
      registros: todos,
      hoy: hoy,
    ),
  );

  // El orden se arma con los grupos que la propia lectura deriva, así que se
  // construye dos veces: una para preguntarle cómo se reparten y otra ya
  // ordenada. Es barato —son getters sobre una lista— y evita escribir el
  // reparto dos veces, que es como discrepan dos sitios.
  return LecturaDelNadador(
    nadador: nadador,
    mesociclos: mesociclos,
    respuestas: _empezandoPorLaDeHoy(lectura),
    hoy: hoy,
    sinSesion: sinSesion,
    molestiasDelMesDePrueba: molestiasDeSuMesDePrueba,
    progreso: lectura.progreso,
  );
}

/// Empezando por la de hoy, o por la próxima (FR-001, feature 026).
///
/// El orden: la que encabeza, las que ya pasaron de la más reciente a la más
/// antigua, las que vienen de la más cercana a la más lejana, y las que no
/// tienen fecha, al final.
///
/// **Esto era `_deLaMasRecienteALaMasAntigua`**, y su motivo escrito —«lo que
/// acaba de nadar es lo primero que el entrenador quiere leer»— solo valía
/// mientras todas las sesiones estaban en el pasado. Con un plan en marcha,
/// descendente por fecha pone arriba la sesión más lejana: su hallazgo 3 del
/// recorrido del 2026-12-16 es eso visto desde el teléfono.
///
/// Las sesiones sin fecha siguen yendo al final, y por el mismo motivo de
/// antes: existen, pero encabezar con la única que no se sabe cuándo fue sería
/// mentir sobre por dónde se empieza. Dentro de su grupo conservan el orden de
/// entrada, estable a mano porque `List.sort` no promete nada con los empates y
/// el dominio es Dart puro.
List<RespuestaASesion> _empezandoPorLaDeHoy(LecturaDelNadador lectura) => [
  ?lectura.laQueEncabeza,
  ...lectura.lasQueYaPasaron,
  ...lectura.lasQueVienen,
  ...lectura.lasSinFecha,
];

/// Descarta la hora: dos sesiones del mismo día son del mismo día aunque una
/// diga las 6:00 y otra las 18:00. La misma decisión que `sesion_del_dia.dart`,
/// por el mismo motivo: con instantes, la respuesta dependería de la hora a la
/// que el entrenador abre la pantalla.
DateTime _soloLaFecha(DateTime momento) =>
    DateTime(momento.year, momento.month, momento.day);
