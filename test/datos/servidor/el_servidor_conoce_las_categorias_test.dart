/// El candado del espejo: que el servidor no se quede atrás.
///
/// **Esto existe porque `demostracion.ts` duplica cinco filas de la
/// metodología.** `confirmarEstructura` tiene que negar dos cosas que solo se
/// pueden saber mirando la categoría —una fase ATR donde el motor no la admite,
/// y una frecuencia que no es la suya— y la fuente de verdad de las dos está
/// aquí, en Dart, donde vive la metodología.
///
/// La alternativa era dejar las dos comprobaciones al cliente del entrenador.
/// Entonces una llamada hecha a mano podría guardar una estructura que el motor
/// se niega a componer, y el fallo le saldría **a ella** al elegirla, no **a
/// él** al firmarla.
///
/// Así que se duplica, y la duplicación se mide. Es el mismo recurso tosco que
/// `contrato_con_el_servidor_test.dart` usó para un fallo que ninguna otra
/// prueba podía ver: leer el código del servidor y comprobar que dice lo mismo.
///
/// **Si esta prueba falla, el espejo está mal, no la prueba.** Lo que hay que
/// cambiar es `firebase/functions/src/demostracion.ts`.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/servidor/operaciones.dart';
import 'package:natacion_app/dominio/demostracion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

void main() {
  final servidor = File(
    'firebase/functions/src/demostracion.ts',
  ).readAsStringSync();

  /// Las filas del espejo, tal como están escritas allí.
  final filas = <String, ({bool usaAtr, int sesionesPorSemana})>{};
  final bloque = servidor.substring(
    servidor.indexOf('LAS_CATEGORIAS'),
    servidor.indexOf('LAS_FASES'),
  );
  final patron = RegExp(
    r'(\w+):\s*\{\s*usaAtr:\s*(true|false),\s*sesionesPorSemana:\s*(\d+)\s*\}',
  );
  for (final coincidencia in patron.allMatches(bloque)) {
    filas[coincidencia.group(1)!] = (
      usaAtr: coincidencia.group(2) == 'true',
      sesionesPorSemana: int.parse(coincidencia.group(3)!),
    );
  }

  group('el espejo de las categorías', () {
    test('se pudo leer, y tiene las cinco', () {
      // **El control que sostiene todo lo demás.** Si el patrón dejara de
      // encontrar nada —porque alguien reescribió el bloque de otra forma—, las
      // comparaciones de abajo pasarían sobre un mapa vacío y esta prueba no
      // diría nada.
      expect(
        filas,
        isNotEmpty,
        reason:
            'no se pudo leer `LAS_CATEGORIAS` de demostracion.ts: si el bloque '
            'cambió de forma, hay que arreglar este patrón, no borrarlo',
      );
      expect(filas.length, Categoria.values.length);
    });

    test('las cinco son las mismas, con el mismo nombre', () {
      // Añadir una categoría en Dart y no aquí haría que el servidor negara
      // toda estructura de la nueva, con un «esa categoría no existe».
      expect(filas.keys.toSet(), Categoria.values.map((c) => c.name).toSet());
    });

    for (final categoria in Categoria.values) {
      test('${categoria.name}: usaAtr y sesionesPorSemana coinciden', () {
        final fila = filas[categoria.name];
        expect(fila, isNotNull, reason: 'al servidor le falta esta categoría');
        expect(
          fila!.usaAtr,
          categoria.usaAtr,
          reason:
              'el servidor cree otra cosa sobre si ${categoria.nombre} usa ATR',
        );
        expect(
          fila.sesionesPorSemana,
          categoria.sesionesPorSemana,
          reason:
              'el servidor cree que ${categoria.nombre} entrena otro número de '
              'veces por semana',
        );
      });
    }
  });

  group('el resto del vocabulario que el servidor repite', () {
    test('las fases ATR son las tres', () {
      final declaradas = RegExp(r"'(\w+)'")
          .allMatches(
            servidor.substring(
              servidor.indexOf('LAS_FASES'),
              servidor.indexOf('LOS_ESTILOS'),
            ),
          )
          .map((m) => m.group(1)!)
          .toSet();

      expect(declaradas, isNotEmpty, reason: 'no se pudo leer `LAS_FASES`');
      expect(declaradas, FaseAtr.values.map((f) => f.name).toSet());
    });

    test('los estilos son los seis', () {
      final declarados = RegExp(r"'(\w+)'")
          .allMatches(
            servidor.substring(
              servidor.indexOf('LOS_ESTILOS'),
              servidor.indexOf('export interface ConfirmacionGuardada'),
            ),
          )
          .map((m) => m.group(1)!)
          .toSet();

      expect(declarados, isNotEmpty, reason: 'no se pudo leer `LOS_ESTILOS`');
      expect(declarados, Estilo.values.map((e) => e.name).toSet());
    });

    test('el cupo de tres es el mismo número en los dos lados', () {
      // Si el servidor dejara entrar cuatro, el dominio devolvería
      // `NoHaySuficientes(4)` y la demostración no se ofrecería a nadie de esa
      // categoría: el catálogo equivocado por el otro lado sigue equivocado.
      final declarado = RegExp(
        r'estructurasPorCategoria\s*=\s*(\d+)',
      ).firstMatch(servidor);

      expect(declarado, isNotNull, reason: 'no se pudo leer el cupo');
      expect(int.parse(declarado!.group(1)!), estructurasQueHacenFalta);
    });
  });

  group('el cuerpo que se manda es el que se lee', () {
    // **El otro fallo que ninguna otra prueba podía ver.** El cliente mandaba
    // los datos del acudiente sueltos y el servidor los esperaba anidados; diez
    // pruebas pasaban porque los dobles implementan la interfaz de Dart, no el
    // cable. Esto es lo mismo para la operación octava.
    final llamada = servidor.substring(
      servidor.indexOf('export const confirmarEstructura'),
    );

    final cuerpo = cuerpoDeConfirmacion(
      categoria: 'precompetitivo',
      componenteAcentuado: 'Base aerobia',
      faseAtr: 'acumulacion',
      titulo: 'Un mes de fondo',
      paraQueSirve: 'Para aguantar más.',
      estiloObjetivo: 'libre',
      pruebaObjetivo: '200 Libre',
      diasPorSemana: 3,
      duracionSesionMinutos: 90,
      versionMetodologia: '3.6.0',
      reemplazaA: null,
    );

    test('se pudo leer la llamada del servidor', () {
      expect(llamada, isNotEmpty);
      expect(llamada, contains("datos['categoria']"));
    });

    for (final clave in [
      'categoria',
      'componenteAcentuado',
      'faseAtr',
      'titulo',
      'paraQueSirve',
      'estiloObjetivo',
      'pruebaObjetivo',
      'diasPorSemana',
      'duracionSesionMinutos',
      'versionMetodologia',
      'reemplazaA',
    ]) {
      test('el servidor desempaqueta `$clave`', () {
        expect(
          cuerpo.containsKey(clave),
          isTrue,
          reason: 'el cliente dejó de mandar `$clave`',
        );
        expect(
          llamada,
          contains("datos['$clave']"),
          reason: 'el servidor no lee `$clave` de la petición',
        );
      });
    }

    test('y no manda la firma, que es del servidor', () {
      // Garantía S2. No tener dónde ponerla es más firme que acordarse de no
      // ponerla, y aquí se comprueba que no hay dónde.
      expect(cuerpo.containsKey('confirmadaPor'), isFalse);
      expect(cuerpo.containsKey('confirmadaEn'), isFalse);
      expect(cuerpo.containsKey('version'), isFalse);
      expect(cuerpo.containsKey('vigente'), isFalse);
      expect(llamada, isNot(contains("datos['confirmadaPor']")));
      expect(llamada, isNot(contains("datos['confirmadaEn']")));
    });

    test('el cliente no manda nada que el servidor no lea', () {
      // Al revés que las de arriba: un campo que el cliente manda y el
      // servidor ignora es un ajuste que el entrenador cree que hizo.
      for (final clave in cuerpo.keys) {
        expect(
          llamada,
          contains("datos['$clave']"),
          reason: 'el servidor ignora `$clave`, que el cliente sí manda',
        );
      }
    });
  });
}
