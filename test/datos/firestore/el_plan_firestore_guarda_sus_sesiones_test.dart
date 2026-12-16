/// El cerrojo sobre `RepositorioPlanesFirestore`, leído en su fuente.
///
/// **Por qué sobre la fuente y no ejecutándolo.** `cloud_firestore` necesita
/// una app Flutter y canales de plataforma, así que una prueba `flutter test`
/// no puede hablar con el emulador: lo que corre contra él son las pruebas de
/// reglas, en JavaScript, y esas escriben documentos a mano en lugar de pasar
/// por este repositorio. Es el mismo recurso que la feature 008 usó para el
/// contrato con el servidor: leer la fuente cuando lo que se quiere fijar es
/// una propiedad del código.
///
/// Lo que vigila es el defecto concreto que la feature 009 encontró:
/// `planAJson` **no incluye las sesiones** —en Firestore cada una es un
/// documento de la subcolección—, así que guardar un plan guardaba el plan y
/// nada de lo que lleva dentro. Las escribía solo el editor, una a una. Un
/// plan generado por el motor y guardado por código llegaba sin ninguna.
///
/// El comportamiento está fijado en
/// `test/datos/el_plan_se_guarda_con_sus_sesiones_test.dart`, sobre la
/// interfaz. Esto comprueba que la implementación que no se puede ejecutar
/// aquí también lo cumple.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const ruta = 'lib/datos/firestore/repositorios_firestore.dart';

  late String fuente;

  setUpAll(() {
    fuente = File(ruta).readAsStringSync();
  });

  /// El cuerpo de un método, desde su firma hasta el cierre del `try`.
  String cuerpoDe(String firma) {
    final desde = fuente.indexOf(firma);
    expect(desde, greaterThan(-1), reason: 'no se encontró «$firma» en $ruta');

    // Hasta el siguiente `@override`, que es donde empieza el método que
    // sigue. Si alguien reordena el archivo esto se nota, y mejor así.
    final hasta = fuente.indexOf('@override', desde + firma.length);
    return fuente.substring(desde, hasta == -1 ? fuente.length : hasta);
  }

  test('la prueba no pasa por vacía: el archivo existe y tiene contenido', () {
    expect(fuente.length, greaterThan(1000));
    expect(fuente, contains('class RepositorioPlanesFirestore'));
  });

  // **Se busca la llamada, no el nombre.**
  //
  // La primera versión de estas dos pruebas buscaba `_guardarLasSesiones` en el
  // trozo de fuente del método, y el control negativo las dejó verdes al
  // quitar la llamada: el trozo incluye la **definición** del ayudante, que
  // también contiene ese nombre. La prueba encontraba la declaración y daba el
  // método por bueno.
  test('guardarBorrador escribe las sesiones del plan', () {
    expect(
      cuerpoDe('Future<String> guardarBorrador(Plan plan)'),
      contains('await _guardarLasSesiones(asignado, plan);'),
      reason:
          'guardar un borrador tiene que escribir sus sesiones: `planAJson` '
          'no las incluye, así que sin esto el plan se guarda vacío',
    );
  });

  test('guardarAprobado NO las escribe, y esa es la regla', () {
    // **Lo contrario de lo que esta prueba decía al principio**, y la
    // corrección vino del recorrido C8, no de una prueba: ninguna llega hasta
    // la regla de Firestore.
    //
    // Las sesiones ya están desde que el plan era borrador. Firmar las
    // congela: la regla de `planes/{id}/sesiones` solo permite escribirlas
    // mientras el plan **no** es inmutable (FR-025), y el documento del plan
    // se escribe con `estado: aprobado` justo antes. Escribirlas aquí hacía
    // que firmar fallara entero con «The caller does not have permission to
    // execute the specified operation», y los mesociclos se quedaban en
    // borrador.
    expect(
      cuerpoDe('Future<void> guardarAprobado('),
      isNot(contains('_guardarLasSesiones')),
      reason:
          'firmar no reescribe las sesiones: la regla lo prohíbe porque lo '
          'firmado es inmutable',
    );
  });

  test('y la regla que lo prohíbe sigue ahí, partida en dos a propósito', () {
    // Si alguien relajara la regla «para que firmar funcione», el arreglo
    // correcto se perdería y con él FR-025. Que esté escrita es parte del
    // contrato.
    //
    // **La 023 la partió, y la partió para no derogarla.** Hasta el 2026-12-15
    // era un `allow write` único, que cubre crear, modificar y borrar. Su
    // hallazgo 5 pide poder borrar un plan entregado, y Firestore no borra
    // subcolecciones: el repositorio borra las sesiones primero, así que con
    // un `write` cerrado el borrado entero fallaba. Lo encontró el recorrido,
    // no una prueba.
    //
    // Así que crear y modificar siguen cerrados —que es FR-025— y borrar se
    // abre por separado. Un `allow write` abierto habría conseguido lo mismo
    // y habría derogado el FR-025 de paso.
    final reglas = File('firebase/firestore.rules').readAsStringSync();

    expect(
      reglas,
      contains('allow create, update: if esEntrenador()'),
      reason:
          'las sesiones de un plan firmado no se crean ni se modifican: es '
          'FR-025 y es lo que obliga a que `guardarAprobado` no las toque',
    );
    expect(
      reglas,
      contains('!estadoEsInmutable(elPlan().estado)'),
      reason: 'la condición de inmutabilidad se fue con la regla',
    );
    expect(
      reglas,
      isNot(contains('allow write: if esEntrenador() && !estadoEsInmutable')),
      reason: 'volvió el write único: borrar y editar vuelven a ser lo mismo',
    );
  });

  test('y lo hace a través del repositorio de sesiones', () {
    // No con una escritura propia a la subcolección: hay un sitio que sabe
    // cómo se guarda una sesión, y duplicarlo haría que las dos formas
    // pudieran discrepar.
    expect(
      fuente,
      contains('await _sesiones.guardar(planId, sesion)'),
      reason: 'las sesiones se escriben por `RepositorioSesiones`',
    );
  });

  test('el plan y sus sesiones se leen juntos', () {
    // La otra mitad: si `obtener` no pegara las sesiones de la subcolección,
    // escribirlas no serviría de nada.
    expect(
      cuerpoDe('Future<Plan?> obtener(String id)'),
      contains('_sesiones.obtenerDePlan(id)'),
    );
  });

  test('`planAJson` sigue sin incluir las sesiones por omisión', () {
    // Es la razón de todo lo anterior y conviene que se note si cambia: el
    // documento del plan **no** lleva las sesiones dentro, y por eso hay que
    // escribirlas aparte. Si algún día `planAJson` las incluyera, esta prueba
    // se pondría roja y habría que decidir de nuevo dónde viven.
    final serializacion = File(
      'lib/datos/serializacion.dart',
    ).readAsStringSync();

    expect(
      serializacion,
      contains("if (conSesiones) 'sesiones': plan.sesiones.map(sesionAJson)"),
      reason:
          'las sesiones solo entran en el JSON del plan cuando se piden '
          'explícitamente, y `guardarBorrador` no las pide',
    );
  });
}
