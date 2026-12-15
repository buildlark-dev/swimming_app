/// Borrar un borrador se lleva sus sesiones, y nada más.
///
/// **Hallazgo 2 del recorrido de la PWA**, por el lado del almacenamiento.
///
/// Las sesiones son el punto. En Firestore cada sesión es un documento de una
/// subcolección y **no hay borrado en cascada**: borrar el documento del plan
/// dejaría sus sesiones vivas, sin padre, invisibles para cualquier consulta y
/// presentes en la factura. La implementación en memoria tiene que comportarse
/// igual, porque es contra ella contra la que corre todo lo demás: un doble más
/// cómodo que el colaborador real no hace la prueba más fácil, la hace
/// deshonesta —y este proyecto ya pagó eso una vez, cuando guardar un plan
/// guardaba el plan y ninguna de sus sesiones.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

void main() {
  late RepositorioSesionesMemoria sesiones;
  late RepositorioPlanesMemoria planes;

  setUp(() {
    sesiones = RepositorioSesionesMemoria();
    planes = RepositorioPlanesMemoria(sesiones: sesiones);
  });

  Plan plan({
    String nombre = 'Microciclo de base',
    EstadoPlan estado = EstadoPlan.borrador,
    String? macrocicloId,
  }) => Plan(
    nombre: nombre,
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    estado: estado,
    versionMetodologia: '3.6.0',
    macrocicloId: macrocicloId,
    sesiones: [
      Sesion(microcicloId: 'm1', objetivoTecnico: 'Técnica'),
      Sesion(microcicloId: 'm1', objetivoTecnico: 'Umbral'),
    ],
  );

  group('un borrador se borra entero', () {
    test('el plan deja de estar', () async {
      final id = await planes.guardarBorrador(plan());

      await planes.borrar(id);

      expect(await planes.obtener(id), isNull);
      expect(await planes.listar(), isEmpty);
    });

    test('y sus sesiones también', () async {
      final id = await planes.guardarBorrador(plan());
      // EL CONTROL: estaban. Sin esto, la comprobación de abajo pasaría contra
      // un plan que nunca guardó ninguna.
      expect(await sesiones.obtenerDePlan(id), hasLength(2));

      await planes.borrar(id);

      expect(
        await sesiones.obtenerDePlan(id),
        isEmpty,
        reason:
            'en Firestore no hay cascada: quedarían sin padre y en la '
            'factura',
      );
    });

    test('y los demás planes se quedan donde estaban', () async {
      final unoId = await planes.guardarBorrador(plan(nombre: 'El uno'));
      final otroId = await planes.guardarBorrador(plan(nombre: 'El otro'));

      await planes.borrar(unoId);

      expect(await planes.obtener(otroId), isNotNull);
      expect(await sesiones.obtenerDePlan(otroId), hasLength(2));
    });
  });

  group('lo que no se puede borrar se niega, y se dice por qué', () {
    test('un plan firmado SÍ se borra, con sus sesiones', () async {
      // Lo contrario de lo que esta prueba decía hasta el 2026-12-15. Su
      // hallazgo 5: no había por dónde quitar lo que había publicado hacia
      // nadie. Lo decidió advertido de que puede dejar a una nadadora sin el
      // plan que seguía.
      final id = await planes.guardarBorrador(plan());
      final firmado = (await planes.obtener(
        id,
      ))!.copiarCon(estado: EstadoPlan.aprobado);
      await planes.guardarAprobado(firmado, const {});

      await planes.borrar(id);

      expect(await planes.obtener(id), isNull);
      // **Y sus sesiones con él.** Firestore no borra subcolecciones: sin esto
      // el plan desaparecería y sus sesiones seguirían ahí, sin padre,
      // invisibles para cualquier consulta y presentes en la factura.
      expect(await sesiones.obtenerDePlan(id), isEmpty);
    });

    test('un mesociclo de un macrociclo', () async {
      final id = await planes.guardarBorrador(plan(macrocicloId: 'macro-1'));

      await expectLater(
        planes.borrar(id),
        throwsA(
          isA<FalloDeDatos>().having(
            (e) => e.mensaje,
            'el motivo',
            contains('macrociclo'),
          ),
        ),
      );
      expect(await planes.obtener(id), isNotNull);
      expect(await sesiones.obtenerDePlan(id), hasLength(2));
    });

    test('y un plan que no existe', () async {
      await expectLater(
        planes.borrar('no-existe'),
        throwsA(isA<FalloDeDatos>()),
      );
    });
  });
}
