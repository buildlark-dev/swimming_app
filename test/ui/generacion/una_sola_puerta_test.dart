/// Desde el generador se llega a la MISMA puerta, no a una copia (T007, 017).
///
/// **Escrito antes de la puerta.** Es el candado central de la feature: lo que
/// la 017 añade es una entrada, no un motor. Un camino que construyera su
/// propia pantalla de estructura sería una segunda metodología en cuanto las
/// dos empezaran a divergir, y divergen siempre.
///
/// **Lo que mide, y por qué así.** No busca un título ni un texto: busca que el
/// generador **no navegue por su cuenta** y que lo que haga sea invocar el
/// mismo `alEmpezarUnMacrociclo` que ya usa la lista de nadadores. El candado
/// de la lista de nadadores de la 018 falló tres veces por mirar lo que no
/// era —el tipo dentro de un `FutureBuilder`, la clave en los 220 caracteres
/// siguientes, el constructor contado como sitio de construcción— y su propio
/// control las cazó las tres. Aquí se mira la llamada, que es el hecho.
///
/// Su control (T008) hace que el generador se construya su propia pantalla y
/// esta prueba tiene que caerse.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/ui/generacion/pantalla_peticion.dart';
import 'package:natacion_app/ui/tema/tema.dart';

void main() {
  const ana = Nadador(
    id: 'n-ana',
    nombre: 'Ana María Restrepo',
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '200 Libre',
  );

  final biblioteca = Biblioteca.desdeJson(
    jsonDecode(File('assets/biblioteca/ejercicios.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  Future<void> abrir(
    WidgetTester tester, {
    void Function(Nadador, PeticionGeneracion)? alPedirMacrociclo,
    List<Nadador> nadadores = const [ana],
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: Tema.claro(),
        home: PantallaPeticion(
          biblioteca: biblioteca,
          alGenerar: (_) {},
          cargarNadadores: () async => nadadores,
          alPedirMacrociclo: alPedirMacrociclo,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('T007 — la puerta es una sola', () {
    testWidgets('el generador no empuja ninguna ruta por su cuenta', (
      tester,
    ) async {
      // **Esta es la mitad que importa.** Si el generador navegara él mismo,
      // tendría que decidir qué pantalla construir, y ahí nace la segunda.
      // Delega en quien tiene los repositorios, que es el HUB, igual que la
      // lista de nadadores.
      Nadador? pedidoPara;
      PeticionGeneracion? conQue;

      await abrir(
        tester,
        alPedirMacrociclo: (ficha, peticion) {
          pedidoPara = ficha;
          conQue = peticion;
        },
      );

      await tester.tap(find.text('El macrociclo'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('peticion-nadador-n-ana')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('peticion-pedir-macrociclo')));
      await tester.pumpAndSettle();

      expect(pedidoPara, isNotNull, reason: 'no llamó a la puerta de siempre');
      expect(pedidoPara!.id, 'n-ana');
      expect(conQue, isNotNull, reason: 'no llevó lo que él ya había escrito');

      // Y nada se empujó encima: la pantalla de petición sigue siendo la que
      // está. Una ruta nueva la habría tapado.
      expect(find.byType(PantallaPeticion), findsOneWidget);
    });

    testWidgets('pedir unos días no llama a la puerta del macrociclo', (
      tester,
    ) async {
      var llamada = false;
      await abrir(tester, alPedirMacrociclo: (_, _) => llamada = true);

      // Sin tocar el alcance, que por defecto son los días.
      expect(find.byKey(const Key('peticion-pedir-macrociclo')), findsNothing);
      expect(llamada, isFalse);
    });

    testWidgets('sin a quién, no se puede pedir', (tester) async {
      // Un macrociclo es de un nadador: `derivarMacrociclo` pide una ficha y
      // `faltasParaElMacrociclo` existe para que no se derive para alguien a
      // quien no se ha modelado. Sin nadador no hay petición que completar.
      await abrir(tester, alPedirMacrociclo: (_, _) {}, nadadores: const []);

      await tester.tap(find.text('El macrociclo'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('peticion-sin-nadadores')), findsOneWidget);
      expect(find.byKey(const Key('peticion-pedir-macrociclo')), findsNothing);
    });
  });
}
