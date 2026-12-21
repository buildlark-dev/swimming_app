/// D2 de la feature 027 — el compilador fija la forma, esto fija el
/// significado.
///
/// `nadadoresConRegistros` tiene una interfaz y tres implementaciones. Cambiar
/// la firma hace que la que no siga **no compile**, y eso es mejor que
/// cualquier prueba: no se puede olvidar, no se puede dejar a medias y no
/// puede estar verde estando mal. Es el defecto que la feature 023 pagó en la
/// ficha —«dos escritores que no se conocían»—, y aquí el tipo lo impide.
///
/// **Pero el compilador solo fija la forma.** Una implementación puede
/// devolver el tipo correcto con el emparejamiento equivocado y nadie se
/// enteraría. Eso es lo que vigila este archivo.
///
/// Y lo vigila en dos mitades distintas, porque las dos implementaciones no se
/// pueden tratar igual:
///
/// 1. **La local se ejecuta**, con su almacén en memoria, y se le exigen las
///    dos invariantes del contrato.
/// 2. **La remota se lee en su fuente.** `cloud_firestore` necesita canales de
///    plataforma, así que no corre bajo `flutter test`: es la misma limitación
///    —y el mismo recurso— que
///    `test/datos/firestore/las_fechas_del_servidor_se_normalizan_test.dart`.
///    Lo que corre de verdad contra el emulador son las reglas, y el recorrido
///    de esta feature abre las dos pantallas.
///
/// Que la mitad remota sea una lectura de la fuente y no una ejecución está
/// escrito aquí a propósito, para que nadie la cuente como lo que no es.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/local/almacen_local.dart';
import 'package:natacion_app/datos/local/repositorios_locales.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';

void main() {
  RegistroDeSesion registro({
    required String nadadorId,
    required String planId,
    required String sesionId,
  }) => RegistroDeSesion(
    nadadorId: nadadorId,
    planId: planId,
    sesionId: sesionId,
    versionDePlan: planId,
    realizada: true,
    registradoEn: DateTime(2026, 12, 20),
  );

  group('la local, ejecutada', () {
    late RegistrosLocales local;

    setUp(() => local = RegistrosLocales(_AlmacenEnMemoria()));

    test('empareja cada nadadora con los planes que contestó', () async {
      await local.guardar(
        registro(nadadorId: 'n-ana', planId: 'p1', sesionId: 's1'),
      );
      await local.guardar(
        registro(nadadorId: 'n-bea', planId: 'p2', sesionId: 's2'),
      );

      final respuesta = await local.nadadoresConRegistros();

      // Primero, que haya algo que mirar: sin esto las dos afirmaciones de
      // abajo pasarían sobre un mapa vacío.
      expect(respuesta.keys, hasLength(2));

      expect(respuesta['n-ana'], {'p1'});
      expect(respuesta['n-bea'], {'p2'});
    });

    test('una nadadora con registros de dos planes aparece con los dos', () async {
      await local.guardar(
        registro(nadadorId: 'n-ana', planId: 'p-del-entrenador', sesionId: 's1'),
      );
      // La demostración: su identificador de plan es el de ella.
      await local.guardar(
        registro(nadadorId: 'n-ana', planId: 'n-ana', sesionId: 's-del-mes'),
      );

      final respuesta = await local.nadadoresConRegistros();

      expect(respuesta['n-ana'], {'p-del-entrenador', 'n-ana'});
    });

    test('quien no tiene registros está AUSENTE, no mapeado a un vacío', () async {
      await local.guardar(
        registro(nadadorId: 'n-ana', planId: 'p1', sesionId: 's1'),
      );

      final respuesta = await local.nadadoresConRegistros();

      // El caso tiene a alguien dentro, así que la ausencia de la otra no es
      // la de un mapa vacío.
      expect(respuesta, contains('n-ana'));

      expect(
        respuesta.containsKey('n-bea'),
        isFalse,
        reason:
            'ausente, no vacía: un conjunto vacío diría «contestó, y nada», '
            'que es otra frase',
      );
    });
  });

  group('la remota, leída en su fuente', () {
    const ruta = 'lib/datos/firestore/registros_firestore.dart';
    late String fuente;

    setUpAll(() => fuente = File(ruta).readAsStringSync());

    test('la prueba no pasa por vacía', () {
      expect(fuente.length, greaterThan(1000));
      expect(fuente, contains('class RegistrosFirestore'));
      expect(fuente, contains('nadadoresConRegistros'));
    });

    test('lee el plan del mismo documento, sin una consulta más', () {
      final cuerpo = _cuerpoDeLaConsulta(fuente);

      // El emparejamiento sale de los campos del documento que ya se trajo.
      expect(cuerpo, contains("datos['nadadorId']"));
      expect(
        cuerpo,
        contains("datos['planId']"),
        reason: 'el plan tiene que salir del documento, no de otra lectura',
      );
    });

    test('sigue siendo una consulta por lote y no una por nadadora', () {
      final cuerpo = _cuerpoDeLaConsulta(fuente);

      expect(
        cuerpo,
        contains("where('nadadorId', whereIn: lote)"),
        reason:
            'preguntar nadadora por nadadora es N lecturas y la regresión de '
            'la decisión D10',
      );
      expect(
        cuerpo.contains("where('planId'"),
        isFalse,
        reason:
            'filtrar por plan en el servidor partiría la consulta en una por '
            'plan, que es lo que D10 compró no hacer',
      );
    });

    test('quien no tiene registros no entra en el mapa', () {
      final cuerpo = _cuerpoDeLaConsulta(fuente);

      expect(
        cuerpo,
        contains('putIfAbsent'),
        reason:
            'la clave se crea al encontrar un registro, así que quien no '
            'tiene ninguno queda ausente en vez de mapeado a un vacío',
      );
    });
  });
}

/// El cuerpo de `nadadoresConRegistros`, acotado para no medir todo el archivo.
String _cuerpoDeLaConsulta(String fuente) {
  const firma = 'nadadoresConRegistros() async {';
  final desde = fuente.indexOf(firma);
  expect(desde, isNot(-1), reason: 'la consulta tiene que existir');

  // Hasta la siguiente anotación de override, que es donde empieza el método
  // de al lado.
  final hasta = fuente.indexOf('@override', desde);
  return fuente.substring(desde, hasta == -1 ? fuente.length : hasta);
}

class _AlmacenEnMemoria implements AlmacenLocal {
  final Map<String, Map<String, Map<String, dynamic>>> _datos = {};

  @override
  Future<Map<String, Map<String, dynamic>>> leerTodo(String coleccion) async =>
      Map.of(_datos[coleccion] ?? {});

  @override
  Future<Map<String, dynamic>?> leer(String coleccion, String clave) async =>
      _datos[coleccion]?[clave];

  @override
  Future<void> escribir(
    String coleccion,
    String clave,
    Map<String, dynamic> documento,
  ) async {
    _datos.putIfAbsent(coleccion, () => {})[clave] = documento;
  }

  @override
  Future<void> borrar(String coleccion, String clave) async =>
      _datos[coleccion]?.remove(clave);

  @override
  Future<void> borrarColeccion(String coleccion) async =>
      _datos.remove(coleccion);

  @override
  Future<void> vaciar() async => _datos.clear();
}
