/// El HUB montado para probarlo, con datos sembrados.
///
/// Sin esto no había forma de comprobar el recorrido del nadador: los
/// repositorios se construían dentro del estado de la pantalla y no se podía
/// sembrar ni un nadador. Por eso la feature 007 los saca a
/// `RepositoriosDelHub`.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/datos/servidor/operaciones.dart';
import 'package:natacion_app/datos/recursos/recursos_iniciales.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/biblioteca/indice_terminos.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/entidades/asignacion.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';
import 'package:natacion_app/dominio/macrociclo/macrociclo.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/ui/hub/hub.dart';
import 'package:natacion_app/ui/hub/repositorios_del_hub.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Hoy **de verdad**, no una fecha escrita a mano.
///
/// Estaba fijada en `DateTime(2026, 10, 27, 7)`, y el 2 de noviembre de 2026
/// cuatro pruebas del recorrido del nadador se pusieron rojas sin que nadie
/// tocara el código: las sesiones del plan de prueba se construyen a partir de
/// esta fecha, y la pantalla del nadador solo muestra las que no han pasado.
/// Pasado ese día, el plan sembrado no tenía ni una sesión por delante.
///
/// Una prueba que se rompe sola en una fecha del calendario no está
/// comprobando lo que dice comprobar. Se ancla al día de hoy, a las 7 de la
/// mañana, para que siga habiendo sesión del día cualquier día que se corra.
final DateTime hoy = DateTime(
  DateTime.now().year,
  DateTime.now().month,
  DateTime.now().day,
  7,
);

Biblioteca bibliotecaDePrueba() => Biblioteca.desdeJson(
  jsonDecode(File('assets/biblioteca/ejercicios.json').readAsStringSync())
      as Map<String, dynamic>,
);

Sesion sesionDePrueba(String id, DateTime? fecha) => Sesion(
  id: id,
  microcicloId: 'm1',
  fecha: fecha,
  objetivoTecnico: 'Técnica de eficiencia en Libre',
  objetivoFisiologico: 'Base aeróbica con énfasis en economía de nado',
  partes: const [
    Parte(tipo: TipoParte.inicial, textoOriginal: "4x100 AL / 2'"),
    Parte(tipo: TipoParte.central, textoOriginal: '8x50 Libre'),
    Parte(tipo: TipoParte.cierre),
  ],
);

Plan planDePrueba({
  String id = 'p1',
  EstadoPlan estado = EstadoPlan.publicado,
  int sesiones = 3,
  bool conSesionHoy = true,
}) => Plan(
  id: id,
  nombre: 'Microciclo de base aeróbica',
  categoria: Categoria.precompetitivo,
  estiloObjetivo: Estilo.libre,
  estado: estado,
  versionMetodologia: '3.6.0',
  microciclos: const [Microciclo(id: 'm1', nombre: 'Semana 1', orden: 1)],
  sesiones: [
    for (var i = 0; i < sesiones; i++)
      sesionDePrueba('s$i', hoy.add(Duration(days: conSesionHoy ? i : i + 3))),
  ],
);

PlanesComoFirestore? ultimoRepoComoFirestore;

/// El repositorio de planes que se le dio al HUB, para mirar qué quedó escrito.
///
/// Mismo patrón que `ultimoRepoComoFirestore` de arriba. Lo pide la 018: el
/// hallazgo 1 es sobre si algo se guardó, y eso no se ve en la pantalla —que es
/// justo por lo que pasó desapercibido tanto tiempo.
RepositorioPlanesMemoria? ultimoRepoDePlanes;

/// El repositorio de nadadores que se le dio al HUB.
///
/// Lo pide la 018, US2: el recorrido roto es «acepté a alguien y no aparece», y
/// para montarlo hay que poder añadirla desde el doble del servidor, que es lo
/// que el servidor de verdad hace al escribirle la pertenencia en su ficha.
RepositorioNadadoresMemoria? ultimoRepoDeNadadores;

RegistroDeSesion registroDePrueba({
  required String sesionId,
  required bool realizada,
  String nadadorId = 'n1',
  String planId = 'p1',
  int? rpe,
  DateTime? cuando,
}) => RegistroDeSesion(
  nadadorId: nadadorId,
  planId: planId,
  sesionId: sesionId,
  versionDePlan: '3.6.0',
  realizada: realizada,
  registradoEn: cuando ?? hoy,
  rpePercibido: rpe,
);

const Nadador nadadorDePrueba = Nadador(
  id: 'n1',
  nombre: 'Ana María Restrepo',
  categoria: Categoria.precompetitivo,
  estiloObjetivo: Estilo.libre,
  pruebaObjetivo: '800 Libre',
);

/// Monta el HUB con lo que se le siembre.
///
/// `cuentaDe` decide el recorrido, igual que en la app: el rol sale de la
/// cuenta y no de un parámetro de la pantalla.
Future<Widget> montarHub({
  required Rol rol,
  List<Plan> planes = const [],
  List<Nadador> nadadores = const [nadadorDePrueba],
  List<Asignacion> asignaciones = const [],
  List<RegistroDeSesion> registros = const [],
  List<Macrociclo> macrociclos = const [],
  bool modoLocal = false,
  String? nadadorIdDeLaCuenta = 'n1',
  bool planesQueFallan = false,
  bool listarSinSesiones = false,
  // Los dos siguientes los pide la 018, US2: el recorrido que estaba roto
  // empieza aceptando una solicitud, y para eso hacen falta la cola y el
  // servidor que la resuelve.
  OperacionesDelServidor? operaciones,
  RepositorioSolicitudes? solicitudes,
  // A6 de la 023: sin esto el botón de «Pedir entrar» no existe —el HUB lo
  // ofrece solo cuando hay repositorio de comunidades—, así que el recorrido
  // de pedir entrar no se podía conducir desde una prueba.
  RepositorioComunidades? comunidades,
  // US2 de la 024: un fallo **selectivo**. `planesQueFallan` revienta con
  // todo, y lo que hay que medir es un macrociclo al que le falla UN
  // mesociclo, porque el defecto no era esconder un fallo: era dar una
  // respuesta verosímil y equivocada —cuatro mesociclos enseñados como
  // tres, numerados del uno al tres, sin que faltara nada en pantalla—.
  Set<String> planesQueNoSeLeen = const <String>{},
}) async {
  SharedPreferences.setMockInitialValues({});

  final repoSesiones = RepositorioSesionesMemoria();
  final repoPlanes = RepositorioPlanesMemoria(sesiones: repoSesiones);
  for (final plan in planes) {
    // `guardarAprobado` guarda el plan tal cual, con el estado que traiga.
    await repoPlanes.guardarAprobado(plan, const {});
  }

  final repoNadadores = ultimoRepoDeNadadores = RepositorioNadadoresMemoria();
  for (final nadador in nadadores) {
    await repoNadadores.guardar(nadador);
  }

  final repoAsignaciones = RepositorioAsignacionesMemoria();
  for (final asignacion in asignaciones) {
    await repoAsignaciones.asignar(asignacion);
  }

  final repoRegistros = _RegistrosSembrados(registros);

  // Sembrable como los demás (feature 009). Un macrociclo entregado se siembra
  // con `guardarAprobado`, que lo guarda con el estado que traiga: `publicado`
  // si es lo que se quiere probar.
  final repoMacrociclos = RepositorioMacrociclosMemoria();
  for (final macrociclo in macrociclos) {
    await repoMacrociclos.guardarAprobado(macrociclo, const {});
  }

  final recursos = RecursosIniciales(
    biblioteca: bibliotecaDePrueba(),
    versionMetodologia: '3.6.0',
    indiceTerminos: IndiceTerminos.vacio(),
    red: _SinRed(),
    transporte: _TransporteQuieto(),
    operaciones: operaciones,
  );

  return MaterialApp(
    home: PantallaPrincipal(
      recursos: recursos,
      modoLocal: modoLocal,
      cuenta: modoLocal
          ? null
          : Cuenta(
              id: 'u1',
              rol: rol,
              nadadorId: rol == Rol.entrenador ? null : nadadorIdDeLaCuenta,
            ),
      repositorios: RepositoriosDelHub(
        planes: planesQueFallan
            ? _PlanesQueRevientan()
            : listarSinSesiones
            ? (ultimoRepoComoFirestore = PlanesComoFirestore(planes))
            : planesQueNoSeLeen.isNotEmpty
            ? PlanesConUnoQueFalla(repoPlanes, planesQueNoSeLeen)
            : (ultimoRepoDePlanes = repoPlanes),
        sesiones: repoSesiones,
        nadadores: repoNadadores,
        asignaciones: repoAsignaciones,
        macrociclos: repoMacrociclos,
        registrosLocales: repoRegistros,
        registrosDelServidor: repoRegistros,
        solicitudes: solicitudes,
        comunidades: comunidades,
      ),
    ),
  );
}

/// Pinta el HUB y espera a que termine de cargar lo suyo.
Future<void> abrirHub(WidgetTester tester, Widget hub) async {
  await tester.pumpWidget(hub);
  await tester.pumpAndSettle();
}

Asignacion asignacionDePrueba({
  String planId = 'p1',
  String nadadorId = 'n1',
}) => Asignacion(planId: planId, nadadorId: nadadorId, asignadaEn: hoy);

class _RegistrosSembrados implements RepositorioRegistros {
  _RegistrosSembrados(List<RegistroDeSesion> iniciales) {
    for (final registro in iniciales) {
      _guardados[registro.id] = registro;
    }
  }

  final Map<String, RegistroDeSesion> _guardados = {};

  @override
  Future<RegistroDeSesion?> obtener(String id) async => _guardados[id];

  @override
  Future<List<RegistroDeSesion>> obtenerDePlan(
    String nadadorId,
    String planId,
  ) async => _guardados.values
      .where((r) => r.nadadorId == nadadorId && r.planId == planId)
      .toList();

  @override
  Future<void> guardar(RegistroDeSesion registro) async =>
      _guardados[registro.id] = registro;

  @override
  Future<Map<String, dynamic>> exportar(String nadadorId) async => {};

  @override
  Future<void> eliminarDe(String nadadorId) async =>
      _guardados.removeWhere((_, r) => r.nadadorId == nadadorId);

  @override
  Future<Map<String, Set<String>>> nadadoresConRegistros() async {
    final porNadador = <String, Set<String>>{};
    for (final registro in _guardados.values) {
      porNadador
          .putIfAbsent(registro.nadadorId, () => <String>{})
          .add(registro.planId);
    }
    return porNadador;
  }
}

class _SinRed implements EstadoDeRed {
  @override
  Future<bool> hayConexion() async => false;

  @override
  Stream<bool> get cambios => const Stream<bool>.empty();
}

class _TransporteQuieto implements EnvioDeRegistros {
  @override
  Future<DateTime> enviar(RegistroDeSesion registro) async => hoy;
}

/// Un repositorio que lanza algo que **no** es un fallo con nombre.
///
/// Es lo que pasa de verdad cuando un documento guardado tiene una forma que
/// el cliente no espera: un `TypeError`, no un `FalloDeDatos`.
class _PlanesQueRevientan implements RepositorioPlanes {
  @override
  Future<List<Plan>> listar({Categoria? categoria, EstadoPlan? estado}) async {
    throw TypeError();
  }

  @override
  Future<Plan?> obtener(String id) async => throw TypeError();

  @override
  Future<String> guardarBorrador(Plan plan) async => throw TypeError();

  @override
  Future<void> guardarAprobado(Plan plan, Map<String, dynamic> a) async =>
      throw TypeError();

  @override
  Future<void> publicar(String id) async {}

  @override
  Future<Plan> crearVersionDesde(String id) async => throw TypeError();

  @override
  Future<Map<String, dynamic>> exportar(String id) async => throw TypeError();

  @override
  Future<void> borrar(String id) async =>
      throw UnimplementedError('este doble no borra planes');
}

/// Un repositorio que **miente como el de Firestore**: al listar devuelve los
/// planes sin sus sesiones, y solo al pedir uno concreto las trae.
///
/// Es exactamente lo que hace `RepositorioPlanesFirestore.listar()`, y es lo
/// que hacía que «esperando tu firma» no pudiera dar otra cosa que cero.
class PlanesComoFirestore implements RepositorioPlanes {
  PlanesComoFirestore(this._completos);

  final List<Plan> _completos;

  /// Si alguien pidió un plan concreto: es lo que distingue contar sobre lo
  /// listado de contar sobre el plan completo.
  final pedidos = <String>[];

  @override
  Future<List<Plan>> listar({Categoria? categoria, EstadoPlan? estado}) async =>
      _completos
          .where((p) => estado == null || p.estado == estado)
          .map((p) => p.copiarCon(sesiones: const []))
          .toList();

  @override
  Future<Plan?> obtener(String id) async {
    pedidos.add(id);
    for (final plan in _completos) {
      if (plan.id == id) return plan;
    }
    return null;
  }

  @override
  Future<String> guardarBorrador(Plan plan) async => plan.id ?? 'p1';

  @override
  Future<void> guardarAprobado(Plan plan, Map<String, dynamic> a) async {}

  @override
  Future<void> publicar(String id) async {}

  @override
  Future<Plan> crearVersionDesde(String id) async => throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> exportar(String id) async => {};

  @override
  Future<void> borrar(String id) async =>
      throw UnimplementedError('este doble no borra planes');
}

/// Un repositorio real al que **un plan concreto no se le deja leer**.
///
/// Para la US2 de la 024. El fallo tiene que ser selectivo porque el defecto
/// que mide no es que se escondiera un fallo: es que un mesociclo que no se
/// podía leer **desaparecía del macrociclo**, y cuatro se enseñaban como tres
/// numerados del uno al tres, sin que faltara nada en pantalla. Eso no es
/// ocultar un error, es dar una respuesta verosímil y falsa.
class PlanesConUnoQueFalla implements RepositorioPlanes {
  PlanesConUnoQueFalla(this._real, this._queFallan);

  final RepositorioPlanes _real;
  final Set<String> _queFallan;

  @override
  Future<Plan?> obtener(String id) async {
    if (_queFallan.contains(id)) throw const FalloDeDatos('no se pudo leer');
    return _real.obtener(id);
  }

  @override
  Future<List<Plan>> listar({Categoria? categoria, EstadoPlan? estado}) =>
      _real.listar(categoria: categoria, estado: estado);

  @override
  Future<String> guardarBorrador(Plan plan) => _real.guardarBorrador(plan);

  @override
  Future<void> guardarAprobado(Plan plan, Map<String, dynamic> a) =>
      _real.guardarAprobado(plan, a);

  @override
  Future<void> publicar(String id) => _real.publicar(id);

  @override
  Future<Plan> crearVersionDesde(String id) => _real.crearVersionDesde(id);

  @override
  Future<Map<String, dynamic>> exportar(String id) => _real.exportar(id);

  @override
  Future<void> borrar(String id) => _real.borrar(id);
}
