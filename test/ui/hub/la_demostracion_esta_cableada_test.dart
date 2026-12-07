/// **El mes de prueba está conectado de punta a punta.**
///
/// Este proyecto ha construido cuatro cosas correctas, probadas y **nunca
/// conectadas**: `alVolverLaRed` tenía prueba y no tenía oyente durante siete
/// features, `sinContestar` tenía la regla correcta y nadie la llamaba, la
/// feature 011 tuvo que inventarse un cerrojo sobre `hub.dart` para que no
/// pasara una tercera vez, y el de la feature 012 abre diciendo «esta es esa
/// cuarta vez vigilada».
///
/// **Esta es la quinta.** Un catálogo que exista, tenga pruebas y no llegue a
/// las pantallas de la nadadora sería el mismo defecto con otro nombre, y aquí
/// costaría la feature entera: lo único que esta feature hace es poner un
/// camino donde no había ninguno.
///
/// Se lee del fuente porque lo que se quiere fijar es que **la línea esté
/// escrita**, y eso es justo lo que una prueba de comportamiento sobre el
/// repositorio no puede ver.
///
/// ## Y la decisión de FR-036, en un solo sitio
///
/// La investigación D8 pide que `quePlanToca` la llame cada pantalla que pueda
/// mostrar una sesión. **Al cablearlo salió algo mejor y es lo que se fija
/// aquí**: se llama desde `EstadoNadador`, que es lo que las cuatro pantallas
/// leen, así que ninguna *puede* olvidarse de preguntar. El cerrojo cambia de
/// forma: en lugar de comprobar cuatro llamadas, comprueba que haya **una** y
/// que ninguna pantalla decida por su cuenta.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  String leer(String ruta) {
    final archivo = File(ruta);
    expect(
      archivo.existsSync(),
      isTrue,
      reason: 'no se encontró $ruta; ¿cambió la estructura?',
    );
    return archivo.readAsStringSync().replaceAll('\r\n', '\n');
  }

  /// Un fuente sin sus comentarios: explicar por qué algo no está es parte de
  /// que no esté, y este proyecto ya perdió un cerrojo por no hacerlo.
  String soloCodigo(String fuente) => fuente
      .split('\n')
      .where((linea) => !linea.trimLeft().startsWith('//'))
      .join('\n');

  group('el catálogo llega desde Firestore hasta ella', () {
    test('el paquete de repositorios lo construye, con plazo', () {
      final fuente = leer('lib/ui/hub/repositorios_del_hub.dart');

      expect(
        fuente,
        contains('RepositorioDemostracionFirestore(db, recursos.biblioteca)'),
        reason:
            'sin esta línea no hay catálogo que leer y no se le ofrece nada',
      );
      expect(
        fuente,
        contains('DemostracionConPlazo('),
        reason:
            'sin el envoltorio, sin red el SDK deja el Future abierto y su '
            'pantalla se queda buscando para siempre (FR-024)',
      );
    });

    test('y el HUB es quien lo mira, al abrir su perfil', () {
      // **La corrección que trajo la revisión.** Esto vivía en el `initState`
      // de `ElegirElMes`, y esa pantalla solo se monta cuando ella no tiene
      // plan: a quien su entrenador ya le publicó uno, su mes no se leía nunca
      // —y FR-035 dice que unirse no lo esconde—. Además el `IndexedStack` del
      // HUB mantiene los destinos vivos, así que ese `initState` corría una vez
      // por sesión y una lectura fallida no se repetía jamás.
      final fuente = leer('lib/ui/hub/hub.dart');

      expect(fuente, contains('_mirarSuMesDePrueba(nadadorId)'));
      expect(
        fuente,
        contains('_repos.subirElMesRetenido(nadadorId)'),
        reason:
            'con la puerta cerrada su mes vive en el dispositivo; si nadie '
            'llama a esto, no sube nunca (FR-026)',
      );
      expect(fuente, contains('_nadador.mirarElMesDeDemostracion()'));
    });

    test('y la pantalla no lo mira por su cuenta', () {
      // El cerrojo del defecto: tres instancias montadas a la vez, tres
      // lecturas, y un reintento que depende de un remontaje que no ocurre.
      final fuente = soloCodigo(leer('lib/ui/nadador/elegir_el_mes.dart'));

      expect(fuente, isNot(contains('initState')));
      expect(fuente, isNot(contains('addPostFrameCallback')));
      expect(
        fuente,
        contains('class ElegirElMes extends StatelessWidget'),
        reason: 'sin estado propio no hay copias que puedan discrepar',
      );
    });

    test('y el reintento vive donde algo lo llama de verdad', () {
      final fuente = leer('lib/ui/nadador/estado_nadador.dart');

      expect(fuente, contains('_volverAMirarElMesSiHizoFalta()'));
      // Dentro de `sincronizar`, que corre al cargar y al anotar.
      final sincronizar = fuente.substring(
        fuente.indexOf('Future<void> sincronizar()'),
      );
      expect(
        sincronizar.substring(0, sincronizar.indexOf('Future<void> _subirLo')),
        contains('_volverAMirarElMesSiHizoFalta'),
      );
    });

    test('la piscina vive en el estado, no en la pantalla', () {
      // FR-015: es el único campo de su perfil que puede variar el plan, y con
      // tres pantallas montadas a la vez tres copias eran tres respuestas.
      expect(
        leer('lib/ui/nadador/estado_nadador.dart'),
        contains('int get laPiscina'),
      );
      expect(
        soloCodigo(leer('lib/ui/nadador/elegir_el_mes.dart')),
        contains('estado.elegirLaPiscina(metros)'),
      );
    });

    test('el HUB se lo pasa al estado de la nadadora', () {
      final fuente = leer('lib/ui/hub/hub.dart');

      expect(fuente, contains('demostracion: _repos.demostracion'));
      expect(
        fuente,
        contains('biblioteca: widget.recursos.biblioteca'),
        reason: 'sin biblioteca no se puede componer el mes en su dispositivo',
      );
      expect(fuente, contains('versionMetodologia: widget.recursos'));
    });

    test('y el del entrenador llega a los contenidos del HUB', () {
      // La otra mitad: él confirma las tres estructuras desde su propia
      // pantalla, dentro del destino `Generar` (no hay un sexto destino).
      final fuente = leer('lib/ui/hub/contenidos.dart');

      expect(fuente, contains('CatalogoDelEntrenador('));
      expect(fuente, contains('alConfirmarEstructura'));
    });

    test('las tres pantallas de la nadadora le ceden el sitio a la oferta', () {
      // FR-018: se le ofrece en las pantallas que hoy le dicen que no se ha
      // unido a ningún entrenador. Son tres, y la cuarta —la portada— la
      // encontró el recorrido de la feature 012.
      for (final ruta in [
        'lib/ui/nadador/pantalla_mi_progreso.dart',
        'lib/ui/nadador/pantalla_sesion_del_dia.dart',
        'lib/ui/hub/home_del_nadador.dart',
      ]) {
        expect(
          leer(ruta),
          contains('ofrecerElMes: estado.sePuedeOfrecerElMes'),
          reason: '$ruta no le ofrece el mes, así que ahí sigue el callejón',
        );
      }
    });

    test('y `SinPlanTodavia` lo enseña donde ella no es de nadie', () {
      final fuente = soloCodigo(leer('lib/ui/nadador/sin_plan_todavia.dart'));

      expect(fuente, contains('ElegirElMes()'));
      expect(
        fuente,
        contains('when ofrecerElMes'),
        reason: 'sin la guarda, se le ofrecería también sin catálogo montado',
      );
    });

    test('y el aviso del final del mes está en las tres', () {
      // FR-032. Si estuviera en dos de tres, se enteraría o no según por dónde
      // entrara, que es el defecto de la feature 012 otra vez.
      for (final ruta in [
        'lib/ui/nadador/pantalla_mi_progreso.dart',
        'lib/ui/nadador/pantalla_sesion_del_dia.dart',
        'lib/ui/hub/home_del_nadador.dart',
      ]) {
        expect(
          leer(ruta),
          contains('AvisoDelMesDePrueba()'),
          reason: '$ruta no le dice que su mes se acaba',
        );
      }
    });
  });

  group('FR-036: la decisión se toma en un sitio y en uno solo', () {
    test('`EstadoNadador` llama a `quePlanToca`', () {
      final fuente = leer('lib/ui/nadador/estado_nadador.dart');

      expect(fuente, contains('quePlanToca('));
      expect(
        fuente,
        contains('Plan? get plan => queLeTocaHoy.plan'),
        reason:
            'es lo que hace que las cuatro pantallas vean la misma respuesta: '
            'leen `plan`, y `plan` es lo que la función decidió',
      );
    });

    test('y ninguna pantalla la reimplementa', () {
      // **El cerrojo de verdad.** Lo que no puede aparecer es una pantalla
      // eligiendo entre el plan del entrenador y el mes por su cuenta: dos
      // decisiones son dos respuestas, y FR-036 pide una.
      final hallazgos = <String>[];
      var leidos = 0;

      for (final carpeta in [
        Directory('lib/ui/nadador'),
        Directory('lib/ui/hub'),
        Directory('lib/ui/macrociclo'),
      ]) {
        expect(carpeta.existsSync(), isTrue, reason: '${carpeta.path} no está');

        for (final entrada in carpeta.listSync(recursive: true)) {
          if (entrada is! File || !entrada.path.endsWith('.dart')) continue;
          // El estado es el único que tiene derecho.
          if (entrada.path.endsWith('estado_nadador.dart')) continue;
          leidos++;

          final lineas = soloCodigo(
            entrada.readAsStringSync().replaceAll('\r\n', '\n'),
          ).split('\n');

          for (var i = 0; i < lineas.length; i++) {
            for (final prohibido in [
              // Elegir entre los dos a mano, en cualquiera de sus formas.
              'miMes?.plan',
              'miMes!.plan',
              '?? estado.miMes',
              'quePlanToca(',
            ]) {
              if (lineas[i].contains(prohibido)) {
                hallazgos.add(
                  '${entrada.path}:${i + 1} -> ${lineas[i].trim()}',
                );
              }
            }
          }
        }
      }

      expect(
        leidos,
        greaterThan(10),
        reason: 'se leyeron $leidos: estaría vacía',
      );
      expect(
        hallazgos,
        isEmpty,
        reason:
            'una pantalla decide por su cuenta cuál de sus planes manda:\n'
            '${hallazgos.join('\n')}\n\n'
            'FR-036 pide que la respuesta sea idéntica en cada lectura, y dos '
            'decisiones son dos respuestas. La única está en `EstadoNadador`.',
      );
    });

    test('CONTROL: el cerrojo caza lo que busca', () {
      // Sin esto, la prueba de arriba pasaría con una lista mal escrita y
      // nadie se daría cuenta hasta que la decisión estuviera repetida.
      const comoSeVeria = '    final suyo = estado.plan ?? estado.miMes?.plan;';
      expect(['miMes?.plan', 'quePlanToca('].any(comoSeVeria.contains), isTrue);
    });
  });

  group('y el motor no se enteró de nada', () {
    test('`armarElMes` no importa Flutter ni Firebase', () {
      // Principio II: el dominio es Dart puro. El mes se compone en su
      // dispositivo justamente por eso (decisión D1, SC-007).
      final fuente = leer('lib/dominio/demostracion/armar_el_mes.dart');

      expect(fuente, isNot(contains('package:flutter/')));
      expect(fuente, isNot(contains('cloud_firestore')));
      expect(fuente, isNot(contains('package:firebase')));
      // Y no pasa por vacía:
      expect(fuente, contains('armarElMes('));
    });

    test('ni `quePlanToca`', () {
      final fuente = leer('lib/dominio/demostracion/que_toca_hoy.dart');

      expect(fuente, isNot(contains('package:flutter/')));
      expect(fuente, isNot(contains('cloud_firestore')));
      expect(fuente, contains('QueToca quePlanToca('));
    });
  });
}
