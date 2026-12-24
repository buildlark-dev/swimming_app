/// El vídeo aparece **solo donde el contrato dice** (feature 019, T022).
///
/// ## Qué afirmaba antes esta prueba, y por qué cambia
///
/// Se llamaba `el_video_no_se_asoma_test.dart` y afirmaba que la palabra no
/// aparecía en **ninguna** pantalla. Era correcto mientras la capacidad no
/// existía: el campo estaba en el modelo y la puerta en las reglas, pero subir
/// un vídeo no se podía, y un control que la app no puede cumplir es una
/// promesa que no debería hacer.
///
/// La feature 019 construye esa capacidad, así que esa afirmación deja de ser
/// verdad **a propósito**. No se borra el cerrojo: se le cambia la pregunta,
/// que es lo que distingue levantar una negativa de quitarla por el medio.
///
/// ## Lo que afirma ahora, y por qué sigue valiendo la pena
///
/// Que el vídeo aparezca **solo** en los archivos que el contrato nombra. El
/// peligro ya no es insinuar una capacidad que no existe; es que se filtre a
/// pantallas que no deberían saber que existe —la del entrenador planificando,
/// los ajustes de apariencia, el macrociclo—, y con ella la idea de que
/// cualquier sitio es buen sitio para enseñar la grabación de una menor.
///
/// Una lista explícita obliga a que añadirlo a una pantalla nueva sea un acto
/// deliberado con nombre y apellidos, no un descuido que nadie ve.
///
/// ## Las dos guardas contra el vacío
///
/// Un cerrojo que lee código puede quedarse en verde por no encontrar nada, y
/// entonces no vigila: es lo que le pasó al de la 026 en su primera pasada. Así
/// que aquí se comprueba, además de lo que se busca:
///
/// 1. que se leyeron archivos de verdad; y
/// 2. que **cada archivo de la lista menciona el vídeo**. Una entrada que
///    sobra —porque se renombró el archivo, o porque se quitó el vídeo de
///    ahí— hace fallar la prueba en lugar de ensanchar la lista en silencio.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Dónde puede hablarse de vídeo dentro de `lib/ui`, y nada más.
///
/// Cada ruta está aquí porque el contrato (`contracts/ui.md`) la pone. Añadir
/// una es una decisión, no un arreglo.
const permitidos = <String>{
  // Lo que ella entrena y lo que su familia autorizó: la puerta del alcance
  // de vídeo y cómo se pide.
  'lib/ui/nadador/estado_nadador.dart',
  // `resultado_de_pedir_el_alcance.dart` NO está aquí, y no por descuido: solo
  // nombra el vídeo en sus comentarios, y los comentarios no cuentan. Estuvo
  // en la lista durante un minuto y la guarda de entradas muertas la tiró en
  // su primera pasada, que es exactamente para lo que existe esa guarda.
  // Donde se cablea la puerta y la petición del alcance.
  'lib/ui/hub/hub.dart',
  // La fila donde el entrenador ya está leyendo: el control de ver el vídeo y
  // el aviso de que ya no se guarda. Están aquí y no en una pantalla aparte
  // por lo mismo que la pregunta (FR-017): un vídeo de una sesión se entiende
  // al lado de la sesión.
  'lib/ui/analisis/sesion_y_respuesta.dart',
  // **Las dos de la 020, y están aquí como acto deliberado.** Hablan de vídeo
  // porque la cuota se mide en vídeos: lo que un nivel incluye y cuántos le
  // quedan este mes. No enseñan ninguno —ni lo reproducen, ni lo nombran por
  // su nadadora, ni dicen dónde está—, que es lo que este cerrojo protege.
  // Dicen un número.
  'lib/ui/suscripcion/pantalla_niveles.dart',
  'lib/ui/suscripcion/cuota_de_video.dart',
  // Y la de su suscripción, por lo mismo: lo que se lee al vencer nombra los
  // vídeos para decir que **siguen ahí** (FR-029). Un vencimiento no es un
  // borrado, y callárselo dejaría a alguien pensando que lo perdió.
  'lib/ui/suscripcion/pantalla_suscripcion.dart',
  // **Las de la 019b, y es la negativa que esta feature levanta.**
  //
  // La 019 construyó cómo pedirle a una familia el alcance de vídeo y ninguna
  // pantalla lo llamaba, así que ninguna familia pudo autorizarlo nunca. El
  // control que lo pide vive en la ficha de la nadadora, donde el entrenador ya
  // trabaja con ella, y el callback viaja por la cadena del hub hasta allí.
  //
  // Las tres de la cadena hablan de vídeo **solo para pasar el callback**: no
  // enseñan ninguno, no lo nombran por su nadadora y no dicen dónde está, que
  // es lo que este cerrojo protege. El control sí habla de grabar, y ese es su
  // trabajo: decirle a la familia exactamente qué se le está pidiendo.
  'lib/ui/video/pedir_el_alcance_de_video.dart',
  'lib/ui/nadadores/pantalla_perfiles.dart',
  'lib/ui/hub/planes_del_entrenador.dart',
  'lib/ui/hub/contenidos.dart',
  // **Y las dos con las que ella manda uno**, que es la otra mitad de la
  // negativa que esta feature levanta: `guardarElVideo` llevaba desde la 019
  // escrito y probado sin un solo llamante.
  //
  // La suya va en la pantalla de su sesión y no en una aparte por lo mismo que
  // la del entrenador va junto a la sesión (FR-017): un vídeo de una sesión se
  // entiende al lado de la sesión. Habla de grabar porque eso es lo que ella
  // está haciendo, y de las cinco negativas porque cada una dice qué pasó de
  // verdad; sigue sin enseñar ninguno, ni nombrarlo por su nadadora, ni decir
  // dónde está.
  'lib/ui/video/mandar_un_video.dart',
  'lib/ui/nadador/pantalla_sesion_del_dia.dart',
  // **Y las dos del camino de lectura, que es lo que NO existía en absoluto.**
  //
  // Las reglas de Firestore y de Storage que protegen los vídeos llevaban desde
  // la 020 desplegadas y probadas, y nada en la app las ejercitaba: no había
  // forma de ver un vídeo sin abrir la consola de Firebase.
  //
  // Estas SÍ enseñan vídeos, y ahí está la diferencia con las de arriba: es su
  // trabajo. Por eso están en la ficha de la nadadora, debajo de donde se pide
  // el permiso —pedir que la graben y ver lo que llegó son las dos mitades de
  // la misma conversación con la misma familia— y en ningún otro sitio. Este
  // cerrojo es lo que impide que mañana aparezcan en el macrociclo o en los
  // ajustes de apariencia.
  'lib/ui/video/videos_de_una_nadadora.dart',
  'lib/ui/video/sus_videos.dart',
};

void main() {
  test('el vídeo solo aparece donde el contrato lo pone', () {
    final carpeta = Directory('lib/ui');
    expect(
      carpeta.existsSync(),
      isTrue,
      reason: 'no se encontró lib/ui; ¿cambió la estructura?',
    );

    final mencionan = <String>{};
    final fuera = <String>[];
    var archivosLeidos = 0;

    for (final entrada in carpeta.listSync(recursive: true)) {
      if (entrada is! File || !entrada.path.endsWith('.dart')) continue;

      archivosLeidos++;
      final ruta = entrada.path.replaceAll(r'\', '/');

      final lineas = entrada.readAsLinesSync();
      for (var i = 0; i < lineas.length; i++) {
        final limpia = lineas[i].trimLeft();

        // Los comentarios pueden nombrarlo: explicar por qué algo está o no
        // está es parte de que lo esté o no. Se vigila el código.
        if (limpia.startsWith('//') || limpia.startsWith('///')) continue;

        final enMinusculas = lineas[i].toLowerCase();
        if (enMinusculas.contains('video') || enMinusculas.contains('vídeo')) {
          mencionan.add(ruta);
          if (!permitidos.contains(ruta)) {
            fuera.add('$ruta:${i + 1} -> ${lineas[i].trim()}');
          }
        }
      }
    }

    // Guarda 1: que se haya leído algo.
    expect(
      archivosLeidos,
      greaterThan(20),
      reason: 'se leyeron $archivosLeidos archivos: la prueba estaría vacía',
    );

    // Guarda 2: que la lista no tenga entradas muertas. Sin esto, la lista
    // crece y nadie la poda, y un cerrojo con una lista que ya no describe
    // nada es un cerrojo que pasa siempre.
    final sobran = permitidos.difference(mencionan);
    expect(
      sobran,
      isEmpty,
      reason:
          'estos archivos están en la lista de permitidos y ya no mencionan '
          'vídeo: $sobran. Quítalos de la lista en vez de dejarla crecer',
    );

    expect(
      fuera,
      isEmpty,
      reason:
          'el vídeo se asomó a una pantalla que el contrato no nombra. Si es '
          'a propósito, añádela a `permitidos` con su razón; si no, es la '
          'grabación de una menor apareciendo donde nadie decidió que '
          'apareciera',
    );
  });
}
