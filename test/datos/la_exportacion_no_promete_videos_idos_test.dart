// La exportación nombra lo que existe, y nada más (FR-019, T050).
//
// Lo que esta prueba impide: que el archivo que ella se lleva prometa un vídeo
// que ya no se puede recuperar. Quien lo abra dentro de dos años buscaría una
// ruta que no lleva a ninguna parte, y eso es peor que no mencionarlo, porque
// parece que algo se perdió por el camino.

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/exportacion.dart';
import 'package:natacion_app/dominio/video/video.dart';

import '../dominio/analisis/dobles_de_analisis.dart';

Video _video({required String id, required DateTime subidoEn, DateTime? visto}) =>
    Video(
      id: id,
      nadadorId: 'u-ana',
      peticionId: 'u-ana|plan-1|s1',
      subidoEn: subidoEn,
      vistoEn: visto,
    );

void main() {
  const exportacion = Exportacion();
  // El doble que ya usan las pruebas de análisis: no se monta uno nuevo.
  final plan = mesociclo(id: 'plan-1', sesiones: const []);
  final ahora = DateTime(2026, 12, 22);

  // Vive, porque se subió ayer.
  final vivo = _video(id: 'v-vivo', subidoEn: DateTime(2026, 12, 21));
  // Vencido, porque se subió hace más del plazo.
  final vencido = _video(
    id: 'v-vencido',
    subidoEn: ahora.subtract(
      const Duration(days: diasQueSeGuardaUnVideo + 1),
    ),
  );

  test('un vídeo vivo se nombra, con su plazo', () {
    final doc = exportacion.paraElNadador(
      plan,
      videos: [vivo],
      ahora: ahora,
    );

    // Primero que exista lo que se va a mirar (lección de la 017).
    expect(doc.containsKey('misVideos'), isTrue, reason: 'no salió la clave');

    final suyos = doc['misVideos'] as List;
    expect(suyos, hasLength(1));
    expect((suyos.single as Map)['id'], 'v-vivo');
    expect(
      (suyos.single as Map)['seGuardaHasta'],
      vivo.terminaEn.toIso8601String(),
      reason: 'el plazo declarado va en el archivo: es la promesa que se hizo',
    );
  });

  test('un vídeo vencido NO se nombra', () {
    final doc = exportacion.paraElNadador(
      plan,
      videos: [vencido],
      ahora: ahora,
    );

    expect(
      doc.containsKey('misVideos'),
      isFalse,
      reason:
          'la exportación nombró un vídeo que ya no se puede recuperar: eso '
          'promete un archivo que no está',
    );
  });

  test('con los dos, solo sale el que vive', () {
    // **El caso que impide que las dos de arriba pasen en vacío**: si la
    // exportación lo filtrara todo, la primera se cae; si no filtrara nada, la
    // segunda. Esta mueve el eje con los dos presentes a la vez.
    final doc = exportacion.paraElNadador(
      plan,
      videos: [vivo, vencido],
      ahora: ahora,
    );

    final suyos = doc['misVideos'] as List;
    expect(suyos, hasLength(1));
    expect((suyos.single as Map)['id'], 'v-vivo');
  });

  test('sin vídeos no hay clave vacía', () {
    // Donde no hay nada que contar no se escribe una clave que haga pensar que
    // algo se perdió.
    final doc = exportacion.paraElNadador(plan, ahora: ahora);

    expect(doc.containsKey('misVideos'), isFalse);
    // Y lo demás sigue exportándose: lo que se va es el vídeo.
    expect(doc.containsKey('plan'), isTrue);
  });

  test('la exportación no lleva los bytes ni una miniatura', () {
    final doc = exportacion.paraElNadador(
      plan,
      videos: [vivo],
      ahora: ahora,
    );

    final texto = exportacion.aTexto(doc).toLowerCase();
    for (final prohibido in ['base64', 'miniatura', 'fotograma', 'thumbnail']) {
      expect(
        texto.contains(prohibido),
        isFalse,
        reason:
            'la exportación lleva «$prohibido»: una imagen fija de una menor '
            'es el mismo dato en un archivo más pequeño',
      );
    }
  });

  test('cuándo lo vio el entrenador sale si lo vio', () {
    // La costura con la 020, en el archivo: ella tiene derecho a saber si su
    // entrenador lo miró, porque es lo que su nivel le vende.
    final doc = exportacion.paraElNadador(
      plan,
      videos: [_video(
        id: 'v-visto',
        subidoEn: DateTime(2026, 12, 21),
        visto: DateTime(2026, 12, 21, 19),
      )],
      ahora: ahora,
    );

    final suyo = (doc['misVideos'] as List).single as Map;
    expect(suyo['loVioElEntrenadorEl'], DateTime(2026, 12, 21, 19).toIso8601String());
  });
}
