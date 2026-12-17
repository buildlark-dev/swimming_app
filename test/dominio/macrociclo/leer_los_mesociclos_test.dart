/// Un mesociclo que no se lee no desaparece del macrociclo.
///
/// **Los dos defectos que la US2 de la 024 encontró midiendo**, y el segundo es
/// el peor de los dos:
///
/// 1. `if (macrociclo == null) return;` — el macrociclo no se podía leer y el
///    botón no hacía nada. Una pulsación indistinguible de una que no registró.
/// 2. `if (plan != null) mesociclos.add(plan);` — un mesociclo que no se podía
///    leer **desaparecía**. Cuatro se enseñaban como tres, numerados del uno al
///    tres, sin que faltara nada en pantalla.
///
/// El segundo no esconde un fallo: da una respuesta verosímil y falsa. Un hueco
/// se nota; una respuesta completa y equivocada, no.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/macrociclo/leer_los_mesociclos.dart';
import 'package:natacion_app/dominio/macrociclo/macrociclo.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

import '../../ui/macrociclo/ayuda_macrociclo.dart';

/// Un repositorio que devuelve lo que se le diga, y revienta donde se le diga.
class _Planes implements RepositorioPlanes {
  _Planes(this._porId, {this.revientan = const <String>{}});

  final Map<String, Plan> _porId;
  final Set<String> revientan;

  @override
  Future<Plan?> obtener(String id) async {
    if (revientan.contains(id)) throw const FalloDeDatos('no se pudo leer');
    return _porId[id];
  }

  @override
  Future<List<Plan>> listar({Categoria? categoria, EstadoPlan? estado}) async =>
      _porId.values.toList();

  @override
  Future<String> guardarBorrador(Plan plan) async => throw UnimplementedError();
  @override
  Future<void> guardarAprobado(Plan plan, Map<String, dynamic> a) async =>
      throw UnimplementedError();
  @override
  Future<void> publicar(String id) async => throw UnimplementedError();
  @override
  Future<Plan> crearVersionDesde(String id) async => throw UnimplementedError();
  @override
  Future<Map<String, dynamic>> exportar(String id) async =>
      throw UnimplementedError();
  @override
  Future<void> borrar(String id) async => throw UnimplementedError();
}

Plan mesociclo(String id) => Plan(
  id: id,
  nombre: 'Mesociclo $id',
  categoria: Categoria.precompetitivo,
  estiloObjetivo: Estilo.libre,
  macrocicloId: 'mc-1',
);

Macrociclo deCuatro() => Macrociclo(
  id: 'mc-1',
  nadadorId: 'n-ana',
  nombre: 'Hacia el Departamental',
  estructura: estructuraDePrueba(),
  mesociclos: const ['p1', 'p2', 'p3', 'p4'],
  fechaDeCompetencia: DateTime(2026, 6, 1),
  versionMetodologia: '3.6.0',
);

void main() {
  group('cuando todo se lee', () {
    test('vuelven los cuatro y no falla ninguno', () async {
      final leido = await leerLosMesociclos(
        macrociclo: deCuatro(),
        planes: _Planes({
          for (final id in ['p1', 'p2', 'p3', 'p4']) id: mesociclo(id),
        }),
      );

      expect(leido.leidos.length, 4);
      expect(leido.noSeLeyeron, isEmpty);
      expect(leido.hayAlgunoSinLeer, isFalse);
    });
  });

  group('cuando uno no se lee', () {
    test('el que revienta queda señalado por su posición', () async {
      final leido = await leerLosMesociclos(
        macrociclo: deCuatro(),
        planes: _Planes(
          {
            for (final id in ['p1', 'p2', 'p3', 'p4']) id: mesociclo(id),
          },
          revientan: const {'p2'},
        ),
      );

      // **Esta es la línea que el defecto no permitía escribir.** Antes el
      // segundo desaparecía y el resultado era una lista de tres que parecía
      // completa.
      expect(leido.noSeLeyeron, {1});
      expect(leido.hayAlgunoSinLeer, isTrue);
      expect(leido.leidos.length, 3);
    });

    test('y uno que simplemente no está cuenta igual', () async {
      final leido = await leerLosMesociclos(
        macrociclo: deCuatro(),
        planes: _Planes({
          for (final id in ['p1', 'p3', 'p4']) id: mesociclo(id),
        }),
      );

      // Desde fuera es el mismo hecho: el mesociclo que el macrociclo señala
      // no está delante. Dos mensajes para un solo hecho sobran.
      expect(leido.noSeLeyeron, {1});
    });

    test('si fallan varios, se señalan todos', () async {
      final leido = await leerLosMesociclos(
        macrociclo: deCuatro(),
        planes: _Planes(
          {
            for (final id in ['p1', 'p2', 'p3', 'p4']) id: mesociclo(id),
          },
          revientan: const {'p1', 'p4'},
        ),
      );

      expect(leido.noSeLeyeron, {0, 3});
      expect(leido.leidos.length, 2);
    });
  });

  test('«no tiene ninguno» no existe aquí, y por eso no se distingue', () {
    // **El FR-008 tiene dos mitades y en los mesociclos solo una es
    // representable.** El dominio no deja construir un macrociclo sin
    // mesociclos —«sería un nombre con nada dentro»—, así que «no tiene
    // ninguno» no puede llegar: lo único que hay que distinguir es «no se
    // pudieron leer». La otra mitad sí existe un nivel más abajo, en las
    // sesiones de un mesociclo, y vive en
    // test/ui/macrociclo/las_sesiones_del_macrociclo_test.dart.
    //
    // Queda escrito como prueba y no como comentario porque el día que esa
    // invariante se afloje, esto se cae y avisa.
    expect(
      () => Macrociclo(
        id: 'mc-1',
        nadadorId: 'n-ana',
        nombre: 'Vacío',
        estructura: estructuraDePrueba(),
        mesociclos: const [],
        fechaDeCompetencia: DateTime(2026, 6, 1),
        versionMetodologia: '3.6.0',
      ),
      throwsA(isA<MacrocicloInvalido>()),
    );
  });
}
