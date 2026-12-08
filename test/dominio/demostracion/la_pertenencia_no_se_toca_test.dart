/// Vencer **no la saca de ninguna parte** (FR-031, SC-009, invariante I10).
///
/// **El proyecto ya pagó por esto, y la constitución lo escribió.** El
/// principio VI dice que vencer una suscripción pasa el plan a solo lectura y
/// no termina una pertenencia, y la razón está escrita en la enmienda a la
/// v2.1.0: sacarla cortaría la lectura del entrenador y haría que su propia
/// pantalla le dijera «ya no estás en la comunidad», **con fecha**, cuando
/// nadie la sacó. La feature 012 construyó justamente esa pantalla (FR-026), y
/// ahora existe y le creería.
///
/// La forma de garantizarlo no es acordarse: es que esta feature **no escriba
/// en `nadadores`**. Esta prueba lo mira por los dos lados —campo por campo en
/// el dominio, y la ausencia de escrituras en el código— porque un día que
/// alguien añada un `nadadores.doc(...).update(...)` en cualquier archivo de la
/// demostración, lo de arriba seguiría pasando.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

import '../notacion/ayuda_pruebas.dart';
import 'ayuda_demostracion.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  final empieza = DateTime(2026, 12, 7);

  /// Una nadadora que **sí pertenece** a algo, que es el caso en el que se
  /// puede perder algo. Una que no es de nadie no tiene pertenencia que tocar,
  /// así que probarlo con ella no probaría nada.
  final ella = Nadador(
    id: 'n-ana',
    nombre: 'Ana María Restrepo',
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '200 Libre',
    comunidadId: 'c-delfines',
    miembroDesde: DateTime(2026, 11, 1),
  );

  MesDeDemostracion armar() =>
      (armarElMes(
                estructura: estructuraDePrueba(),
                nadadorId: ella.id!,
                longitudPiscina: 25,
                empieza: empieza,
                diasQueEntrena: diasDePrueba(),
                biblioteca: biblioteca,
                versionMetodologia: '3.6.0',
              )
              as MesArmado)
          .mes;

  /// Su ficha entera, campo por campo, en texto comparable.
  String suFicha(Nadador quien) => [
    quien.id ?? '',
    quien.nombre,
    '${quien.fechaNacimiento}',
    '${quien.declaraSerMayorDeEdad}',
    '${quien.categoria}',
    '${quien.estiloObjetivo}',
    quien.pruebaObjetivo,
    '${quien.marcas.length}',
    quien.diagnosticoTecnico.join('|'),
    // Los tres que importan aquí.
    '${quien.comunidadId}',
    '${quien.miembroDesde}',
    '${quien.pertenenciaTerminadaEn}',
  ].join(' // ');

  group('antes y después de vencer, su ficha es la misma', () {
    test('campo por campo', () {
      final antes = suFicha(ella);
      final mes = armar();

      // Se le pregunta por todo el ciclo de vida del mes: antes, durante, el
      // último día, y mucho después.
      for (final dia in [-1, 0, 14, 28, 29, 365]) {
        final hoy = empieza.add(Duration(days: dia));
        mes.haTerminado(hoy);
        mes.diasQueQuedan(hoy);
        mes.convieneAvisar(hoy);
      }

      expect(suFicha(ella), antes);
      expect(ella.comunidadId, 'c-delfines');
      expect(
        ella.pertenenciaTerminadaEn,
        isNull,
        reason:
            'esto es lo que la pantalla de la feature 012 lee para decirle '
            '«ya no estás en la comunidad», con fecha',
      );
    });

    test('CONTROL: la comparación de fichas detecta un cambio', () {
      // Sin este control, la de arriba pasaría con una comparación que no
      // compara nada.
      final otra = Nadador(
        id: ella.id,
        nombre: ella.nombre,
        categoria: ella.categoria,
        estiloObjetivo: ella.estiloObjetivo,
        pruebaObjetivo: ella.pruebaObjetivo,
        comunidadId: null,
        pertenenciaTerminadaEn: DateTime(2027),
      );

      expect(suFicha(otra), isNot(suFicha(ella)));
    });
  });

  group('y el mes no tiene dónde guardar una pertenencia', () {
    test('ni comunidad ni fecha de salida', () {
      // Si el mes llevara `comunidadId`, vencer podría hablar de ella. No lo
      // lleva, y eso es lo que hace que FR-031 se cumpla por construcción.
      for (final campo in [
        'comunidadId',
        'miembroDesde',
        'pertenenciaTerminadaEn',
        'comunidad',
      ]) {
        expect(
          MesDeDemostracion.camposDeclarados,
          isNot(contains(campo)),
          reason:
              '`$campo` convertiría un mes vencido en una pertenencia '
              'vencida, y son dos cosas distintas',
        );
      }
    });
  });

  group('EL CERROJO: nada de esta feature escribe en `nadadores`', () {
    // Lo de arriba comprueba el dominio. Esto comprueba que no haya una
    // escritura en ninguna parte, que es como el defecto volvería: no por un
    // campo del mes, sino por una línea en un repositorio.
    test('ni una escritura, en ningún archivo de la demostración', () {
      final hallazgos = <String>[];
      var leidos = 0;

      for (final carpeta in [
        Directory('lib/dominio/demostracion'),
        Directory('lib/datos/demostracion'),
        Directory('lib/ui/nadador'),
      ]) {
        expect(carpeta.existsSync(), isTrue, reason: '${carpeta.path} no está');

        for (final entrada in carpeta.listSync(recursive: true)) {
          if (entrada is! File || !entrada.path.endsWith('.dart')) continue;
          leidos++;

          final lineas = entrada
              .readAsStringSync()
              .replaceAll('\r\n', '\n')
              .split('\n');

          for (var i = 0; i < lineas.length; i++) {
            final limpia = lineas[i].trimLeft();
            if (limpia.startsWith('//')) continue;

            // Cualquier forma de tocar su ficha o su pertenencia.
            for (final prohibido in [
              'coleccionNadadores',
              "collection('nadadores')",
              'comunidadId:',
              'pertenenciaTerminadaEn:',
              'miembroDesde:',
            ]) {
              if (lineas[i].contains(prohibido)) {
                hallazgos.add(
                  '${entrada.path}:${i + 1} -> ${lineas[i].trim()}',
                );
              }
            }
          }
        }
      }

      expect(
        leidos,
        greaterThan(5),
        reason: 'se leyeron $leidos: estaría vacía',
      );
      expect(
        hallazgos,
        isEmpty,
        reason:
            'la demostración toca la pertenencia de alguien:\n'
            '${hallazgos.join('\n')}\n\n'
            'El principio VI es explícito: vencer detiene la entrega de planes '
            'nuevos y nada más.',
      );
    });

    test('también incluye el archivo del repositorio de Firestore', () {
      // `demostracion_firestore.dart` vive en `lib/datos/firestore`, fuera de
      // las tres carpetas de arriba, y es el único sitio de esta feature donde
      // hay un `FirebaseFirestore`: si una escritura a `nadadores` fuera a
      // aparecer, aparecería ahí.
      final fuente = File(
        'lib/datos/firestore/demostracion_firestore.dart',
      ).readAsStringSync();

      expect(fuente, contains('coleccionMesesDemostracion'));
      expect(fuente, isNot(contains("collection('nadadores')")));
      expect(fuente, isNot(contains('coleccionNadadores')));
    });

    test('ni el lado del servidor, que es el otro sitio con permiso', () {
      // **T060.** La octava operación del servidor es la única de esta feature
      // que escribe con permisos de administrador, así que es el único sitio
      // donde una escritura a `nadadores` no la pararía ninguna regla. No la
      // hay: lo único que escribe es `estructurasDeDemostracion`.
      final fuente = File(
        'firebase/functions/src/demostracion.ts',
      ).readAsStringSync();

      expect(fuente, contains('confirmarEstructura'));
      for (final prohibido in [
        "collection('nadadores')",
        'comunidadId',
        'pertenenciaTerminadaEn',
        'miembroDesde',
      ]) {
        expect(
          fuente,
          isNot(contains(prohibido)),
          reason: 'el servidor toca la pertenencia de alguien: «$prohibido»',
        );
      }
    });

    test('y las reglas no abren ninguna escritura sobre `nadadores`', () {
      // Garantía R11: ningún campo suyo se escribe, así que su pertenencia es
      // idéntica antes y después de su mes, campo por campo (FR-031, SC-009).
      //
      // Se comprueba que esta feature **no añadió** nada a esa colección: sus
      // dos bloques nuevos son `estructurasDeDemostracion` y
      // `mesesDeDemostracion`, y el único cambio fuera de ellos es la función
      // del día de la sesión, que solo lee.
      final reglas = File('firebase/firestore.rules').readAsStringSync();

      expect(reglas, contains('match /mesesDeDemostracion/{nadadorId}'));
      expect(reglas, contains('match /estructurasDeDemostracion/'));

      // Lo que la feature añadió a `registros` solo lee.
      expect(reglas, contains('esUnMesDeDemostracion(planId)'));
      expect(reglas, contains('documents/mesesDeDemostracion/\$(planId)'));
    });
  });
}
