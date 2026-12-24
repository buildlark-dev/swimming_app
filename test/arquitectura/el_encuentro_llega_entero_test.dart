/// **La compuerta de la 021, y afirma algo que hoy es falso.**
///
/// Esta feature es de las que AÑADEN, como la 019, la 020 y la 019b: no hay un
/// defecto que reproducir. Así que la compuerta no puede fallar porque falte un
/// fichero —eso es un error de compilación disfrazado de prueba, y la 027 ya lo
/// pagó—. Tiene que afirmar algo sobre el sistema TAL Y COMO ESTÁ, dentro de
/// código que YA EXISTE, y fallar sobre su propia afirmación.
///
/// La afirmación es esta: **una prestación que la fuente única de verdad VENDE
/// tiene que leerse en el dominio, y no solo pintarse en una pantalla.** Una
/// cifra que únicamente se enseña es una promesa sin nada detrás.
///
/// ## LA PREDICCIÓN, ESCRITA ANTES DE CORRERLA (2026-12-24)
///
/// Esta prueba **tiene que fallar ahora mismo**, y sobre su propia afirmación.
/// La asimetría está medida:
///
///   * `videosAlMes` se lee en `lib/dominio/suscripcion/cuota_del_mes.dart`
///     —donde se ACTÚA sobre ella— y además se enseña en
///     `lib/ui/suscripcion/pantalla_niveles.dart`. Tiene sus dos extremos.
///   * `encuentrosAlMes` se lee en UN SOLO SITIO de todo el proyecto,
///     `lib/ui/suscripcion/pantalla_niveles.dart:219`, **que la ENSEÑA**. Cero
///     lectores en `lib/dominio/` fuera de su propia declaración. Premium cobra
///     por un encuentro al mes y no hay nada que lo reserve, lo sostenga, lo
///     cuente ni lo entregue.
///
/// Si PASA antes del cambio: PARAR, averiguar dónde se lee de verdad y
/// escribirlo en research.md antes de tocar producción.
///
/// ## Y la lección que la 019b pagó, absorbida aquí
///
/// Su compuerta NO disparó dos veces al desenchufar el lector: primero porque
/// una ANOTACIÓN DE TIPO contaba como uso, y después porque la entrada declaraba
/// el PUERTO mientras usaba el ADAPTADOR, así que el archivo del adaptador
/// contaba como uso de sí mismo. **Una compuerta que casa un nombre de tipo no
/// distingue un cable de una firma.** Por eso [_Mecanismo] empareja una
/// DECLARACIÓN DE CLASE con SU CONSTRUCCIÓN, y por eso los mecanismos que esta
/// feature construye se añaden aquí SEGÚN SE ESCRIBEN y no antes: una entrada
/// que hoy diría «no se declara en ninguna parte» mediría la ausencia del
/// fichero, que es justo lo que esta compuerta no puede hacer.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Una prestación que la fuente única vende, y dónde tiene que leerse.
class _Prestacion {
  const _Prestacion(this.campo, {required this.vende});

  /// El campo de `Nivel`, tal y como se escribe en la fuente.
  final String campo;

  /// Qué vende, para que el fallo diga qué promesa está vacía.
  final String vende;
}

const _lasPrestaciones = <_Prestacion>[
  _Prestacion('videosAlMes', vende: 'vídeos de análisis al mes'),
  _Prestacion('encuentrosAlMes', vende: 'un encuentro virtual al mes'),
];

/// Un mecanismo y sus dos extremos. Misma forma que la compuerta de la 019b,
/// por la razón que su propio archivo documenta.
class _Mecanismo {
  const _Mecanismo(this.queEs, {required this.declara, required this.usa});

  final String queEs;

  /// Lo que aparece donde se declara. **Una clase**, no un puerto.
  final String declara;

  /// Lo que aparece donde se usa. **Su construcción**, que es lo único que no
  /// se puede fingir con una firma.
  final String usa;
}

/// **Los mecanismos que esta feature construye.**
///
/// Vacía al escribir la compuerta, a propósito: ver la nota de la cabecera.
/// Cada fase añade los suyos cuando el código existe.
const _losMecanismos = <_Mecanismo>[
  // Cada entrada empareja una DECLARACION DE CLASE con SU CONSTRUCCION, por lo
  // que la compuerta de la 019b pagó dos veces: una anotación de tipo contaba
  // como uso, y una entrada que declaraba el puerto mientras usaba el
  // adaptador contaba el archivo del adaptador como uso de sí mismo.
  _Mecanismo(
    'saber de plazas de encuentro',
    declara: 'class EncuentrosEnFirestore',
    usa: 'EncuentrosEnFirestore(',
  ),
  _Mecanismo(
    'contar los encuentros gastados',
    declara: 'class EncuentrosGastadosEnFirestore',
    usa: 'EncuentrosGastadosEnFirestore(',
  ),
  _Mecanismo(
    'la pantalla donde ella reserva',
    declara: 'class ReservarUnEncuentro',
    usa: 'ReservarUnEncuentro(',
  ),
  _Mecanismo(
    'la pantalla donde él ofrece sus medias horas',
    declara: 'class PlazasDelEntrenador',
    usa: 'PlazasDelEntrenador(',
  ),
  _Mecanismo(
    'reservar, con sus tres puertas',
    declara: 'Future<ResultadoDeReservar> reservarUnEncuentro(',
    usa: 'reservarUnEncuentro(',
  ),
  _Mecanismo(
    'soltar la plaza con su ventana de horas',
    declara: 'Future<ResultadoDeSoltar> soltarLaPlaza(',
    usa: 'soltarLaPlaza(',
  ),
];

void main() {
  group('el encuentro llega entero', () {
    /// Se lee DENTRO de la prueba: `expect` fuera de una lanza
    /// `OutsideTestException`.
    Map<String, String> leerLib() {
      final fuentes = <String, String>{};
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is File && f.path.endsWith('.dart')) {
          fuentes[f.path] = f.readAsStringSync();
        }
      }
      return fuentes;
    }

    test('lo que un nivel vende se lee en el dominio, no solo se enseña', () {
      final fuentes = leerLib();

      // **Guarda anti-vacío.** No es paranoia: el cerrojo equivalente de la 020
      // falló exactamente así —el cuerpo que inspeccionaba cambió de forma,
      // encontró cero campos, y la guarda lo dijo en vez de pasar callando—.
      expect(
        fuentes.length,
        greaterThan(100),
        reason: 'solo se leyeron ${fuentes.length} archivos de lib/',
      );

      final promesasVacias = <String>[];
      for (final p in _lasPrestaciones) {
        final enElDominio = <String>[];
        final enLaUi = <String>[];
        for (final entrada in fuentes.entries) {
          if (!entrada.value.contains(p.campo)) continue;
          // El archivo que DECLARA la prestación no cuenta: si no, toda
          // prestación se leería a sí misma y la prueba no mediría nada.
          // **El nombre se compara ENTERO, y se corrigió aquí tras medirlo.**
          //
          // Decía `endsWith('niveles.dart')`, y `pantalla_niveles.dart`
          // TAMBIÉN termina en eso: la guarda que excluye el archivo
          // declarante estaba excluyendo la pantalla, así que el fallo decía
          // «se enseña en ningún sitio» de una cifra que se enseña en la
          // línea 219. La prueba fallaba por la razón correcta y lo contaba
          // mal, que es la mitad de una prueba ciega.
          if (entrada.key.split(Platform.pathSeparator).last ==
              'niveles.dart') {
            continue;
          }
          if (entrada.key.contains('${Platform.pathSeparator}dominio'
              '${Platform.pathSeparator}')) {
            enElDominio.add(entrada.key);
          }
          if (entrada.key.contains('${Platform.pathSeparator}ui'
              '${Platform.pathSeparator}')) {
            enLaUi.add(entrada.key);
          }
        }

        if (enElDominio.isEmpty) {
          promesasVacias.add(
            '«${p.vende}» (${p.campo}) se enseña en '
            '${enLaUi.isEmpty ? 'ningún sitio' : enLaUi.first} '
            'y NO SE LEE EN EL DOMINIO: nada actúa sobre ella',
          );
        }
      }

      expect(
        promesasVacias,
        isEmpty,
        reason:
            'prestaciones vendidas y no entregadas:\n  '
            '${promesasVacias.join('\n  ')}\n\n'
            'Una cifra que solo se pinta es una promesa sin nada detrás. El '
            'nivel la cobra, la pantalla la anuncia, y no hay ni una línea que '
            'la haga cumplir.',
      );
    });

    test('cada mecanismo construido tiene sus dos extremos', () {
      final fuentes = leerLib();

      expect(
        fuentes.length,
        greaterThan(100),
        reason: 'solo se leyeron ${fuentes.length} archivos de lib/',
      );

      final sueltos = <String>[];
      for (final m in _losMecanismos) {
        final dondeSeDeclara = <String>[];
        final dondeSeUsa = <String>[];
        for (final entrada in fuentes.entries) {
          if (entrada.value.contains(m.declara)) {
            dondeSeDeclara.add(entrada.key);
          }
          // Un archivo que solo contiene la declaración no cuenta como uso.
          if (entrada.value.contains(m.usa) &&
              !entrada.value.contains(m.declara)) {
            dondeSeUsa.add(entrada.key);
          }
        }

        if (dondeSeDeclara.isEmpty) {
          sueltos.add('«${m.queEs}» no se declara en ninguna parte');
        } else if (dondeSeUsa.isEmpty) {
          sueltos.add(
            '«${m.queEs}» se declara en ${dondeSeDeclara.first} y NADIE '
            'lo construye',
          );
        }
      }

      expect(
        sueltos,
        isEmpty,
        reason:
            'mecanismos con un solo extremo:\n  ${sueltos.join('\n  ')}\n\n'
            'El principio VII exige la rebanada entera: dato → regla → '
            'pantalla.',
      );
    });
  });
}
