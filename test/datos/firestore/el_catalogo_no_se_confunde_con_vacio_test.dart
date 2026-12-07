/// El cerrojo sobre `RepositorioDemostracionFirestore`, leído en su fuente.
///
/// **Por qué sobre la fuente y no ejecutándolo.** `cloud_firestore` necesita una
/// app Flutter y canales de plataforma, así que una prueba `flutter test` no
/// puede hablar con el emulador. Es el mismo recurso que
/// `la_peticion_filtra_por_los_dos_test.dart` y
/// `el_plan_firestore_guarda_sus_sesiones_test.dart`, y por la misma razón:
/// **una consulta de Firestore se demuestra por sus filtros**, no por los
/// documentos que devolvería. A la consulta de macrociclos de la feature 009 le
/// faltaba un filtro, el servidor la negaba entera, y la pantalla de la
/// nadadora salía con «The caller does not have permission». En memoria no se
/// veía.
///
/// Lo que vigila aquí es la quinta entrega del mismo defecto: **un valor que no
/// se pudo leer no es un valor ausente**. El comportamiento está fijado sobre la
/// interfaz en `test/dominio/demostracion/catalogo_test.dart`, con el doble en
/// memoria; esto comprueba que la implementación que no se puede ejecutar aquí
/// también lo cumple.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const ruta = 'lib/datos/firestore/demostracion_firestore.dart';
  final fuente = File(ruta).readAsStringSync();

  /// Solo el cuerpo de `catalogoDe`, para que lo que se comprueba de él no lo
  /// cumpla por casualidad otro método del archivo.
  ///
  /// **Sin comentarios**: lo que se comprueba es el código. Un comentario que
  /// nombra `NoHaySuficientes` para decir que ahí no va no debería hacer fallar
  /// la prueba que vigila que no vaya (y la hizo fallar, la primera vez).
  String soloCodigo(String texto) => texto
      .split('\n')
      .where((linea) => !linea.trimLeft().startsWith('//'))
      .join('\n');

  final catalogoDe = soloCodigo(
    fuente.substring(
      fuente.indexOf('Future<CatalogoDeDemostracion> catalogoDe'),
      fuente.indexOf('Future<MesDeDemostracion?> elMioDe'),
    ),
  );

  group('se pudo leer la fuente', () {
    test('el archivo está y tiene los dos métodos', () {
      // El control que sostiene el archivo: sin esto, todo lo de abajo pasaría
      // sobre cadenas vacías.
      expect(fuente, isNotEmpty, reason: 'no se pudo leer $ruta');
      expect(catalogoDe, isNotEmpty);
      expect(catalogoDe, contains('leerLoQueHaya'));
    });
  });

  group('la consulta lleva sus dos filtros', () {
    test('filtra por categoría', () {
      expect(catalogoDe, contains("where('categoria', isEqualTo:"));
    });

    test('y filtra por vigente', () {
      // Sin este filtro, el catálogo contaría las versiones retiradas y una
      // categoría editada dos veces diría que tiene cinco estructuras.
      expect(catalogoDe, contains("where('vigente', isEqualTo: true)"));
    });

    test('no lee la colección entera', () {
      expect(
        catalogoDe,
        isNot(contains('_estructuras.leerLoQueHaya()')),
        reason:
            'leer la colección entera traería las cinco categorías y las '
            'versiones retiradas',
      );
    });
  });

  group('lo que no se pudo leer no se cuenta como vacío', () {
    test('un fallo de Firestore devuelve `NoSePudoLeer`', () {
      // **La línea por la que existe este archivo.**
      expect(catalogoDe, contains('on FirebaseException'));
      final tras = catalogoDe.substring(
        catalogoDe.indexOf('on FirebaseException'),
      );
      expect(tras, contains('NoSePudoLeer'));
    });

    test('y no devuelve una lista vacía ni `NoHaySuficientes`', () {
      final tras = catalogoDe.substring(
        catalogoDe.indexOf('on FirebaseException'),
      );
      expect(
        tras,
        isNot(contains('NoHaySuficientes')),
        reason:
            'un catálogo ilegible diría «todavía no hay nada que ofrecerte», '
            'que es definitivo, cuando lo que pasa se arregla esperando',
      );
      expect(tras, isNot(contains('<EstructuraDeDemostracion>[]')));
    });

    test('un plazo agotado tampoco', () {
      expect(catalogoDe, contains('on TimeoutException'));
    });

    test('una estructura ilegible no se descarta en silencio', () {
      // Descartar una de tres dejaría dos, el catálogo no se ofrecería, y ella
      // leería «todavía no hay nada» sobre algo que él sí firmó.
      expect(
        catalogoDe,
        isNot(contains('continue;')),
        reason:
            'esto es lo que hace `lasQueSePuedenOfrecer` con una comunidad '
            'corrupta, y aquí no vale: el catálogo es de tres o de ninguna',
      );
    });

    test('contar es del dominio', () {
      expect(catalogoDe, contains('CatalogoDeDemostracion.desde'));
      expect(
        catalogoDe,
        isNot(contains('.take(3)')),
        reason: 'elegir tres de cuatro sería el software decidiendo qué ofrece',
      );
    });
  });

  group('un mes que no se pudo leer no es un mes que no existe', () {
    // La contraparte de todo lo de arriba, del lado de **su** mes. Aquí el
    // defecto costaría más que en el catálogo: un nulo tras un fallo de
    // lectura le daría a elegir un mes nuevo a quien ya tiene uno, y el
    // servidor se lo negaría después de haberla hecho elegir otra vez.
    final elMioDe = soloCodigo(
      fuente.substring(
        fuente.indexOf('Future<MesDeDemostracion?> elMioDe'),
        fuente.indexOf('Future<void> guardarElMes'),
      ),
    );

    final guardar = soloCodigo(
      fuente.substring(
        fuente.indexOf('Future<void> guardarElMes'),
        fuente.indexOf('Future<Map<String, dynamic>?> _siAcasoYaTiene'),
      ),
    );

    test('CONTROL: los dos métodos se leyeron de verdad', () {
      // Sin esto, cualquier afirmación de este grupo pasaría sobre dos textos
      // vacíos si alguien renombrara un método.
      expect(elMioDe, contains('FirebaseException'));
      expect(guardar, contains('FirebaseException'));
    });

    test('`elMioDe` solo devuelve null cuando el documento no está', () {
      // **Un solo `return null` en todo el método**, y pegado a la única
      // comprobación que lo justifica.
      expect(
        'x$elMioDe'.split('return null').length - 1,
        1,
        reason: 'un segundo `return null` sería un camino que no se ha mirado',
      );
      expect(elMioDe, contains('if (datos == null) return null;'));
    });

    test('y ante un fallo de lectura lanza', () {
      // Garantía D4, en las dos formas en las que una lectura puede fallar.
      for (final tramo in ['on FirebaseException', 'on TimeoutException']) {
        final desde = elMioDe.indexOf(tramo);
        expect(desde, isNot(-1), reason: '$tramo no se atrapa en `elMioDe`');
        final resto = elMioDe.substring(desde);
        expect(resto, contains('throw'));
        expect(resto, isNot(contains('return null')));
      }
    });

    test('un mes guardado sin sesiones tampoco se entrega', () {
      // El mismo defecto una capa más abajo: entregarlo le pondría delante
      // cuatro semanas en las que no hay nada que nadar.
      expect(elMioDe, contains('sesiones.isEmpty'));
      expect(
        elMioDe.substring(elMioDe.indexOf('sesiones.isEmpty')),
        contains('throw FalloDeDatos'),
      );
    });

    test('`guardarElMes` escribe el mes y sus sesiones de una vez', () {
      // Garantía D5: si no entra todo, no entra nada. Un mes escrito a medias
      // es exactamente el mes sin sesiones que la prueba de arriba prohíbe
      // entregar, y `elMioDe` no tendría forma de distinguirlo de una lectura
      // corta.
      expect(guardar, contains('_db.batch()'));
      expect(guardar, contains('commit()'));
    });

    test('y el segundo mes se niega con algo que se puede explicar', () {
      // FR-021: la negativa dice por qué. `YaTieneSuMes` lleva cuál eligió y
      // qué día justo para eso, así que traducir la negativa de la regla a un
      // `permission-denied` a secas sería perder la explicación.
      expect(guardar, contains('throw _yaTieneSuMes('));
      expect(guardar, contains('permission-denied'));
    });
  });
}
