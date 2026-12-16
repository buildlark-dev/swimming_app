/// US4 de la 023 — un plan entregado tiene a quién (su hallazgo 5).
///
/// Sus palabras, del recorrido del 2026-12-15:
///
/// > Los planes generados se están dejando publicar y entregar sin señalar a
/// > ningún nadador y aún no está el botón para borrar estos planes generados,
/// > solo aparece para borrar los que están en estado "borrador"
///
/// El sistema **ya sabía** que ese estado era posible: `permisos.dart` dice
/// «uno publicado sin asignar no es de este nadador». Lo hacía invisible en vez
/// de impedirlo, y la pantalla hasta tenía un mensaje para el caso.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/auditoria/auditoria.dart';
import 'package:natacion_app/dominio/entidades/ciclo_vida_plan.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

void main() {
  final ciclo = CicloVidaPlan(
    auditoria: Auditoria(),
    versionMetodologia: '3.6.0',
    ahora: () => DateTime(2026, 12, 15),
  );

  const aprobado = Plan(
    id: 'p-uno',
    nombre: 'Semana 1',
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    estado: EstadoPlan.aprobado,
  );

  group('T040 — entregar sin nadador se rechaza', () {
    test('y se dice qué falta, no solo que no se puede', () {
      final resultado = ciclo.publicar(aprobado, para: const []);

      expect(resultado, isA<TransicionRechazada>());
      final rechazo = resultado as TransicionRechazada;
      expect(rechazo.impedimentos, hasLength(1));
      expect(rechazo.impedimentos.single.motivo, 'Un plan entregado tiene a quién');
      expect(
        rechazo.impedimentos.single.detalle,
        contains('al menos un nadador'),
      );
    });

    test('y el plan se queda como estaba', () {
      // **Se comprueba el plan, no solo el resultado.** Un rechazo que
      // devolviera el impedimento y además cambiara el estado pasaría la
      // prueba de arriba.
      ciclo.publicar(aprobado, para: const []);
      expect(aprobado.estado, EstadoPlan.aprobado);
    });
  });

  group('T040b — y con nadador sí se entrega', () {
    test('la otra mitad, sin la cual cerrar la puerta entera pasaría', () {
      final resultado = ciclo.publicar(aprobado, para: const ['n-ana']);

      expect(resultado, isA<TransicionHecha>());
      expect(
        (resultado as TransicionHecha).plan.estado,
        EstadoPlan.publicado,
      );
    });

    test('y lo que no está aprobado sigue sin publicarse, haya o no nadador', () {
      // La comprobación vieja no se sustituye: se le añade la nueva.
      const borrador = Plan(
        id: 'p-dos',
        nombre: 'Semana 2',
        categoria: Categoria.precompetitivo,
        estiloObjetivo: Estilo.libre,
      );
      final resultado = ciclo.publicar(borrador, para: const ['n-ana']);

      expect(resultado, isA<TransicionRechazada>());
      expect(
        (resultado as TransicionRechazada).impedimentos.single.motivo,
        'Solo se publica lo aprobado',
      );
    });
  });
}
