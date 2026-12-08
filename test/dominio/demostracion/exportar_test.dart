/// Lo suyo se lo puede llevar, **y el mes vencido también** (FR-030, SC-003).
///
/// El principio V garantiza la portabilidad y el VI dice qué pasa al vencer:
/// solo lectura, no se borra nada. Juntos significan que un mes acabado sigue
/// siendo suyo y se puede sacar de la app, legible sin la app.
///
/// **Lo que esta prueba vigila es el ciento por ciento.** «Exporta el mes» es
/// fácil de cumplir a medias: el plan sin las sesiones, las sesiones sin las
/// series, los registros sin el RPE, el RPE sin las observaciones. Cada hueco
/// se descubriría el día que ella abra el archivo buscando precisamente lo que
/// falta, y ese día ya no hay nada que hacer. Así que se cuenta: cuántas
/// sesiones, cuántos registros, y cada RPE y cada observación por su valor.
///
/// Y **el formato es el que ya existe**. `Exportacion.paraElNadador` lo montó
/// la feature 003 con su razón escrita: la descarga «es una copia para archivo
/// o impresión, no el producto». Un segundo formato para esto sería un segundo
/// formato que mantener, y la nadadora no distingue su mes de prueba de un
/// mesociclo de su entrenador —ni tiene por qué—.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/exportacion.dart';
import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';

import '../notacion/ayuda_pruebas.dart';
import 'ayuda_demostracion.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  final empieza = DateTime(2026, 12, 7);
  const exportacion = Exportacion();

  MesDeDemostracion armar() =>
      (armarElMes(
                estructura: estructuraDePrueba(),
                nadadorId: 'n-ana',
                longitudPiscina: 25,
                empieza: empieza,
                diasQueEntrena: diasDePrueba(),
                biblioteca: biblioteca,
                versionMetodologia: '3.6.0',
              )
              as MesArmado)
          .mes;

  /// Lo que ella fue anotando, una por sesión y con cosas distintas en cada
  /// una: si todas dijeran lo mismo, una exportación que las aplastara a una
  /// sola pasaría igual.
  List<RegistroDeSesion> loQueAnoto(MesDeDemostracion mes) => [
    for (final (indice, sesion) in mes.plan.sesiones.indexed)
      RegistroDeSesion(
        nadadorId: 'n-ana',
        planId: mes.plan.id ?? '',
        sesionId: sesion.id ?? '',
        versionDePlan: '3.6.0',
        realizada: indice.isEven,
        registradoEn: sesion.fecha!,
        rpePercibido: 3 + (indice % 7),
        observaciones: 'Sesión ${indice + 1}: lo que sentí ese día.',
        molestia: indice == 2
            ? const ReporteDeMolestia(
                descripcion: 'Pinchazo al terminar',
                zonaDelCuerpo: 'hombro derecho',
              )
            : null,
      ),
  ];

  group('el mes entero, con sus sesiones dentro', () {
    test('el plan va completo y con todas sus sesiones', () {
      final mes = armar();
      final documento = exportacion.mesDeDemostracion(mes);

      final plan = documento['plan'] as Map<String, dynamic>;
      final sesiones = plan['sesiones'] as List<dynamic>;

      expect(
        sesiones,
        hasLength(mes.plan.sesiones.length),
        reason: 'el ciento por ciento de las sesiones, no las que caben',
      );
      expect(plan['microciclos'], hasLength(microciclosDeUnMes));
      expect(plan['nombre'], mes.plan.nombre);
      expect(plan['longitudPiscina'], 25);
    });

    test('y cada sesión con lo que manda nadar dentro', () {
      // Un plan con sus sesiones vacías sería un plan exportado y un mes
      // perdido: lo que ella nadó está en las series.
      final documento = exportacion.mesDeDemostracion(armar());
      final sesiones =
          (documento['plan'] as Map<String, dynamic>)['sesiones']
              as List<dynamic>;

      for (final cualquiera in sesiones) {
        final sesion = cualquiera as Map<String, dynamic>;
        expect(sesion['fecha'], isNotNull);
        expect(sesion['partes'], isNotEmpty);

        final metros = [
          for (final parte in sesion['partes'] as List<dynamic>)
            for (final serie
                in (parte as Map<String, dynamic>)['series'] as List<dynamic>)
              ((serie as Map<String, dynamic>)['repeticiones'] as int) *
                  (serie['distancia'] as int),
        ].fold<int>(0, (a, b) => a + b);

        expect(metros, greaterThan(0), reason: 'una sesión sin metros');
      }
    });
  });

  group('y todo lo que ella anotó', () {
    test('los registros van completos, uno por sesión', () {
      final mes = armar();
      final anotado = loQueAnoto(mes);
      final documento = exportacion.mesDeDemostracion(mes, registros: anotado);

      expect(documento['misRegistros'], hasLength(anotado.length));
    });

    test('cada RPE y cada observación, por su valor', () {
      // SC-003: el ciento por ciento. Se comprueba valor a valor y no por el
      // número, porque una exportación que repitiera el primero el número lo
      // daría bien.
      final mes = armar();
      final anotado = loQueAnoto(mes);
      final documento = exportacion.mesDeDemostracion(mes, registros: anotado);

      final salida = (documento['misRegistros'] as List<dynamic>)
          .cast<Map<String, dynamic>>();

      for (final (indice, original) in anotado.indexed) {
        final copia = salida.firstWhere(
          (r) => r['sesionId'] == original.sesionId,
          orElse: () =>
              throw StateError('falta el registro de ${original.sesionId}'),
        );

        expect(copia['rpePercibido'], original.rpePercibido);
        expect(copia['observaciones'], original.observaciones);
        expect(copia['realizada'], original.realizada);
        expect(copia['registradoEn'], isNotNull);

        if (indice == 2) {
          // La molestia va aparte, como en la feature 005: no es una
          // observación más.
          expect(copia['molestia'], isNotNull);
          expect(
            (copia['molestia'] as Map<String, dynamic>)['zonaDelCuerpo'],
            'hombro derecho',
          );
        }
      }
    });

    test('y la carga externa y la interna van en claves distintas', () {
      // Principio VIII: el plan es carga externa y lo que ella responde es
      // carga interna. El formato de la feature 003 ya los separa y aquí se
      // mantiene.
      final mes = armar();
      final documento = exportacion.mesDeDemostracion(
        mes,
        registros: loQueAnoto(mes),
      );

      expect(documento.keys, containsAll(<String>['plan', 'misRegistros']));
      expect(
        (documento['plan'] as Map<String, dynamic>).keys,
        isNot(contains('misRegistros')),
      );
    });
  });

  group('lo que el archivo dice del mes mismo', () {
    test('de quién es, qué acentúa y cuándo empezó y acabó', () {
      // FR-009a hasta el final: el plan que siguió tiene nombre y apellido, y
      // sigue teniéndolo en el archivo que se lleva.
      final mes = armar();
      final documento = exportacion.mesDeDemostracion(mes);
      final suyo = documento['mesDeDemostracion'] as Map<String, dynamic>;

      expect(suyo['confirmadaPor'], 'Sebastián Gallón');
      expect(suyo['componenteAcentuado'], 'Base aerobia');
      expect(suyo['empieza'], '2026-12-07');
      expect(
        suyo['termina'],
        '2027-01-04',
        reason:
            'derivado al exportar, no guardado: el archivo es una foto y una '
            'foto sí puede traer lo calculado',
      );
      expect(suyo['estructuraId'], 'e-1');
      expect(suyo['estructuraVersion'], 1);
    });

    test('y que es para su categoría, no para ella', () {
      // FR-013 también en el archivo. Quien lo abra dentro de dos años tiene
      // derecho a saber qué era esto.
      final documento = exportacion.mesDeDemostracion(armar());
      final suyo = documento['mesDeDemostracion'] as Map<String, dynamic>;

      expect(suyo['paraLaCategoria'], 'Precompetitivo');
      expect(
        (suyo['aclaracion'] as String).toLowerCase(),
        contains('no está hecho para ti'),
      );
    });

    test('con su auditoría, igual que cualquier plan (FR-012)', () {
      final documento = exportacion.mesDeDemostracion(armar());
      final suyo = documento['mesDeDemostracion'] as Map<String, dynamic>;

      final auditoria = suyo['auditoria'] as Map<String, dynamic>;
      expect(auditoria.keys, containsAll(<String>['cumpleTodo', 'criterios']));
      expect((auditoria['criterios'] as Map<String, dynamic>), hasLength(11));
    });
  });

  group('se lee sin la app', () {
    test('el texto es JSON válido y trae el formato', () {
      // El principio V pide que se lea sin la app; un mapa de Dart no se lee
      // sin la app.
      final mes = armar();
      final texto = exportacion.aTexto(
        exportacion.mesDeDemostracion(mes, registros: loQueAnoto(mes)),
      );

      expect(texto, contains(formatoExportacion));
      expect(texto, contains('Sebastián Gallón'));
      expect(texto, contains('misRegistros'));
      // Con sangrado: es una copia para leer o imprimir.
      expect(texto, contains('\n  '));
    });

    test('CONTROL: el mismo formato que la copia de un plan', () {
      // Si esto fuera un formato nuevo, sería un segundo formato que mantener.
      // Las claves que la feature 003 fijó siguen siendo las mismas.
      final mes = armar();
      final delMes = exportacion.mesDeDemostracion(mes);
      final delPlan = exportacion.paraElNadador(
        mes.plan,
        versionMetodologia: '3.6.0',
      );

      for (final clave in delPlan.keys) {
        expect(
          delMes.keys,
          contains(clave),
          reason: '«$clave» está en la copia de un plan y falta aquí',
        );
      }
      expect(delMes['formato'], delPlan['formato']);
      expect(delMes['plan'], delPlan['plan']);
    });
  });
}
