/// **Los setenta llevan implemento declarado, y una marca que falte falla.**
///
/// Hallazgo 10 de la tanda de correcciones. El entrenador clasificó los setenta
/// a mano en `docs/metodologia/clasificacion_de_ejercicios.md` el 2026-12-12, y
/// esa hoja se transcribió al asset sin inferir nada.
///
/// Lo que esta prueba protege no es que los números cuadren: es que **un hueco
/// no pueda parecer una decisión**. Si `Ejercicio.desdeJson` rellenara a nulo
/// el ejercicio sin clasificar, una clasificación a medias parecería terminada
/// y el generador escribiría planes sin implementos sin que nada avisara. Es la
/// forma de defecto que esta tanda recoge ocho veces: un valor ausente que se
/// confunde con un valor dado.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';

void main() {
  final crudo =
      jsonDecode(File('assets/biblioteca/ejercicios.json').readAsStringSync())
          as Map<String, dynamic>;
  final biblioteca = Biblioteca.desdeJson(crudo);

  group('T065 — los setenta están clasificados', () {
    test('son setenta', () {
      expect(biblioteca.cantidad, 70);
    });

    test('todos declaran la clave, ninguno la trae por omisión', () {
      // Se mira el JSON y no el objeto: el objeto no puede distinguir «nulo
      // porque él dijo que no lleva» de «nulo porque nadie lo marcó», y esa es
      // precisamente la distinción que importa.
      final sinClave = (crudo['ejercicios'] as List)
          .cast<Map<String, dynamic>>()
          .where((e) => !e.containsKey('implemento'))
          .map((e) => e['nombre']);

      expect(
        sinClave,
        isEmpty,
        reason:
            'una marca que falte se arregla en la hoja y se transcribe, no se '
            'rellena en el código',
      );
    });

    test('y el reparto es el de su hoja: 31 aletas, 3 palas, 36 ninguno', () {
      // Las cifras son suyas y están aquí para que una transcripción que se
      // desvíe se vea. Si él cambia la hoja, esto falla y hay que venir a
      // poner las nuevas, que es lo correcto: un cambio de datos suyos debe
      // notarse.
      final conAletas = biblioteca.todos.where(
        (e) => e.implemento == Implemento.aletas,
      );
      final conPalas = biblioteca.todos.where(
        (e) => e.implemento == Implemento.palas,
      );
      final sinNada = biblioteca.todos.where((e) => e.implemento == null);

      expect(conAletas, hasLength(31));
      expect(conPalas, hasLength(3));
      expect(sinNada, hasLength(36));
    });

    test('la excepción del pecho está en sus marcas, no en el código', () {
      // `FLECHA` existe en cuatro estilos y él la marcó con aletas en tres y
      // sin nada en pecho. Aplicó su propia excepción a mano, ejercicio por
      // ejercicio. Esto lo deja medido: si alguien «mejorara» los datos
      // uniformando FLECHA, se vería.
      final flechas = biblioteca.todos.where((e) => e.nombreBase == 'FLECHA');

      expect(flechas, hasLength(greaterThan(1)));
      for (final flecha in flechas) {
        expect(
          flecha.implemento,
          flecha.estilo.nombre == 'Pecho' ? isNull : Implemento.aletas,
          reason: 'FLECHA en ${flecha.estilo.nombre}',
        );
      }
    });

    test('ningún ejercicio de pecho lleva aletas', () {
      // La consecuencia de lo de arriba, mirada desde el otro lado. No lo
      // impone ninguna regla: lo decidió él en las diez filas de Pecho.
      for (final ejercicio in biblioteca.todos) {
        if (ejercicio.estilo.nombre != 'Pecho') continue;
        expect(ejercicio.implemento, isNot(Implemento.aletas));
      }
    });
  });

  group('T065 — y un hueco no se confunde con una decisión', () {
    test('sin la clave, la carga falla y dice de qué ejercicio', () {
      expect(
        () => Ejercicio.desdeJson(const {
          'nombre': 'SIN CLASIFICAR',
          'estilo': 'Libre',
        }),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'el mensaje',
            allOf(contains('SIN CLASIFICAR'), contains('clasificacion')),
          ),
        ),
      );
    });

    test('con la clave en nulo, carga y significa «sin implemento»', () {
      // **El control de la de arriba.** Si fallara también con la clave
      // puesta a nulo, 36 de los setenta serían incargables y la distinción no
      // existiría.
      final ejercicio = Ejercicio.desdeJson(const {
        'nombre': 'DECLARADO SIN NADA',
        'estilo': 'Libre',
        'implemento': null,
      });

      expect(ejercicio.implemento, isNull);
    });

    test('y un implemento que no es de la sección 10 falla', () {
      expect(
        () => Ejercicio.desdeJson(const {
          'nombre': 'RARO',
          'estilo': 'Libre',
          'implemento': 'tabla de patada',
        }),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
