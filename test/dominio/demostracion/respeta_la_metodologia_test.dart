/// El mes gratis es el mes de verdad, en las cinco categorías.
///
/// **FR-016 y SC-010, y lo que de verdad vigilan.** La tentación de un nivel
/// gratuito es recortarlo por dentro: tres sesiones donde la metodología pide
/// cinco, mil metros donde pide cuatro mil. Eso convierte «un mes de
/// planificación gratis» en un mes que no es el mes, y el principio VI lo llama
/// por su nombre: escasez inventada.
///
/// Así que esto afirma el número **grande**: `altoRendimiento` son cuarenta
/// sesiones en el mes, diez por semana. Si alguien recorta el nivel gratuito en
/// silencio, esta prueba se pone roja.
///
/// El rango de volumen por sesión se comprueba contra lo que la propia
/// `Categoria` publica, no contra números escritos aquí: una copia a mano se
/// queda atrás el día que la metodología cambie.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';

import '../notacion/ayuda_pruebas.dart';
import 'ayuda_demostracion.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  final empieza = DateTime(2026, 12, 7);

  MesArmado armar(Categoria categoria) {
    final resultado = armarElMes(
      estructura: estructuraDePrueba(categoria: categoria),
      nadadorId: 'n-ana',
      longitudPiscina: 25,
      empieza: empieza,
      diasQueEntrena: diasDePrueba(categoria),
      biblioteca: biblioteca,
      versionMetodologia: '3.6.0',
    );
    expect(
      resultado,
      isA<MesArmado>(),
      reason: '${categoria.nombre} no se pudo componer',
    );
    return resultado as MesArmado;
  }

  for (final categoria in Categoria.values) {
    group(categoria.nombre, () {
      test('tiene las sesiones de su frecuencia, las cuatro semanas', () {
        final mes = armar(categoria).mes;
        final esperadas = categoria.sesionesPorSemana * microciclosDeUnMes;

        expect(
          mes.plan.sesiones.length,
          esperadas,
          reason:
              '${categoria.nombre} entrena ${categoria.sesionesPorSemana} '
              'veces por semana: el mes son $esperadas sesiones',
        );

        for (final microciclo in mes.plan.microciclos) {
          final suyas = mes.plan.sesiones
              .where((s) => s.microcicloId == microciclo.id)
              .length;
          expect(
            suyas,
            categoria.sesionesPorSemana,
            reason: 'el microciclo ${microciclo.orden} tiene $suyas sesiones',
          );
        }
      });

      test('cada sesión cae dentro del rango de volumen de la categoría', () {
        final rango = categoria.volumenPorSesion;

        for (final sesion in armar(categoria).mes.plan.sesiones) {
          expect(
            sesion.metros,
            inInclusiveRange(rango.minimo, rango.maximo),
            reason:
                '${sesion.metros} m está fuera de $rango, que es lo que '
                '${categoria.nombre} publica',
          );
        }
      });

      test('la fase ATR está exactamente donde la categoría la usa', () {
        // Invariante I3. En las dos direcciones: ni fase donde no se usa, ni
        // ausencia donde sí.
        final plan = armar(categoria).mes.plan;

        expect(
          plan.faseAtr != null,
          categoria.usaAtr,
          reason: categoria.usaAtr
              ? '${categoria.nombre} planifica por fases y el plan no lleva'
              : '${categoria.nombre} no usa ATR y el plan lleva fase',
        );
      });
    });
  }

  group('el número grande, dicho con su número', () {
    test('Alto Rendimiento son cuarenta sesiones en el mes', () {
      // Escrito a mano **a propósito**, y es la única cifra de este archivo
      // que lo está. Un nivel gratuito recortado en silencio pasaría todas las
      // pruebas que solo comparan con `categoria.sesionesPorSemana`.
      expect(armar(Categoria.altoRendimiento).mes.plan.sesiones.length, 40);
    });

    test('e Iniciación son ocho, que también es el mes entero', () {
      expect(armar(Categoria.iniciacion).mes.plan.sesiones.length, 8);
    });
  });
}
