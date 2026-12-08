/// Cuál de sus planes manda hoy — **una pregunta, una respuesta** (D8, FR-036).
///
/// Ella puede tener dos cosas a la vez: el mes de prueba que eligió cuando no
/// era de nadie, y el plan que su entrenador le publicó después de aceptarla.
/// FR-036 no pide solo que gane el del entrenador: pide que la respuesta sea
/// **idéntica en cada lectura**.
///
/// Y el historial del proyecto en eso no deja lugar a dudas. `alVolverLaRed`
/// tuvo prueba y ningún oyente durante siete features. `sinContestar` tuvo la
/// regla correcta y nadie la llamaba. La feature 011 tuvo que inventar un
/// cerrojo sobre `hub.dart` para que no pasara una cuarta vez, y el de la 012
/// abre diciendo «esta es esa cuarta vez vigilada». Una función correcta que
/// una de cuatro pantallas se olvida de llamar **es este defecto exactamente**.
///
/// Así que la decisión es una función pura, y `la_demostracion_esta_cableada_test.dart`
/// comprueba que nadie la reimplemente.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/que_toca_hoy.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

import '../notacion/ayuda_pruebas.dart';
import 'ayuda_demostracion.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  final empieza = DateTime(2026, 12, 7);

  MesDeDemostracion suMes({DateTime? desde}) =>
      (armarElMes(
                estructura: estructuraDePrueba(),
                nadadorId: 'n-ana',
                longitudPiscina: 25,
                empieza: desde ?? empieza,
                diasQueEntrena: diasDePrueba(),
                biblioteca: biblioteca,
                versionMetodologia: '3.6.0',
              )
              as MesArmado)
          .mes;

  /// Un mesociclo publicado del entrenador, con sesiones fechadas.
  Plan suPlan({required DateTime desde, int sesiones = 12}) => Plan(
    id: 'p-del-entrenador',
    nombre: 'Mesociclo 1',
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '200 Libre',
    estado: EstadoPlan.publicado,
    origen: OrigenPlan.manual,
    versionMetodologia: '3.6.0',
    sesiones: [
      for (var i = 0; i < sesiones; i++)
        Sesion(
          id: 's$i',
          microcicloId: 'm1',
          fecha: desde.add(Duration(days: i * 2)),
          objetivoTecnico: 'Lo que él escribió',
        ),
    ],
  );

  group('con una sola cosa, manda esa', () {
    test('solo su mes de prueba, y está corriendo', () {
      final toca = quePlanToca(demostracion: suMes(), hoy: empieza);

      expect(toca, isA<ElDeDemostracion>());
      expect((toca as ElDeDemostracion).plan.nombre, 'Un mes de fondo');
    });

    test('solo el plan de su entrenador', () {
      final toca = quePlanToca(
        delEntrenador: suPlan(desde: empieza),
        hoy: empieza,
      );

      expect(toca, isA<ElDelEntrenador>());
      expect((toca as ElDelEntrenador).plan.id, 'p-del-entrenador');
    });

    test('y sin nada, nada', () {
      expect(quePlanToca(hoy: empieza), isA<Nada>());
    });
  });

  group('EL CONTROL: con los dos, gana el del entrenador', () {
    test('cuando los dos cubren hoy', () {
      // FR-036, dicho con las dos cosas en la mano. **Sin este caso, todo lo
      // demás sería una función que nunca tiene que elegir.**
      final toca = quePlanToca(
        delEntrenador: suPlan(desde: empieza),
        demostracion: suMes(),
        hoy: empieza.add(const Duration(days: 4)),
      );

      expect(toca, isA<ElDelEntrenador>());
      expect(
        (toca as ElDelEntrenador).plan.origen,
        OrigenPlan.manual,
        reason: 'el suyo, no el compuesto por el motor',
      );
    });

    test('y la respuesta es la misma cada vez que se pregunta', () {
      // Lo que FR-036 pide de verdad: idéntica en cada lectura. Una función
      // pura lo da gratis, y por eso la decisión es una función y no una
      // línea repetida en cuatro pantallas.
      final plan = suPlan(desde: empieza);
      final mes = suMes();

      for (final dia in [0, 1, 7, 13, 27]) {
        final hoy = empieza.add(Duration(days: dia));
        final primera = quePlanToca(
          delEntrenador: plan,
          demostracion: mes,
          hoy: hoy,
        );
        final segunda = quePlanToca(
          delEntrenador: plan,
          demostracion: mes,
          hoy: hoy,
        );

        expect(primera.runtimeType, segunda.runtimeType);
        expect(primera.plan?.id, segunda.plan?.id);
      }
    });

    test('unirse no le quita el mes: sigue estando, debajo', () {
      // FR-035. Gana el del entrenador, y el mes **no se borró ni se escondió**:
      // la respuesta lo lleva consigo para que ella lo siga pudiendo leer.
      final mes = suMes();
      final toca = quePlanToca(
        delEntrenador: suPlan(desde: empieza),
        demostracion: mes,
        hoy: empieza,
      );

      expect(toca.demostracion, isNotNull);
      expect(toca.demostracion!.estructuraId, mes.estructuraId);
    });
  });

  group('el mes vencido se lee, no se entrena', () {
    test('pasado `termina`, es el vencido', () {
      final mes = suMes();
      final toca = quePlanToca(
        demostracion: mes,
        hoy: mes.termina.add(const Duration(days: 1)),
      );

      expect(toca, isA<ElDeDemostracionVencido>());
      // Y sigue trayendo el plan: FR-030, lo suyo se sigue leyendo.
      expect((toca as ElDeDemostracionVencido).plan.sesiones, isNotEmpty);
    });

    test('el día de `termina` todavía cuenta', () {
      // La frontera, y es la misma que `haTerminado`: se acaba *después*.
      final mes = suMes();

      expect(
        quePlanToca(demostracion: mes, hoy: mes.termina),
        isA<ElDeDemostracion>(),
      );
      expect(
        quePlanToca(
          demostracion: mes,
          hoy: mes.termina.add(const Duration(days: 1)),
        ),
        isA<ElDeDemostracionVencido>(),
      );
    });

    test('y si para entonces tiene entrenador, manda él', () {
      // El caso que de verdad pasa: la aceptaron a mitad del mes, su mes se
      // acabó, y lo que sigue es el plan de él.
      final mes = suMes();
      final toca = quePlanToca(
        delEntrenador: suPlan(desde: mes.termina),
        demostracion: mes,
        hoy: mes.termina.add(const Duration(days: 2)),
      );

      expect(toca, isA<ElDelEntrenador>());
    });
  });

  group('antes de empezar, y fuera de rango', () {
    test('un mes que empieza mañana todavía no manda', () {
      // No debería poder pasar —se elige para hoy— pero si pasara, afirmar que
      // su mes está corriendo le pondría delante una sesión de un plan que no
      // ha arrancado.
      final toca = quePlanToca(
        demostracion: suMes(desde: empieza.add(const Duration(days: 1))),
        hoy: empieza,
      );

      expect(toca, isA<Nada>());
    });

    test('un plan de él que no cubre hoy sigue siendo su plan', () {
      // **Y no `Nada`.** Es lo que la app ya hacía: su plan terminó y la
      // pantalla dice «no quedan sesiones por delante», que es verdad y es
      // suyo. Devolver `Nada` aquí sería una regresión disfrazada de limpieza.
      final toca = quePlanToca(
        delEntrenador: suPlan(desde: DateTime(2026, 1, 1), sesiones: 4),
        hoy: empieza,
      );

      expect(toca, isA<ElDelEntrenador>());
    });

    test(
      'pero si tiene mes corriendo y el plan de él ya pasó, manda el mes',
      () {
        // El orden importa, y este es el caso que lo fija: lo que cubre hoy gana
        // sobre lo que no cubre nada.
        final toca = quePlanToca(
          delEntrenador: suPlan(desde: DateTime(2026, 1, 1), sesiones: 4),
          demostracion: suMes(),
          hoy: empieza.add(const Duration(days: 3)),
        );

        expect(toca, isA<ElDeDemostracion>());
      },
    );
  });

  group('un plan sin fechas no cubre ningún día', () {
    test('ni hoy ni ninguno', () {
      // Las sesiones sin fecha no entran en ningún cálculo de este proyecto
      // (regla R3 de la feature 003): no se puede decir que tocan hoy ni que
      // tocan mañana, y suponerlo sería inventar.
      final sinFechas = Plan(
        id: 'p-sin-fechas',
        nombre: 'Borrador suyo',
        categoria: Categoria.precompetitivo,
        estiloObjetivo: Estilo.libre,
        estado: EstadoPlan.publicado,
        sesiones: [Sesion(id: 's1', microcicloId: 'm1')],
      );

      final toca = quePlanToca(
        delEntrenador: sinFechas,
        demostracion: suMes(),
        hoy: empieza,
      );

      expect(
        toca,
        isA<ElDeDemostracion>(),
        reason: 'un plan que no cubre hoy no le gana a uno que sí',
      );
    });
  });
}
