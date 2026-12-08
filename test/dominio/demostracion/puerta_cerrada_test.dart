/// Una menor sin autorización de su acudiente **entrena igual, y nada suyo sale**.
///
/// **FR-026 y SC-007, y es la decisión que eligió la arquitectura entera.** Es
/// la razón por la que `armarElMes` es una función pura del dominio y no una
/// función del servidor: si el mes se compusiera allí, habría que mandarle su
/// categoría antes de que su acudiente autorizara nada, y eso es exactamente lo
/// que el principio V y la Ley 1581 prohíben.
///
/// Así que el mes se compone en su teléfono, se guarda en su teléfono, y la
/// puerta de la feature 004 decide si además sube. Con la puerta cerrada no
/// sube: **ni un campo**.
///
/// ## El control, y por qué el archivo no vale sin él
///
/// «Cero campos llegaron al servidor» pasa trivialmente contra un repositorio
/// que nunca manda nada. Así que la misma prueba, con la puerta abierta, exige
/// que **sí** llegue. Es la lección que la feature 012 midió sobre
/// `assertSucceeds` y que el principio III pide por escrito.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/demostracion/con_puerta.dart';
import 'package:natacion_app/datos/local/demostracion_local.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/consentimiento/consentimiento.dart';
import 'package:natacion_app/dominio/consentimiento/puerta.dart';
import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

import '../../datos/local/almacen_de_mentira.dart';
import '../notacion/ayuda_pruebas.dart';
import 'ayuda_demostracion.dart';

/// Una puerta que se puede cerrar y abrir, como el acudiente.
class PuertaQueDecide implements PuertaDeConsentimiento {
  PuertaQueDecide({this.abierta = false});

  bool abierta;

  @override
  Future<bool> puedeSalir(String nadadorId) async => abierta;
}

void main() {
  final biblioteca = cargarBibliotecaReal();
  final empieza = DateTime(2026, 12, 7);

  MesDeDemostracion suMes() =>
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

  ({
    DemostracionConPuerta repo,
    RepositorioDemostracionMemoria servidor,
    RepositorioDemostracionLocal local,
    PuertaQueDecide puerta,
  })
  montar({bool abierta = false}) {
    final servidor = RepositorioDemostracionMemoria(estructuras: []);
    final local = RepositorioDemostracionLocal(AlmacenDeMentira(), biblioteca);
    final puerta = PuertaQueDecide(abierta: abierta);

    return (
      repo: DemostracionConPuerta(
        servidor: servidor,
        local: local,
        puerta: puerta,
      ),
      servidor: servidor,
      local: local,
      puerta: puerta,
    );
  }

  group('con la puerta cerrada', () {
    test('su mes se guarda, y en su dispositivo', () async {
      final todo = montar();

      await todo.repo.guardarElMes(suMes());

      final suyo = await todo.local.elMioDe('n-ana');
      expect(suyo, isNotNull);
      expect(suyo!.estructuraId, 'e-1');
      expect(
        suyo.plan.sesiones.length,
        suMes().plan.sesiones.length,
        reason: 'el mes entero, con sus sesiones: es lo que va a nadar',
      );
    });

    test('y NO llega ni un campo al servidor', () async {
      // SC-007, dicho con el número cero.
      final todo = montar();

      await todo.repo.guardarElMes(suMes());

      expect(todo.servidor.guardados, isEmpty);
    });

    test('lo lee de su dispositivo, igual que si estuviera arriba', () async {
      // Lo que hace que esto no sea un castigo: su recorrido es el mismo.
      final todo = montar();
      await todo.repo.guardarElMes(suMes());

      final suyo = await todo.repo.elMioDe('n-ana');

      expect(suyo, isNotNull);
      expect(suyo!.plan.id, 'n-ana');
      expect(suyo.confirmadaPor, 'Sebastián Gallón');
    });

    test('y sigue siendo uno y solo uno', () async {
      // FR-033 en el dispositivo. El identificador es ella también aquí.
      final todo = montar();
      await todo.repo.guardarElMes(suMes());

      await expectLater(
        todo.repo.guardarElMes(suMes()),
        throwsA(isA<YaTieneSuMes>()),
      );
    });

    test('leer el catálogo sí pasa por el servidor', () async {
      // **Y no es una excepción a FR-026.** El catálogo es el escaparate del
      // entrenador: leerlo no manda ningún dato suyo, y sin leerlo no se le
      // podría ofrecer nada. Lo que la puerta vigila es lo que sale de ella,
      // no lo que entra.
      final servidor = RepositorioDemostracionMemoria(
        estructuras: [
          for (final id in ['e-1', 'e-2', 'e-3'])
            estructuraDePrueba(id: id, componenteAcentuado: 'Acento $id'),
        ],
      );
      final repo = DemostracionConPuerta(
        servidor: servidor,
        local: RepositorioDemostracionLocal(AlmacenDeMentira(), biblioteca),
        puerta: PuertaQueDecide(),
      );

      expect(await repo.catalogoDe(estructuraDePrueba().categoria), isNotNull);
    });
  });

  group('EL CONTROL: con la puerta abierta, sí sube', () {
    test('el mes llega al servidor', () async {
      // Sin este caso, todo lo de arriba pasaría contra un repositorio que
      // nunca manda nada a ninguna parte.
      final todo = montar(abierta: true);

      await todo.repo.guardarElMes(suMes());

      expect(todo.servidor.guardados.containsKey('n-ana'), isTrue);
      expect(todo.servidor.guardados['n-ana']!.estructuraId, 'e-1');
    });

    test('y lo retenido se suelta: no se queda una copia vieja', () async {
      // Dos fuentes de verdad sobre el mismo mes acabarían discrepando el día
      // que algo del servidor cambie.
      final todo = montar(abierta: true);

      await todo.repo.guardarElMes(suMes());

      expect(await todo.local.elMioDe('n-ana'), isNull);
    });
  });

  group('cuando el acudiente autoriza después', () {
    test('lo retenido sube, sin volver a componerlo', () async {
      // **El mismo mecanismo de la feature 003**, no uno nuevo: lo que no pudo
      // salir se queda y sale cuando puede. Y sube el mes **tal cual**: volver
      // a componerlo daría el mismo resultado —es determinista— pero con otra
      // fecha de inicio, y entonces lo que ella ya nadó no cuadraría.
      final todo = montar();
      await todo.repo.guardarElMes(suMes());
      expect(todo.servidor.guardados, isEmpty);

      todo.puerta.abierta = true;
      await todo.repo.subirLoRetenido('n-ana');

      expect(todo.servidor.guardados.containsKey('n-ana'), isTrue);
      expect(todo.servidor.guardados['n-ana']!.empieza, empieza);
      expect(await todo.local.elMioDe('n-ana'), isNull);
    });

    test('y si la puerta sigue cerrada, se queda donde está', () async {
      final todo = montar();
      await todo.repo.guardarElMes(suMes());

      await todo.repo.subirLoRetenido('n-ana');

      expect(todo.servidor.guardados, isEmpty);
      expect(await todo.local.elMioDe('n-ana'), isNotNull);
    });

    test('sin nada retenido, no hace nada', () async {
      final todo = montar(abierta: true);

      await todo.repo.subirLoRetenido('n-ana');

      expect(todo.servidor.guardados, isEmpty);
    });
  });

  group('lo que el servidor diga no se pierde en el camino', () {
    test('un fallo del servidor no borra lo suyo del dispositivo', () async {
      // Garantía G1: su mes está a salvo antes de que la red entre en juego, y
      // sigue estándolo si la red falla.
      final servidor = RepositorioDemostracionMemoria(
        estructuras: [],
        fallaAlGuardar: true,
      );
      final local = RepositorioDemostracionLocal(
        AlmacenDeMentira(),
        biblioteca,
      );
      final repo = DemostracionConPuerta(
        servidor: servidor,
        local: local,
        puerta: PuertaQueDecide(abierta: true),
      );

      await expectLater(
        repo.guardarElMes(suMes()),
        throwsA(isA<FalloDeDatos>()),
        reason:
            'y el fallo llega hasta ella: FR-024 pide que una elección que no '
            'llegó no parezca que llegó',
      );
      expect(
        await local.elMioDe('n-ana'),
        isNotNull,
        reason: 'lo suyo no se pierde porque el servidor no contestara',
      );
    });

    test('si el servidor ya tenía uno, lo retenido se tira', () async {
      // Lo retenido sería un segundo mes, y un segundo mes no debe existir: en
      // esa discrepancia manda el servidor.
      final servidor = RepositorioDemostracionMemoria(estructuras: []);
      await servidor.guardarElMes(suMes());

      final local = RepositorioDemostracionLocal(
        AlmacenDeMentira(),
        biblioteca,
      );
      final repo = DemostracionConPuerta(
        servidor: servidor,
        local: local,
        puerta: PuertaQueDecide(abierta: true),
      );

      await expectLater(
        repo.guardarElMes(suMes()),
        throwsA(isA<YaTieneSuMes>()),
      );
      expect(await local.elMioDe('n-ana'), isNull);
    });
  });

  group('T067 — no se le vuelve a preguntar a ninguna familia', () {
    test('`Alcance` sigue teniendo los dos valores de la feature 004', () {
      // **FR-027, y la feature 004 dejó el aviso escrito en un comentario**:
      // descubrir después que algo necesita un alcance propio significaría
      // volver a preguntarle a todas las familias que ya consintieron. Esta
      // feature no crea esa situación, y esto es la comprobación de que se
      // hizo caso.
      expect(Alcance.values, hasLength(2));
      expect(Alcance.values.map((a) => a.clave).toList(), [
        'datosDeEntrenamiento',
        'video',
      ]);
    });

    test('y el mes de prueba cabe en `datosDeEntrenamiento`', () {
      // Lo que sube de ella es su mes: un plan de entrenamiento y lo que anotó
      // de sus sesiones. Es exactamente lo que ese alcance cubre, así que la
      // puerta que la feature 004 construyó sirve tal cual (principio VII).
      expect(Alcance.porClave('datosDeEntrenamiento'), isNotNull);
      expect(
        Alcance.porClave('mesDeDemostracion'),
        isNull,
        reason: 'si esto existiera, habría que volver a preguntar',
      );
    });

    test('la puerta que se usa es la de la feature 004, sin cambios', () {
      // Y no una copia: `DemostracionConPuerta` recibe una
      // `PuertaDeConsentimiento`, que es la interfaz de aquella feature.
      final repo = DemostracionConPuerta(
        servidor: RepositorioDemostracionMemoria(estructuras: []),
        local: RepositorioDemostracionLocal(AlmacenDeMentira(), biblioteca),
        puerta: const PuertaAbierta(),
      );

      expect(repo.puerta, isA<PuertaDeConsentimiento>());
    });
  });
}
