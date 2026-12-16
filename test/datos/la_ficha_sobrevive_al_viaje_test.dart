/// US2 de la 023 — lo que el alta guarda, la app lo lee (sus hallazgos 9 y 1-b).
///
/// Sus palabras, del recorrido del 2026-12-15:
///
/// > con otra cuenta de prueba perteneciente a una comunidad no pude solicitar
/// > entrenamiento porque aparece el diálogo que "A tu ficha le falta algo, tu
/// > entrenador debe completar tu categoría" y eso se supone lo resuelve el
/// > alta.
///
/// Y lo resolvía. El alta pregunta la categoría, no deja avanzar sin ella, y
/// el servidor la escribe. Lo que falla es **leerla**: se guarda el nombre del
/// enum (`iniciacion`) y se busca el nombre que se muestra (`Iniciación`).
///
/// ## Por qué esto recorre TODAS las categorías
///
/// Porque dos de las cinco sobreviven por casualidad de cómo se escriben:
/// «precompetitivo» y «competitivo» se llaman igual de las dos maneras. Una
/// prueba hecha con cualquiera de ellas habría pasado contra el código roto
/// durante todo este tiempo. Eso es el FR-003, y está medido en T018.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/datos/serializacion.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

void main() {
  group('T017 — la categoría sobrevive, las cinco', () {
    test('lo que el alta guarda se lee de vuelta', () {
      final perdidas = <String>[];

      for (final categoria in Categoria.values) {
        // Exactamente lo que `estado_alta.dart:365` manda al servidor y lo que
        // `perfil.ts:157` escribe en la ficha: el nombre del enum.
        final leida = nadadorDesdeJson({
          'nombre': 'Quien sea',
          'categoria': categoria.name,
        });

        if (leida.categoria != categoria) {
          perdidas.add('${categoria.name} → ${leida.categoria}');
        }
      }

      expect(
        perdidas,
        isEmpty,
        reason: 'el alta las guardó y la app no supo leerlas: $perdidas',
      );
    });

    test('y la escritura que usa el propio Dart también', () {
      // `serializacion.dart:565` escribe `categoria.nombre`. Las dos escrituras
      // tienen que leerse, porque las dos existen en los datos de hoy.
      for (final categoria in Categoria.values) {
        final leida = nadadorDesdeJson({
          'nombre': 'Quien sea',
          'categoria': categoria.nombre,
        });
        expect(leida.categoria, categoria);
      }
    });

    test('lo que no es ninguna de las dos sigue siendo nada', () {
      // **Tolerar dos escrituras no es tolerar cualquier cosa.** Sin esto,
      // «arreglarlo» devolviendo la primera categoría ante cualquier texto
      // pasaría las dos pruebas de arriba.
      final leida = nadadorDesdeJson({
        'nombre': 'Quien sea',
        'categoria': 'cualquier cosa',
      });
      expect(leida.categoria, isNull);
    });
  });

  group('T017b — y el mismo defecto en el estilo', () {
    test('todos los estilos sobreviven al viaje', () {
      // `Estilo.combinado` se muestra como «CI». Se guarda «combinado» y se
      // busca «ci»: el mismo defecto, en un segundo enum, encontrado por mirar
      // qué más se guardaba igual mientras se arreglaba la categoría.
      final perdidos = <String>[];

      for (final estilo in Estilo.values) {
        final leido = nadadorDesdeJson({
          'nombre': 'Quien sea',
          'estiloObjetivo': estilo.name,
        });
        if (leido.estiloObjetivo != estilo) {
          perdidos.add('${estilo.name} → ${leido.estiloObjetivo}');
        }
      }

      expect(perdidos, isEmpty, reason: 'estilos que no vuelven: $perdidos');
    });

    test('y las abreviaturas de su notación siguen funcionando', () {
      // `L`, `E`, `P`, `M`, `CI` son las que él escribe en su hoja. Ampliar lo
      // que se acepta no puede quitar lo que ya se aceptaba.
      expect(Estilo.porNombre('L'), Estilo.libre);
      expect(Estilo.porNombre('CI'), Estilo.combinado);
      expect(Estilo.porNombre('crol'), Estilo.libre);
    });
  });

  group('T037 — la fecha de nacimiento alcanza los derechos de la Ley 1581', () {
    test('lo que ella se descarga la lleva', () async {
      // **Principio V, señalado en el Constitution Check de esta feature.** La
      // fecha de nacimiento es un dato personal nuevo sobre una menor. Un dato
      // al que los derechos de la Ley 1581 no llegan los hace parciales, así
      // que esto se comprueba en vez de darse por hecho.
      final repositorio = RepositorioNadadoresMemoria();
      final id = await repositorio.guardar(
        Nadador(
          nombre: 'Lucía Mesa',
          categoria: Categoria.iniciacion,
          fechaNacimiento: DateTime(2018, 9, 2),
        ),
      );

      final exportado = await repositorio.exportar(id);
      expect(exportado['fechaNacimiento'], '2018-09-02');
    });

    test('y al borrarla, se va con ella', () async {
      final repositorio = RepositorioNadadoresMemoria();
      final id = await repositorio.guardar(
        Nadador(nombre: 'Lucía Mesa', fechaNacimiento: DateTime(2018, 9, 2)),
      );

      await repositorio.eliminar(id);

      expect(await repositorio.obtener(id), isNull);
      await expectLater(
        repositorio.exportar(id),
        throwsA(isA<FalloDeDatos>()),
        reason: 'si se puede exportar lo borrado, no se borró',
      );
    });

    test('y la escriben igual el cliente y el servidor', () {
      // T038: `corregirPerfilDe` también escribe esta fecha en la ficha, con
      // merge, para que corregir un nombre no borre la categoría que él puso.
      // Son dos escritores del mismo hecho, que es la forma de defecto que
      // esta tanda lleva cerrando, así que hay que fijar que **coinciden**: el
      // servidor escribe la cadena que recibe, `AAAA-MM-DD`, y el Dart le
      // corta la hora a propósito para producir exactamente eso.
      final escrito = nadadorAJson(
        Nadador(nombre: 'Quien sea', fechaNacimiento: DateTime(2018, 9, 2)),
      );
      expect(escrito['fechaNacimiento'], '2018-09-02');
      expect(escrito['fechaNacimiento'], isNot(contains('T')));
    });
  });
}
