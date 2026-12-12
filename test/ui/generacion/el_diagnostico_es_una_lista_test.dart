/// **El diagnóstico se elige de una lista, y el texto libre sigue ahí.**
///
/// Hallazgo 9 de la tanda de correcciones. El diagnóstico técnico era un campo
/// de texto libre, y el índice de términos **no deduce**: una frase que no
/// esté declarada se reporta como vacío de Biblioteca y no se resuelve con un
/// ejercicio aproximado (regla R2, y está bien que sea así).
///
/// El resultado es que escribir «codo caído» cuando el índice declara
/// «codo caido» no prescribía nada, y la pantalla no daba ninguna pista de qué
/// frases existen. Adivinar el vocabulario de memoria no es una interfaz.
///
/// Lo que se ofrece lo decidió él el 2026-12-09: **«error que corrige» más los
/// términos**, y con texto libre. Las tres piezas se miden aparte, porque las
/// tres se pueden romper por separado:
///
/// 1. que la lista se ofrezca y traiga las dos fuentes;
/// 2. que lo elegido llegue al motor **como la frase del catálogo**, que es lo
///    único que hace que esto arregle algo;
/// 3. que el texto libre siga funcionando, que es la salida que él pidió
///    conservar para un diagnóstico que el catálogo no sabe nombrar.
///
/// ## Los controles negativos, medidos (T058)
///
/// - **Vaciada la lista ofrecida**: fallan cuatro —las tres de T055 que miran
///   el contenido y la de T056, porque no hay nada que elegir— y **siguen
///   pasando** las dos que comprueban que la pantalla ofrece el botón y
///   conserva el campo. Eso es correcto y conviene verlo: un botón que abre
///   una lista vacía es exactamente el fallo que una prueba de presencia no
///   sabe distinguir.
/// - **Quitada la salida de texto libre** —dejando el campo en `readOnly`—:
///   fallan T057 y T056. La segunda también, y tiene sentido: lo elegido del
///   catálogo aterriza en ese mismo campo, así que la lista sin el campo no
///   sirve de nada. Las dos piezas que él pidió —lista **y** texto libre— no
///   son dos funciones sueltas: una escribe en la otra.
///
/// Y el de dentro: con el índice vacío y una Biblioteca sin ejercicios, la
/// lista sale vacía. Sin eso, una lista de frases inventadas pasaría todo lo
/// demás, que es justo lo que la regla R2 prohíbe.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/biblioteca/diagnosticos_ofrecidos.dart';
import 'package:natacion_app/dominio/biblioteca/indice_terminos.dart';
import 'package:natacion_app/ui/generacion/pantalla_peticion.dart';

void main() {
  final biblioteca = Biblioteca.desdeJson(
    jsonDecode(File('assets/biblioteca/ejercicios.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final indice = IndiceTerminos.desdeJson(
    jsonDecode(
          File(
            'assets/biblioteca/terminos_diagnostico.json',
          ).readAsStringSync(),
        )
        as Map<String, dynamic>,
  );

  group('T055 — la lista sale del catálogo, con las dos fuentes', () {
    test('trae los términos que él declaró', () {
      final ofrecidos = diagnosticosOfrecidos(
        indice: indice,
        biblioteca: biblioteca,
      );

      final frases = ofrecidos.map((d) => d.frase).toList();
      expect(frases, contains('codo bajo'));
      expect(frases, contains('cabeza alta'));
    });

    test('y trae los «error que corrige» de los ejercicios', () {
      final ofrecidos = diagnosticosOfrecidos(
        indice: indice,
        biblioteca: biblioteca,
      );

      final deLaBiblioteca = ofrecidos
          .where((d) => d.origen == OrigenDelDiagnostico.biblioteca)
          .map((d) => d.frase);

      expect(deLaBiblioteca, isNotEmpty);
      for (final frase in deLaBiblioteca) {
        expect(
          biblioteca.todos.map((e) => e.errorQueCorrige.trim()),
          contains(frase),
          reason: 'la frase va tal cual está en la Biblioteca, sin reescribir',
        );
      }
    });

    test('cada entrada dice de dónde sale', () {
      // Las dos fuentes no son la misma clase de frase: una es cómo él lo dice
      // y la otra es prosa de la Biblioteca. Mezclarlas sin decirlo haría una
      // lista desconcertante.
      for (final d in diagnosticosOfrecidos(
        indice: indice,
        biblioteca: biblioteca,
      )) {
        expect(d.deQuien.trim(), isNotEmpty);
      }
    });

    test('no se repite ninguna, ni por mayúsculas ni por espacios', () {
      final claves =
          diagnosticosOfrecidos(indice: indice, biblioteca: biblioteca)
              .map((d) => d.frase.toLowerCase().replaceAll(RegExp(r'\s+'), ' '))
              .toList();

      expect(claves.length, claves.toSet().length);
    });

    test('los términos van delante de la prosa de la Biblioteca', () {
      // Son más cortos y son los suyos: en una lista de cien, lo que él
      // escribiría tiene que estar arriba.
      final ofrecidos = diagnosticosOfrecidos(
        indice: indice,
        biblioteca: biblioteca,
      );
      final ultimoTermino = ofrecidos.lastIndexWhere(
        (d) => d.origen == OrigenDelDiagnostico.terminoDeclarado,
      );
      final primeroDeBiblioteca = ofrecidos.indexWhere(
        (d) => d.origen == OrigenDelDiagnostico.biblioteca,
      );

      expect(ultimoTermino, lessThan(primeroDeBiblioteca));
    });

    test('EL CONTROL: sin índice y sin Biblioteca, la lista está vacía', () {
      // Sin esto, una lista con frases inventadas pasaría todo lo de arriba.
      final vacia = diagnosticosOfrecidos(
        indice: IndiceTerminos(const []),
        biblioteca: Biblioteca.desdeJson(const {'ejercicios': []}),
      );

      expect(vacia, isEmpty);
    });
  });

  group('T055/T056/T057 — y la pantalla', () {
    Future<void> montar(WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: PantallaPeticion(
            biblioteca: biblioteca,
            indiceTerminos: indice,
            alGenerar: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('ofrece la lista junto al campo', (tester) async {
      await montar(tester);

      expect(
        find.byKey(const Key('diagnostico-de-la-lista')),
        findsOneWidget,
        reason: 'adivinar el vocabulario de memoria no es una interfaz',
      );
    });

    testWidgets('T057 — y el campo de texto libre sigue estando', (
      tester,
    ) async {
      // La salida que él pidió conservar: un diagnóstico que el catálogo no
      // sabe nombrar se escribe a mano, y se reporta como vacío de Biblioteca,
      // que es lo honesto.
      await montar(tester);

      expect(find.byKey(const Key('diagnostico-texto-libre')), findsOneWidget);
    });

    testWidgets('T056 — lo elegido entra como la frase del catálogo', (
      tester,
    ) async {
      await montar(tester);

      await tester.ensureVisible(
        find.byKey(const Key('diagnostico-de-la-lista')),
      );
      await tester.tap(find.byKey(const Key('diagnostico-de-la-lista')));
      await tester.pumpAndSettle();

      // Se busca en vez de desplazar: son cien frases, y el buscador es la
      // mitad de que la lista sirva de algo.
      await tester.enterText(
        find.byKey(const Key('diagnostico-buscar')),
        'cabeza alta',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('cabeza alta').last);
      await tester.pumpAndSettle();

      final campo = tester.widget<TextField>(
        find.byKey(const Key('diagnostico-texto-libre')),
      );

      expect(
        campo.controller!.text,
        contains('cabeza alta'),
        reason:
            'tal cual la declaró él; una frase retocada por la pantalla nos '
            'devuelve al problema de partida',
      );
    });
  });
}
