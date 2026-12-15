/// **Una sola definición de «ficha completa»**, y es nombre y categoría.
///
/// Hallazgo 5 de la tanda de correcciones, y el roadmap lo describía mal: lo
/// llamaba «la compuerta pide datos que la propia pantalla iba a llenar». Es
/// peor que eso, porque había **dos** definiciones y ninguna sabía de la otra:
///
/// - `_fichaCompleta`, en la pantalla de la nadadora, exigía categoría y
///   prueba objetivo.
/// - `Nadador.faltas`, en el dominio, exigía nombre, categoría y estilo
///   objetivo.
///
/// Así que la misma ficha estaba completa para él e incompleta para ella, o al
/// revés, según quién preguntara. Es la octava vez que esta forma de defecto
/// aparece en este proyecto: dos fuentes de un mismo hecho y cada lector
/// enterado de una.
///
/// La regla la decidió el entrenador el 2026-12-09: **lo único es nombre y
/// categoría. La prueba objetivo y el estilo objetivo entran en la solicitud
/// del macrociclo, que la nadadora hace en el generador.** Por eso exigirlos
/// en la ficha era circular: las dos primeras preguntas de la pantalla que la
/// compuerta bloqueaba son justamente las que los llenan.
///
/// Los dos campos **siguen existiendo**. Lo que dejan de hacer es declarar una
/// ficha incompleta.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/macrociclo/esqueleto_propuesto.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

import '../../herramientas/lectura_de_lib.dart';

void main() {
  group('T028 — la regla es nombre y categoría', () {
    test('con nombre y categoría, y nada más, la ficha está completa', () {
      const ficha = Nadador(
        id: 'n-ana',
        nombre: 'Ana María Restrepo',
        categoria: Categoria.competitivo,
      );

      expect(
        ficha.faltas,
        isEmpty,
        reason:
            'sin estilo ni prueba objetivo: los pide la solicitud del '
            'macrociclo, no la ficha',
      );
      expect(ficha.estaCompleto, isTrue);
    });

    test('sin nombre, falta el nombre', () {
      const ficha = Nadador(
        id: 'n-x',
        nombre: '',
        categoria: Categoria.competitivo,
      );

      expect(ficha.faltas.map((f) => f.campo), ['nombre']);
    });

    test('sin categoría, falta la categoría', () {
      const ficha = Nadador(id: 'n-x', nombre: 'Ana María Restrepo');

      expect(ficha.faltas.map((f) => f.campo), ['categoria']);
    });

    test('sin ninguno de los dos, se dicen los dos', () {
      // No se calla el segundo. Decir una falta a la vez obliga a volver.
      const ficha = Nadador(id: 'n-x', nombre: '');

      expect(ficha.faltas.map((f) => f.campo), ['nombre', 'categoria']);
    });

    test('ni el estilo ni la prueba objetivo aparecen como falta', () {
      // Esta es la que define el cambio. Antes `estiloObjetivo` estaba aquí
      // con el motivo «sin él no se puede validar la distribución de
      // estilos», y ese motivo es falso: lo mide T031.
      const ficha = Nadador(
        id: 'n-ana',
        nombre: 'Ana María Restrepo',
        categoria: Categoria.competitivo,
      );

      expect(
        ficha.faltas.map((f) => f.campo),
        isNot(contains('estiloObjetivo')),
      );
      expect(
        ficha.faltas.map((f) => f.campo),
        isNot(contains('pruebaObjetivo')),
      );
    });

    test('y cada falta se lee, no es un código', () {
      for (final falta in const Nadador(id: 'n-x', nombre: '').faltas) {
        expect(falta.descripcion.trim(), isNotEmpty);
        expect(falta.descripcion.length, greaterThan(10));
      }
    });
  });

  group('T036 — y el macrociclo sigue exigiendo lo suyo', () {
    // **El lector que contaba con los campos que la regla pierde.**
    //
    // `faltasParaElMacrociclo` heredaba `Nadador.faltas` y le añadía la
    // prueba objetivo. Al encoger la regla del perfil, ese lector habría
    // perdido el estilo objetivo sin que nadie lo pidiera, y la pantalla de
    // estructura habría dejado empezar un macrociclo sin saber hacia qué
    // estilo —modelar la prueba sobre un hueco, que es lo que la regla R3
    // prohíbe—.
    //
    // Así que ahora los declara **él mismo**, en vez de heredarlos. Cuesta
    // dos líneas repetidas y a cambio las dos reglas pueden moverse sin
    // arrastrar a la otra, que es justo lo que no pasó aquí.

    test('sin estilo objetivo no se puede empezar un macrociclo', () {
      const sinEstilo = Nadador(
        id: 'n-ana',
        nombre: 'Ana María Restrepo',
        categoria: Categoria.competitivo,
        pruebaObjetivo: '200 Libre',
      );

      expect(sinEstilo.faltas, isEmpty, reason: 'la ficha sí está completa');
      expect(
        faltasParaElMacrociclo(sinEstilo).map((f) => f.campo),
        contains('estiloObjetivo'),
        reason: 'pero el macrociclo necesita saber hacia qué estilo',
      );
    });

    test('sin prueba objetivo tampoco', () {
      const sinPrueba = Nadador(
        id: 'n-ana',
        nombre: 'Ana María Restrepo',
        categoria: Categoria.competitivo,
        estiloObjetivo: Estilo.libre,
      );

      expect(sinPrueba.faltas, isEmpty);
      expect(
        faltasParaElMacrociclo(sinPrueba).map((f) => f.campo),
        contains('pruebaObjetivo'),
      );
    });

    test('con los cuatro, nada falta', () {
      const completa = Nadador(
        id: 'n-ana',
        nombre: 'Ana María Restrepo',
        categoria: Categoria.competitivo,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: '200 Libre',
      );

      expect(faltasParaElMacrociclo(completa), isEmpty);
    });
  });

  // **T035 — y nadie vuelve a escribir una segunda definición.**
  //
  // `pantalla_perfiles.dart` no necesitó ningún cambio: ya decidía por
  // `faltas` en sus tres sitios —la tarjeta, la lista del diálogo y el botón
  // Guardar—, así que al encoger la regla su pantalla y la compuerta de ella
  // quedaron de acuerdo solas. Eso está bien y no es mérito de nadie: la mitad
  // del defecto era que la **otra** pantalla sí se había escrito su propia
  // definición.
  //
  // Lo que este candado vigila es que no vuelva a pasar. La forma exacta que
  // tenía `_fichaCompleta` era `categoria != null && pruebaObjetivo…`: una
  // completitud derivada a mano fuera del dominio.
  group("T035 — y nadie vuelve a escribir una segunda definición", () {
    test('la decisión de completitud vive en un solo archivo', () {
      final archivos = archivosDeLib();
      final conLaRegla = archivos
          .where(
            (a) => RegExp(
              r'categoria\s*[!=]=\s*null[^;]{0,80}pruebaObjetivo',
            ).hasMatch(a.fuente),
          )
          .map((a) => a.ruta);

      expect(
        conLaRegla,
        isEmpty,
        reason:
            'esa es la forma que tenía `_fichaCompleta`: completitud derivada a '
            'mano fuera del dominio. Si hace falta saber si una ficha está '
            'completa, se pregunta a `Nadador.faltas`',
      );
    });

    test('y las dos pantallas que discrepaban deciden por faltas', () {
      final archivos = {for (final a in archivosDeLib()) a.ruta: a.fuente};

      for (final ruta in const [
        'lib/ui/peticion/peticion_del_nadador.dart',
        'lib/ui/nadadores/pantalla_perfiles.dart',
      ]) {
        expect(
          archivos[ruta],
          isNotNull,
          reason: 'si el archivo se movió, este candado deja de medir',
        );
        expect(
          archivos[ruta]!,
          contains('faltas'),
          reason: '$ruta tiene que preguntar, no decidir',
        );
      }
    });
  });
}
