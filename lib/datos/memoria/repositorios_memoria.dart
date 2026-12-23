/// Repositorios en memoria.
///
/// Sirven para probar el dominio sin Firestore y para trabajar en local antes
/// de levantar los emuladores. Implementan exactamente las mismas interfaces,
/// así que lo que funciona aquí funciona allí.
library;

import 'dart:async';

import 'package:natacion_app/datos/serializacion.dart';
import 'package:natacion_app/dominio/demostracion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/analisis/peticion_de_feedback.dart';
import 'package:natacion_app/dominio/entidades/asignacion.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/macrociclo/macrociclo.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/dominio/notacion/glosario.dart';

class RepositorioPlanesMemoria implements RepositorioPlanes {
  /// Las sesiones van por un repositorio aparte, **como en Firestore**.
  ///
  /// Antes no: este repositorio guardaba el objeto `Plan` entero en un mapa,
  /// sesiones incluidas, y con eso pasaban todas las pruebas Dart mientras
  /// Firestore perdía las sesiones de cualquier plan guardado por código. El
  /// doble era más cómodo que el colaborador real, y eso no hace la prueba más
  /// fácil: la hace deshonesta.
  ///
  /// Se puede inyectar el mismo que use el resto de la app, para que lo que se
  /// guarde por aquí se lea por allá. Si no se inyecta, se crea uno propio: lo
  /// que no puede pasar es que las sesiones no tengan identificador, porque es
  /// lo que los registros del nadador referencian.
  RepositorioPlanesMemoria({RepositorioSesiones? sesiones})
    : _sesiones = sesiones ?? RepositorioSesionesMemoria();

  final RepositorioSesiones _sesiones;

  final Map<String, Plan> _planes = {};
  final Map<String, Map<String, dynamic>> _auditorias = {};
  int _siguienteId = 1;

  /// Escribe las sesiones del plan y devuelve las que quedaron, con su
  /// identificador.
  Future<List<Sesion>> _guardarLasSesiones(String planId, Plan plan) async {
    final conId = <Sesion>[];
    for (final sesion in plan.sesiones) {
      final id = await _sesiones.guardar(planId, sesion);
      conId.add(sesion.copiarCon(id: id));
    }
    return conId;
  }

  @override
  Future<Plan?> obtener(String id) async => _planes[id];

  @override
  Future<List<Plan>> listar({Categoria? categoria, EstadoPlan? estado}) async {
    return _planes.values
        .where((plan) {
          if (categoria != null && plan.categoria != categoria) return false;
          if (estado != null && plan.estado != estado) return false;
          return true;
        })
        // **El doble no miente: Firestore lee el documento y no la
        // subcolección.**
        //
        // Hasta A1 de la 023 esto devolvía los planes enteros, sesiones
        // incluidas, y por eso ninguna prueba de UI podía ver el «0 m, 0
        // sesiones» que él encontró en la app: el fallo existía solo contra
        // Firestore. Ponerlo honesto costó exactamente una prueba de 3532, y
        // era una que se apoyaba en la mentira.
        .map((plan) => plan.copiarCon(sesiones: const []))
        .toList();
  }

  @override
  Future<String> guardarBorrador(Plan plan) async {
    if (plan.estado.esInmutable) {
      throw const FalloDeDatos(
        'Un plan aprobado o publicado no se puede sobrescribir: '
        'editarlo crea una versión nueva',
      );
    }

    final id = plan.id ?? 'plan-${_siguienteId++}';
    final conSesiones = await _guardarLasSesiones(id, plan);
    _planes[id] = plan.copiarCon(id: id, sesiones: conSesiones);
    return id;
  }

  @override
  Future<void> guardarAprobado(
    Plan plan,
    Map<String, dynamic> auditoria,
  ) async {
    final id = plan.id;
    if (id == null) {
      throw const FalloDeDatos('Un plan aprobado debe tener identificador');
    }
    // **No se escriben las sesiones**, igual que en Firestore: ya están desde
    // que el plan era borrador, y lo firmado es inmutable (FR-025). La regla
    // de la subcolección lo hace cumplir, y escribirlas aquí hacía que firmar
    // fallara entero.
    //
    // Si el almacén ya tiene sesiones de este plan, mandan ellas, que es lo
    // que Firestore devolvería. Si no tiene ninguna se conservan las que
    // vengan en el plan, y **aquí esta implementación se aparta de la real**:
    // en Firestore, aprobar un plan que nunca se guardó como borrador deja un
    // plan sin sesiones. Esa ruta no existe en la app —aprobar necesita un
    // identificador, y el identificador sale de `guardarBorrador`—, pero sí
    // la usan las pruebas para sembrar un plan ya firmado de un golpe.
    // Queda dicho para que la diferencia no se confunda con fidelidad.
    final guardadas = await _sesiones.obtenerDePlan(id);
    _planes[id] = guardadas.isEmpty
        ? plan
        : plan.copiarCon(sesiones: guardadas);
    _auditorias[id] = auditoria;
  }

  Map<String, dynamic>? auditoriaDe(String id) => _auditorias[id];

  @override
  Future<void> publicar(String id) async {
    final plan = _planes[id];
    if (plan == null) throw FalloDeDatos('No existe el plan $id');
    if (plan.estado != EstadoPlan.aprobado) {
      throw const FalloDeDatos(
        'Solo se entrega un plan firmado: firmar no es entregar',
      );
    }
    // Solo el estado, como en Firestore: lo firmado no se reescribe.
    _planes[id] = plan.copiarCon(estado: EstadoPlan.publicado);
  }

  @override
  Future<Plan> crearVersionDesde(String idAprobado) async {
    final aprobado = _planes[idAprobado];
    if (aprobado == null) {
      throw FalloDeDatos('No existe el plan $idAprobado');
    }
    if (aprobado.estado == EstadoPlan.borrador) {
      throw const FalloDeDatos(
        'Solo se crean versiones a partir de un plan aprobado',
      );
    }

    final nueva = Plan(
      nombre: aprobado.nombre,
      categoria: aprobado.categoria,
      estiloObjetivo: aprobado.estiloObjetivo,
      pruebaObjetivo: aprobado.pruebaObjetivo,
      longitudPiscina: aprobado.longitudPiscina,
      fechaInicio: aprobado.fechaInicio,
      fechaFin: aprobado.fechaFin,
      faseAtr: aprobado.faseAtr,
      microciclos: aprobado.microciclos,
      sesiones: aprobado.sesiones,
      // Una versión nueva de un plan generado sigue siendo generada (FR-026).
      origen: aprobado.origen,
      justificaciones: aprobado.justificaciones,
      versionAnteriorId: idAprobado,
      // **Lo que sitúa al mesociclo viaja con la versión nueva.**
      //
      // Se quedaban fuera y el recorrido en el Pixel 7 lo destapó: tras
      // reajustar, la pantalla de revisión decía «Metodología sin sellar»
      // en ese bloque y solo en ese. Sellar cada nivel con la versión bajo
      // la que se construyó es un requisito de la feature, y el reajuste
      // lo borraba.
      //
      // Los otros dos duelen igual. Sin `macrocicloId` la versión nueva
      // deja de saber de qué macrociclo es. Y sin `ordenEnElMacrociclo`,
      // `progreso_en_el_macrociclo` cae a `?? 0` y al nadador se le dice
      // que va por el **bloque 1** aunque esté en el dos: un número
      // equivocado, dicho sin dudar.
      versionMetodologia: aprobado.versionMetodologia,
      macrocicloId: aprobado.macrocicloId,
      ordenEnElMacrociclo: aprobado.ordenEnElMacrociclo,
    );

    // Por `guardarBorrador` y no escribiendo el mapa a mano: así las sesiones
    // de la versión nueva quedan guardadas donde se leen, **con el mismo
    // identificador que tenían**, igual que en Firestore. Escribir el mapa
    // directamente dejaba las sesiones sin registrar y hacía que esta
    // implementación y la real no coincidieran.
    final id = await guardarBorrador(nueva);
    return (await obtener(id))!;
  }

  @override
  Future<void> borrar(String id) async {
    final plan = _planes[id];
    if (plan == null) throw FalloDeDatos('No existe el plan $id');
    if (!plan.sePuedeBorrar) throw FalloDeDatos(noSeBorra(plan));

    // Las sesiones antes del plan, **como en Firestore**: allí no hay cascada,
    // y un doble que las dejara vivas probaría un caso que no existe.
    for (final sesion in await _sesiones.obtenerDePlan(id)) {
      final sesionId = sesion.id;
      if (sesionId != null) await _sesiones.eliminar(id, sesionId);
    }

    _planes.remove(id);
    _auditorias.remove(id);
  }

  @override
  Future<Map<String, dynamic>> exportar(String id) async {
    final plan = _planes[id];
    if (plan == null) throw FalloDeDatos('No existe el plan $id');
    return planAJson(plan, conSesiones: true);
  }
}

class RepositorioMacrociclosMemoria implements RepositorioMacrociclos {
  final Map<String, Macrociclo> _macrociclos = {};
  final Map<String, Map<String, dynamic>> _auditorias = {};
  int _siguienteId = 1;

  @override
  Future<Macrociclo?> obtener(String id) async => _macrociclos[id];

  @override
  Future<List<Macrociclo>> deNadador(String nadadorId) async {
    // **Una copia, no la lista guardada.** La feature 008 tuvo un doble de la
    // cola que devolvía siempre la misma instancia, y una prueba pasaba por
    // eso: la pantalla mutaba lo que el repositorio tenía dentro y las dos
    // coincidían siempre. Un doble más cómodo que el colaborador real no hace
    // la prueba más fácil, la hace deshonesta.
    // **Y entregados, como Firestore.** El doble filtraba solo por nadador y
    // devolvía también los borradores. Eso lo hacía más permisivo que el
    // colaborador real, donde la regla obliga a pedir los entregados: la
    // pantalla de la nadadora pasaba todas las pruebas y fallaba en el
    // teléfono. Es la misma lección que esta app lleva aprendiendo desde la
    // feature 008.
    return _macrociclos.values
        .where(
          (m) => m.nadadorId == nadadorId && m.estado == EstadoPlan.publicado,
        )
        .toList(growable: false)
        .reversed
        .toList();
  }

  @override
  Future<Map<String, String>> macrocicloPorNadador() async {
    final cual = <String, String>{};
    final cuando = <String, DateTime>{};

    for (final macrociclo in _macrociclos.values) {
      final id = macrociclo.id;
      if (id == null) continue;

      final anterior = cuando[macrociclo.nadadorId];
      if (anterior != null &&
          !macrociclo.fechaDeCompetencia.isBefore(anterior)) {
        continue;
      }

      cual[macrociclo.nadadorId] = id;
      cuando[macrociclo.nadadorId] = macrociclo.fechaDeCompetencia;
    }

    return cual;
  }

  @override
  Future<String> guardarBorrador(Macrociclo macrociclo) async {
    if (macrociclo.estado.esInmutable) {
      throw const FalloDeDatos(
        'Un macrociclo aprobado o publicado no se sobrescribe: '
        'reajustarlo versiona sus mesociclos',
      );
    }

    final id = macrociclo.id ?? 'macro-${_siguienteId++}';
    _macrociclos[id] = macrociclo.copiarCon(id: id);
    return id;
  }

  @override
  Future<void> guardarAprobado(
    Macrociclo macrociclo,
    Map<String, dynamic> auditoria,
  ) async {
    final id = macrociclo.id;
    if (id == null) {
      throw const FalloDeDatos(
        'Un macrociclo aprobado debe tener identificador',
      );
    }
    _macrociclos[id] = macrociclo;
    _auditorias[id] = auditoria;
  }

  Map<String, dynamic>? auditoriaDe(String id) => _auditorias[id];

  @override
  Future<void> publicar(String id) async {
    final macrociclo = _macrociclos[id];
    if (macrociclo == null) throw FalloDeDatos('No existe el macrociclo $id');
    if (macrociclo.estado != EstadoPlan.aprobado) {
      throw const FalloDeDatos(
        'Solo se entrega un macrociclo firmado: firmar no es entregar',
      );
    }
    _macrociclos[id] = macrociclo.copiarCon(estado: EstadoPlan.publicado);
  }

  @override
  Future<void> anunciarElReajuste(
    String id, {
    required List<String> mesociclos,
    required ReajusteAnunciado aviso,
  }) async {
    final macrociclo = _macrociclos[id];
    if (macrociclo == null) throw FalloDeDatos('No existe el macrociclo $id');
    if (macrociclo.estado != EstadoPlan.publicado) {
      throw const FalloDeDatos(
        'Solo se reajusta un macrociclo que ya se entregó: lo que no ha '
        'llegado al nadador se cambia antes de firmarlo',
      );
    }
    _macrociclos[id] = macrociclo.copiarCon(
      mesociclos: mesociclos,
      ultimoReajuste: aviso,
    );
  }

  @override
  Future<Map<String, dynamic>> exportar(String id) async {
    final macrociclo = _macrociclos[id];
    if (macrociclo == null) throw FalloDeDatos('No existe el macrociclo $id');
    return macrocicloAJson(macrociclo);
  }

  /// Cuántos hay guardados. Lo usa el cerrojo M10, que comprueba que **no hay
  /// ninguno** antes de que el entrenador confirme.
  int get cuantosHay => _macrociclos.length;
}

class RepositorioSesionesMemoria implements RepositorioSesiones {
  final Map<String, Map<String, Sesion>> _porPlan = {};
  int _siguienteId = 1;

  @override
  Future<List<Sesion>> obtenerDePlan(String planId) async =>
      (_porPlan[planId] ?? const {}).values.toList();

  @override
  Future<String> guardar(String planId, Sesion sesion) async {
    final id = sesion.id ?? 'sesion-${_siguienteId++}';
    _porPlan.putIfAbsent(planId, () => {})[id] = sesion.copiarCon(id: id);
    return id;
  }

  @override
  Future<void> eliminar(String planId, String sesionId) async {
    _porPlan[planId]?.remove(sesionId);
  }
}

/// Los términos aclarados, en memoria (feature 025).
class RepositorioGlosarioMemoria implements RepositorioGlosario {
  RepositorioGlosarioMemoria([List<TerminoGlosario> iniciales = const []])
    : _terminos = {
        for (final t in iniciales) t.termino.trim().toUpperCase(): t,
      };

  final Map<String, TerminoGlosario> _terminos;

  @override
  Future<List<TerminoGlosario>> listar() async => _terminos.values.toList();

  @override
  Future<void> guardar(TerminoGlosario termino) async {
    _terminos[termino.termino.trim().toUpperCase()] = termino;
  }
}

class RepositorioNadadoresMemoria implements RepositorioNadadores {
  final Map<String, Nadador> _nadadores = {};
  int _siguienteId = 1;

  @override
  Future<Nadador?> obtener(String id) async => _nadadores[id];

  @override
  Future<List<Nadador>> listar() async => _nadadores.values.toList();

  @override
  Future<String> guardar(Nadador nadador) async {
    final id = nadador.id ?? 'nadador-${_siguienteId++}';
    _nadadores[id] = nadador.copiarCon(id: id);
    return id;
  }

  @override
  Future<void> eliminar(String id) async {
    _nadadores.remove(id);
  }

  @override
  Future<Map<String, dynamic>> exportar(String id) async {
    final nadador = _nadadores[id];
    if (nadador == null) throw FalloDeDatos('No existe el nadador $id');
    // Lo que ella se lleva se escribe para leerse, no para guardarse.
    return nadadorParaExportar(nadador);
  }
}

/// Asignaciones en memoria, para el modo local y para las pruebas.
///
/// **No comprueba el consentimiento**, y no puede: sin servidor no hay
/// consentimiento registrado. Por eso el modo local va rotulado y solo admite
/// datos de prueba.
class RepositorioAsignacionesMemoria implements RepositorioAsignaciones {
  final _asignaciones = <String, Asignacion>{};

  @override
  Future<List<Asignacion>> listar() async => _asignaciones.values.toList();

  @override
  Future<List<Asignacion>> deNadador(String nadadorId) async =>
      _asignaciones.values.where((a) => a.nadadorId == nadadorId).toList();

  @override
  Future<List<Asignacion>> dePlan(String planId) async =>
      _asignaciones.values.where((a) => a.planId == planId).toList();

  @override
  Future<void> asignar(Asignacion asignacion) async {
    _asignaciones[asignacion.id] = asignacion;
  }

  @override
  Future<void> retirar(String planId, String nadadorId) async {
    _asignaciones.remove(
      Asignacion.idDeterminista(planId: planId, nadadorId: nadadorId),
    );
  }
}

/// Las peticiones de feedback, en memoria.
///
/// **Rechaza lo que Firestore rechaza.** Es la lección que este proyecto no
/// deja de pagar: seis de los siete defectos de la feature 009 eran un doble
/// más amable que el servidor, así que la pantalla pasaba todas las pruebas y
/// fallaba en el Pixel 7.
///
/// Aquí eso significa tres negativas que no hacen falta para que esto
/// funcione, y que están porque el servidor las tiene:
///
/// 1. una pregunta en blanco no se guarda —el constructor del dominio ya lo
///    impide, y esto es el respaldo del lado de los datos—;
/// 2. `marcarVista` **solo toca `vistaEn`**, igual que el `hasOnly(['vistaEn'])`
///    de la regla: no se reescribe el documento entero. Entregar un plan
///    fallaba en la feature 009 exactamente por eso;
/// 3. marcar vista algo que no existe falla, en lugar de crear un documento a
///    medias.
class RepositorioPeticionesDeFeedbackMemoria
    implements RepositorioPeticionesDeFeedback {
  final _peticiones = <String, PeticionDeFeedback>{};

  @override
  Future<List<PeticionDeFeedback>> deNadador(String nadadorId) async => [
    for (final peticion in _peticiones.values)
      if (peticion.nadadorId == nadadorId) peticion,
  ];

  @override
  Future<List<PeticionDeFeedback>> deNadadorEnPlan(
    String nadadorId,
    String planId,
  ) async => [
    // **Los dos filtros.** El segundo no es redundante: la consulta de
    // Firestore se demuestra por sus filtros, y un doble que filtrara solo por
    // nadador dejaría pasar la implementación que hace lo mismo.
    for (final peticion in _peticiones.values)
      if (peticion.nadadorId == nadadorId && peticion.planId == planId)
        peticion,
  ];

  @override
  Future<void> guardar(PeticionDeFeedback peticion) async {
    if (peticion.pregunta.trim().isEmpty) {
      throw const FalloDeDatos('la pregunta no puede estar vacía');
    }
    // **Aquí había una tercera copia de la negativa del vídeo**, levantada por
    // la feature 019 junto con las otras. El plan de esa feature contaba tres
    // —el constructor, la regla y el cerrojo de la interfaz— y resultaron ser
    // cinco: esta y la del doble de `la_peticion_se_guarda_igual_test.dart`.
    // Queda escrito porque encontrarlas una a una es el trabajo caro, y la
    // próxima vez conviene saber que estaban repartidas.

    // Identificador determinista: reenviar reescribe, no duplica.
    _peticiones[peticion.id] = peticion;
  }

  @override
  Future<void> marcarVista(String peticionId, DateTime cuando) async {
    final peticion = _peticiones[peticionId];
    if (peticion == null) {
      throw FalloDeDatos('no existe la petición $peticionId');
    }

    _peticiones[peticionId] = peticion.vistaPor(cuando);
  }
}

/// El mes de demostración, en memoria.
///
/// **Este doble se niega a lo mismo que se niega Firestore, y se cuelga donde
/// Firestore se cuelga.** Las dos cosas están aquí a propósito, porque cada
/// defecto que un recorrido a mano ha encontrado en este proyecto tenía la
/// misma forma: el doble era más cómodo que el servidor, así que la pantalla
/// pasaba en verde y fallaba en el teléfono.
///
/// - **Se niega**: un segundo `guardarElMes` lanza [YaTieneSuMes], igual que la
///   regla `allow create` sobre un documento que ya existe.
/// - **Se cuelga**: con [cuelga] las lecturas devuelven un futuro que **no
///   termina nunca**, que es lo que hace el SDK de Firestore sin red —acepta y
///   deja el futuro abierto—. Lanzar aquí escondería que un `catch` no atrapa
///   un futuro que no termina, y eso ya costó tres recorridos.
class RepositorioDemostracionMemoria implements RepositorioDemostracion {
  RepositorioDemostracionMemoria({
    List<EstructuraDeDemostracion> estructuras = const [],
    this.falla = false,
    this.cuelga = false,
    this.fallaAlGuardar = false,
    this.cuelgaAlGuardar = false,
  }) : _estructuras = [...estructuras];

  final List<EstructuraDeDemostracion> _estructuras;
  final Map<String, MesDeDemostracion> _meses = {};

  /// El servidor contesta, y contesta que no se pudo.
  ///
  /// **Se puede cambiar después de construido**, y hace falta: hay pruebas en
  /// las que el servidor falla la primera vez y contesta la segunda —el
  /// reintento que la app hace sola—, y con un campo final habría que montar
  /// dos dobles y entonces no serían el mismo servidor.
  bool falla;

  /// El servidor no contesta. **No lanza**: deja el futuro abierto.
  bool cuelga;

  /// **Lee bien y no puede escribir**, que es un fallo de verdad y no una
  /// combinación inventada: el catálogo lo lee cualquiera que haya entrado, y
  /// escribir su mes pasa por la puerta del consentimiento y por la regla que
  /// niega el segundo. `falla` a secas rompe las tres operaciones a la vez y
  /// no sirve para probar esto.
  final bool fallaAlGuardar;

  /// Lo mismo, pero sin contestar: el caso del Pixel 7 con el avión puesto.
  final bool cuelgaAlGuardar;

  /// Los meses guardados, para que una prueba pueda comprobar que **no** se
  /// escribió nada.
  Map<String, MesDeDemostracion> get guardados => Map.unmodifiable(_meses);

  Future<T> _nuncaContesta<T>() => Completer<T>().future;

  /// Añade una estructura ya confirmada, como la habría dejado el servidor.
  ///
  /// Lo usan las pruebas que recorren la pantalla del entrenador: confirmar de
  /// verdad pasa por una función del servidor, y el doble no la tiene.
  void agregar(EstructuraDeDemostracion estructura) {
    _estructuras.add(estructura);
  }

  /// Retira una versión, como lo hace una edición en el servidor.
  void retirar(String id) {
    final cual = _estructuras.indexWhere((e) => e.id == id);
    if (cual < 0) return;
    final vieja = _estructuras[cual];
    _estructuras[cual] = EstructuraDeDemostracion(
      id: vieja.id,
      categoria: vieja.categoria,
      componenteAcentuado: vieja.componenteAcentuado,
      faseAtr: vieja.faseAtr,
      titulo: vieja.titulo,
      paraQueSirve: vieja.paraQueSirve,
      estiloObjetivo: vieja.estiloObjetivo,
      pruebaObjetivo: vieja.pruebaObjetivo,
      diasPorSemana: vieja.diasPorSemana,
      duracionSesionMinutos: vieja.duracionSesionMinutos,
      confirmadaPor: vieja.confirmadaPor,
      confirmadaEn: vieja.confirmadaEn,
      version: vieja.version,
      vigente: false,
      versionAnterior: vieja.versionAnterior,
      versionMetodologia: vieja.versionMetodologia,
    );
  }

  @override
  Future<CatalogoDeDemostracion> catalogoDe(Categoria categoria) async {
    if (cuelga) return _nuncaContesta<CatalogoDeDemostracion>();
    if (falla) return const NoSePudoLeer('no se pudo leer el catálogo');

    return CatalogoDeDemostracion.desde(
      _estructuras.where((e) => e.categoria == categoria).toList(),
    );
  }

  @override
  Future<MesDeDemostracion?> elMioDe(String nadadorId) async {
    if (cuelga) return _nuncaContesta<MesDeDemostracion?>();

    // **Lanza, y no devuelve nulo.** Nulo aquí le ofrecería un segundo mes a
    // quien ya tiene uno (garantía D4).
    if (falla) throw const FalloDeDatos('no se pudo leer su mes');

    return _meses[nadadorId];
  }

  @override
  Future<void> guardarElMes(MesDeDemostracion mes) async {
    if (cuelga || cuelgaAlGuardar) return _nuncaContesta<void>();
    if (falla || fallaAlGuardar) {
      throw const FalloDeDatos('no se pudo guardar su mes');
    }

    final existente = _meses[mes.nadadorId];
    if (existente != null) {
      // Lo mismo que niega la regla: uno y solo uno, por cuenta.
      throw YaTieneSuMes(
        estructuraId: existente.estructuraId,
        empezo: existente.empieza,
      );
    }

    _meses[mes.nadadorId] = mes;
  }
}
