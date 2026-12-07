/// La puerta de consentimiento mira la edad antes que el consentimiento.
///
/// **Lo encontró el recorrido del quickstart de la 013 (T073), en un Pixel 7.**
/// Una adulta se dio de alta sola, eligió su mes de prueba, entrenó una sesión,
/// puso RPE, observaciones y una molestia — y `mesesDeDemostracion` y
/// `registros` seguían **vacíos en el servidor**. Dándole un documento de
/// consentimiento, el mes subió al instante: la puerta era lo único que lo
/// retenía.
///
/// `PuertaFirestore` hacía una sola pregunta —¿hay consentimiento vigente?— y
/// nunca la edad. Una adulta que se da de alta sola no tiene ese documento **y
/// no lo va a tener nunca**, porque no hay acudiente que lo otorgue. Lo suyo se
/// quedaba en el teléfono para siempre mientras la pantalla le decía que
/// saldría «cuando haya conexión», que es el mismo defecto —decir una causa por
/// otra— que la feature 014 acababa de corregir para la menor.
///
/// ## Por qué esto se lee en la fuente y no se ejecuta
///
/// `cloud_firestore` necesita una app Flutter y canales de plataforma, así que
/// `flutter test` no puede hablar con él. Es el mismo recurso, y por la misma
/// razón, que `el_catalogo_no_se_confunde_con_vacio_test.dart`.
///
/// Lo que **sí** se ejecuta de verdad es la decisión: quien contesta si hace
/// falta acudiente es `necesitaAcudiente`, dominio puro, con sus propias
/// pruebas. Esto vigila lo único que allí no se puede ver — **que la puerta la
/// llame, y que la llame primero**.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/cuentas/edad.dart';

void main() {
  const ruta = 'lib/datos/firestore/consentimientos.dart';
  final fuente = File(ruta).readAsStringSync();

  /// Sin comentarios: lo que se comprueba es el código. Este archivo nombra
  /// `necesitaAcudiente` en su cabecera para explicar por qué existe, y eso no
  /// debería hacer pasar la prueba que vigila que se llame de verdad.
  String soloCodigo(String texto) => texto
      .split('\n')
      .where((linea) => !linea.trimLeft().startsWith('///'))
      .where((linea) => !linea.trimLeft().startsWith('//'))
      .join('\n');

  final puedeSalir = soloCodigo(
    fuente.substring(
      fuente.indexOf('Future<bool> puedeSalir'),
      fuente.indexOf('Future<bool> _necesitaAcudiente'),
    ),
  );

  // Solo `_necesitaAcudiente`, hasta donde empieza `_preguntarAlServidor`:
  // ese tiene su propio `on FirebaseException` y devuelve `false`, por su
  // propia razón. Sin acotarlo, el `lastIndexOf` de abajo caía en el suyo.
  final mira = soloCodigo(
    fuente.substring(
      fuente.indexOf('Future<bool> _necesitaAcudiente'),
      fuente.indexOf('Future<bool> _preguntarAlServidor'),
    ),
  );

  group('se pudo leer la fuente', () {
    test('el archivo está y tiene los dos métodos', () {
      // El control que sostiene el archivo: sin esto, todo lo de abajo pasaría
      // sobre cadenas vacías.
      expect(fuente, isNotEmpty, reason: 'no se pudo leer $ruta');
      expect(puedeSalir, isNotEmpty);
      expect(mira, isNotEmpty);
    });
  });

  group('la edad se pregunta, y se pregunta primero', () {
    test('`puedeSalir` consulta si hace falta acudiente', () {
      // **La línea por la que existe este archivo.**
      expect(puedeSalir, contains('_necesitaAcudiente('));
    });

    test('y lo hace antes de mirar los consentimientos', () {
      // El orden no es estético: preguntar primero por el consentimiento y
      // luego por la edad daría el mismo resultado pero gastando una lectura
      // de una colección que para una adulta nunca va a tener nada.
      expect(
        puedeSalir.indexOf('_necesitaAcudiente('),
        lessThan(puedeSalir.indexOf('coleccionConsentimientos')),
      );
    });

    test('quien no necesita acudiente pasa sin más', () {
      final tras = puedeSalir.substring(
        puedeSalir.indexOf('_necesitaAcudiente('),
      );
      expect(tras, contains('return true;'));
    });

    test('y la respuesta la da el dominio, no un cálculo nuevo', () {
      // Dos sitios que deciden quién es menor son dos sitios donde
      // equivocarse, y `edad.dart` existe precisamente para que haya uno.
      expect(mira, contains('necesitaAcudiente('));
      expect(mira, contains('declaraSerMayorDeEdad:'));
      expect(
        mira,
        isNot(contains('18')),
        reason: 'la mayoría de edad vive en `edad.dart`, no aquí',
      );
    });
  });

  group('la duda sigue reteniendo', () {
    test('si no se puede leer su ficha, hace falta acudiente', () {
      final tras = mira.substring(mira.lastIndexOf('on FirebaseException'));
      expect(
        tras.substring(0, tras.indexOf('}')),
        contains('return true;'),
        reason:
            'devolver `false` aquí dejaría salir los datos de una menor cuya '
            'ficha no se pudo leer, que es el error que no se arregla',
      );
    });

    test('CONTROL: y sin ficha legible, el dominio dice que sí hace falta', () {
      // Esto sí se ejecuta: es la regla de verdad, y sostiene lo de arriba.
      // Sin este control, el cerrojo de la fuente vigilaría un `return true`
      // sin que nadie compruebe que `true` es la respuesta correcta.
      expect(
        necesitaAcudiente(
          nacimiento: null,
          declaraSerMayorDeEdad: null,
          referencia: DateTime(2026, 12, 7),
        ),
        isTrue,
      );
    });

    test('CONTROL: una adulta con fecha NO necesita acudiente', () {
      // La otra mitad: sin esto, la puerta podría retener a todo el mundo y
      // las pruebas de arriba seguirían en verde.
      expect(
        necesitaAcudiente(
          nacimiento: DateTime(1999, 8, 5),
          declaraSerMayorDeEdad: null,
          referencia: DateTime(2026, 12, 7),
        ),
        isFalse,
      );
    });

    test('CONTROL: y una menor sí', () {
      expect(
        necesitaAcudiente(
          nacimiento: DateTime(2014, 5, 19),
          declaraSerMayorDeEdad: null,
          referencia: DateTime(2026, 12, 7),
        ),
        isTrue,
      );
    });
  });
}
