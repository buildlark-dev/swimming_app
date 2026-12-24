/// **La primera vez que el principio VII tiene cómo hacerse cumplir.**
///
/// Su primera frase no habla de dependencias: exige que cada feature entregue
/// una rebanada vertical que una persona real pueda usar de punta a punta —dato
/// → regla → pantalla—. La 019 entregó las dos primeras y ninguna pantalla, y
/// nada en este proyecto lo medía. Por eso se desplegó.
///
/// Esta prueba recorre `lib/` y exige que todo mecanismo construido tenga SUS
/// DOS EXTREMOS: algo que lo llama, y algo a lo que llega.
///
/// ## LA PREDICCIÓN, ESCRITA ANTES DE CORRERLA (2026-12-24)
///
/// Esta prueba **tiene que fallar ahora mismo**, y sobre su propia afirmación,
/// no sobre un import que falte. Encuentra CUATRO mecanismos con un solo
/// extremo:
///
///   1. `guardarElVideo` (lib/dominio/video/guardar_un_video.dart:128) — escrito,
///      probado, y sin un solo llamante.
///   2. `VideoEnStorage` (lib/datos/video/video_en_storage.dart:17) — no se
///      construye en ningún sitio.
///   3. `pedirElAlcanceDeVideo` (lib/ui/nadador/estado_nadador.dart:607) —
///      ninguna pantalla lo llama, así que **ninguna familia ha podido autorizar
///      nunca el vídeo de su hija**.
///   4. No hay camino de lectura en absoluto: nada devuelve los vídeos de nadie.
///
/// Si PASA antes del cambio, los cuatro extremos no están donde la spec dice:
/// PARAR, averiguar dónde están de verdad y escribirlo en research.md antes de
/// tocar producción.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Un mecanismo y sus dos extremos, nombrados por lo que se busca en la fuente.
class _Mecanismo {
  const _Mecanismo(this.queEs, {required this.declara, required this.usa});

  /// Cómo se llama, para que el fallo diga qué falta y no «algo falta».
  final String queEs;

  /// Lo que aparece donde se declara.
  final String declara;

  /// Lo que aparece donde se usa. **Tiene que ser distinto de [declara]**, o la
  /// prueba se daría por satisfecha con la propia declaración.
  final String usa;
}

/// **Los mecanismos que esta feature completa.**
///
/// La lista es explícita a propósito. Una prueba que intentara deducir «todo
/// mecanismo» de la forma del código acabaría midiendo su propio heurístico;
/// esto mide una afirmación concreta que alguien escribió y que se puede
/// discutir.
const _losCuatro = <_Mecanismo>[
  _Mecanismo(
    'subir un vídeo',
    declara: 'Future<ResultadoDeGuardar> guardarElVideo(',
    usa: 'guardarElVideo(',
  ),
  _Mecanismo(
    'escribir el vídeo en Storage',
    declara: 'class VideoEnStorage',
    usa: 'VideoEnStorage(',
  ),
  _Mecanismo(
    'pedirle a su familia el alcance de vídeo',
    declara: 'Future<ResultadoDePedirElAlcance> pedirElAlcanceDeVideo(',
    usa: 'pedirElAlcanceDeVideo(',
  ),
  _Mecanismo(
    'leer los vídeos de una nadadora',
    // **Y la declaración es la del ADAPTADOR, no la del puerto**, igual que la
    // entrada de `VideoEnStorage` de arriba. Puesto en el puerto, el archivo
    // del adaptador —que contiene su propio constructor— contaba como uso, y
    // la compuerta volvía a quedarse en verde con el lector desenchufado. La
    // guarda que excluye el archivo declarante solo funciona si lo que se
    // declara y lo que se usa son la misma cosa.
    declara: 'class LosVideosEnFirestore',
    // **Se vigila el ADAPTADOR y no el nombre del puerto, y se cambió aquí
    // tras medirlo.**
    //
    // Decía `usa: 'LosVideosDe'`, y al desenchufar el lector del hub la
    // compuerta siguió en verde: una ANOTACIÓN DE TIPO —`LosVideosDe? get
    // _lector`— contaba como uso, así que un lector que no construye nada
    // parecía enchufado. Es exactamente la clase de prueba ciega que esta
    // feature existe para cazar, y le pasó a su propio instrumento.
    //
    // Construir el adaptador es lo único que no se puede fingir con una firma.
    usa: 'LosVideosEnFirestore(',
  ),
  // **El quinto, y entró aquí el mismo día que se escribió.**
  //
  // No estaba en la predicción porque no existía: lo trajo la 019b junto con
  // el selector. Está vigilado desde el primer minuto justamente porque es el
  // caso donde un extremo suelto NO SE VE: si nadie pregunta por el vídeo que
  // Android se llevó por delante, el vídeo se pierde sin un solo error, sin
  // una negativa y sin nada en los registros. Es el modo de fallo más
  // silencioso de toda la feature.
  _Mecanismo(
    'recoger el vídeo que Android se llevó por delante',
    declara: 'Future<VideoElegido?> loQueSePerdio(',
    usa: 'loQueSePerdio(',
  ),
];

void main() {
  group('la rebanada llega entera', () {
    test('cada mecanismo construido tiene sus dos extremos', () {
      // Se lee DENTRO de la prueba: `expect` fuera de una lanza
      // `OutsideTestException`.
      final fuentes = <String, String>{};
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is File && f.path.endsWith('.dart')) {
          fuentes[f.path] = f.readAsStringSync();
        }
      }

      // **Guarda anti-vacío.** No es paranoia: el cerrojo equivalente de la 020
      // falló exactamente así el 2026-12-24 —el cuerpo que inspeccionaba cambió
      // de forma, encontró cero campos, y la guarda lo dijo en vez de pasar
      // callando—. Sin esto, un cambio en la forma del árbol deja esta prueba
      // mirando nada y en verde.
      expect(
        fuentes.length,
        greaterThan(100),
        reason: 'solo se leyeron ${fuentes.length} archivos de lib/',
      );

      final sueltos = <String>[];
      for (final m in _losCuatro) {
        final dondeSeDeclara = <String>[];
        final dondeSeUsa = <String>[];
        for (final entrada in fuentes.entries) {
          if (entrada.value.contains(m.declara)) {
            dondeSeDeclara.add(entrada.key);
          }
          // Un archivo que solo contiene la declaración no cuenta como uso: si
          // no, todo mecanismo se usaría a sí mismo y la prueba no mediría nada.
          if (entrada.value.contains(m.usa) &&
              !entrada.value.contains(m.declara)) {
            dondeSeUsa.add(entrada.key);
          }
        }

        if (dondeSeDeclara.isEmpty) {
          sueltos.add('«${m.queEs}» no se declara en ninguna parte');
        } else if (dondeSeUsa.isEmpty) {
          sueltos.add(
            '«${m.queEs}» se declara en ${dondeSeDeclara.first} '
            'y NADIE lo usa',
          );
        }
      }

      expect(
        sueltos,
        isEmpty,
        reason:
            'mecanismos con un solo extremo:\n  ${sueltos.join('\n  ')}\n\n'
            'El principio VII exige la rebanada entera: dato → regla → '
            'pantalla. Un mecanismo que llega a uno solo de sus extremos se '
            'despliega, pasa sus pruebas y no lo usa nadie.',
      );
    });
  });
}
