/// FR-004 — una molestia del mes de prueba le llega, y dice de dónde viene.
///
/// **Sobre el dominio y no sobre la pantalla.** El pliegue de 800×600 no
/// construye lo que queda debajo, así que lo que se pueda afirmar aquí se
/// afirma aquí: el dominio lo ve todo haga lo que haga la ventana.
///
/// Lo que la compuerta midió: la lectura pregunta solo por los planes de **él**,
/// mesociclo a mesociclo, así que un registro cuyo identificador de plan es el
/// de ella no se traía nunca. La lista del `Análisis` sí la marcaba
/// —`quienesReportaron` filtra por nadadora y nunca mira el plan—, y al abrirla
/// no había nada: **una marca que no lleva a ninguna parte**, que es la misma
/// frase que `lectura_del_nadador.dart` ya tenía escrita sobre los huérfanos.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/analisis/lectura_del_nadador.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';

import 'dobles_de_analisis.dart';

void main() {
  final hoy = DateTime(2026, 12, 21);

  final suyo = mesociclo(
    id: 'p-del-entrenador',
    sesiones: [sesionDe(id: 's1', fecha: DateTime(2026, 12, 20))],
  );

  Future<LecturaDelNadador> leerCon(RegistrosDeMentira registros) =>
      leerAlNadador(
        nadador: ana(),
        mesociclos: [suyo],
        registros: registros,
        planes: PlanesDeMentira([suyo]),
        hoy: hoy,
      );

  test('la molestia de su mes de prueba LLEGA', () async {
    final registros = RegistrosDeMentira();
    registros.sembrar(
      registroDe(
        sesionId: 's-del-mes-1',
        // El plan del mes es el de ella: así lo guarda la feature 013.
        planId: 'n-ana',
        molestia: const ReporteDeMolestia(descripcion: 'hombro derecho'),
        cuando: DateTime(2026, 12, 19),
      ),
    );

    final lectura = await leerCon(registros);

    // Primero, que se haya preguntado por su mes: si no, lo de abajo podría
    // pasar por cualquier otra razón.
    expect(
      registros.pedidos,
      contains('n-ana'),
      reason: 'hay que preguntar por el plan del mes, que es el suyo',
    );

    expect(lectura.molestiasSinSesion, hasLength(1));
    expect(
      lectura.molestiasSinSesion.single.molestia!.descripcion,
      'hombro derecho',
    );
  });

  test('y se sabe que es de su mes de prueba', () async {
    final registros = RegistrosDeMentira();
    registros.sembrar(
      registroDe(
        sesionId: 's-del-mes-1',
        planId: 'n-ana',
        molestia: const ReporteDeMolestia(descripcion: 'hombro derecho'),
      ),
    );

    final lectura = await leerCon(registros);

    expect(lectura.molestiasSinSesion, hasLength(1));
    expect(lectura.esDeSuMesDePrueba(lectura.molestiasSinSesion.single), isTrue);
  });

  test('una molestia de un plan SUYO no es del mes de prueba', () async {
    // **El control.** Sin este caso, un predicado que contestara siempre que sí
    // pasaría la prueba de arriba.
    final registros = RegistrosDeMentira();
    registros.sembrar(
      registroDe(
        sesionId: 's-que-ya-no-esta',
        planId: 'p-del-entrenador',
        molestia: const ReporteDeMolestia(descripcion: 'rodilla'),
      ),
    );

    final lectura = await leerCon(registros);

    expect(
      lectura.molestiasSinSesion,
      hasLength(1),
      reason: 'la huérfana de su propio plan sigue llegando, como desde la 026',
    );
    expect(
      lectura.esDeSuMesDePrueba(lectura.molestiasSinSesion.single),
      isFalse,
    );
  });

  test('lo del mes NO entra en el grupo de «ya no están en su plan»', () async {
    // Ese grupo se titula «contestó sobre sesiones que ya no están en su plan»,
    // y de una sesión del mes eso sería falso: nunca estuvo en su plan.
    final registros = RegistrosDeMentira();
    registros.sembrar(
      registroDe(
        sesionId: 's-del-mes-1',
        planId: 'n-ana',
        molestia: const ReporteDeMolestia(descripcion: 'hombro derecho'),
      ),
    );

    final lectura = await leerCon(registros);

    expect(lectura.molestiasSinSesion, hasLength(1));
    expect(
      lectura.sinSesion,
      isEmpty,
      reason: 'la frase de esa sección tiene que seguir siendo verdad',
    );
  });

  test('lo del mes NO cuenta para la adherencia', () async {
    // Una sesión que no está en su plan no se programó. Es lo mismo que
    // `sinSesion` ya sostenía, y el cerrojo de la adherencia sigue en pie.
    final registros = RegistrosDeMentira();
    registros.sembrar(
      registroDe(
        sesionId: 's-del-mes-1',
        planId: 'n-ana',
        molestia: const ReporteDeMolestia(descripcion: 'hombro derecho'),
        realizada: true,
      ),
    );

    final conMes = await leerCon(registros);
    final sinNada = await leerCon(RegistrosDeMentira());

    expect(
      conMes.progreso.adherencia.descripcion,
      sinNada.progreso.adherencia.descripcion,
      reason: 'el mes de prueba no puede mover su adherencia',
    );
  });

  test('solo las que llevan dolor, no el mes entero', () async {
    // Lo que él decidió es que una molestia le llegue, no que le lleguen las
    // treinta sesiones de un mes que no escribió.
    final registros = RegistrosDeMentira();
    for (var i = 0; i < 5; i++) {
      registros.sembrar(
        registroDe(sesionId: 's-del-mes-$i', planId: 'n-ana'),
      );
    }
    registros.sembrar(
      registroDe(
        sesionId: 's-del-mes-con-dolor',
        planId: 'n-ana',
        molestia: const ReporteDeMolestia(descripcion: 'hombro derecho'),
      ),
    );

    final lectura = await leerCon(registros);

    expect(
      lectura.molestiasDelMesDePrueba,
      hasLength(1),
      reason: 'las cinco sin dolor se quedan en su mes, donde ella las ve',
    );
  });
}
