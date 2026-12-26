/// **Una sola fuente para la cita, y se CUENTA** (feature 029, T043, FR-011).
///
/// ## Por qué cuenta lectores en vez de comparar salidas
///
/// La D4 pidió dos sitios, y la FR-011 exige que **algo FALLE si divergen**.
/// Comparar lo que los dos pintan no sirve: **dos lectores del mismo campo
/// coinciden por suerte igual que por diseño**, así que una prueba de salidas se
/// pone verde mientras haya una sola fuente y sigue verde el día que aparezca
/// una segunda. Es lo que dejó el control 10 de la 027 sin medir nada.
///
/// Así que esto **cuenta**: quién lee cada campo del aviso en todo `lib/`. Un
/// segundo lector hace fallar la cuenta, que es lo que «tener cuidado no es un
/// mecanismo» significa en la práctica. El defecto real de la 021 fueron dos
/// capas poniéndose de acuerdo a mano.
///
/// Molde: el guardián con lista explícita **y guarda de entradas muertas** de
/// `test/ui/analisis/el_video_solo_donde_el_contrato_dice_test.dart`.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Los campos del aviso, con **quién puede leerlos y nadie más**.
///
/// `estado_nadador.dart` es su casa —declara y devuelve—, así que no cuenta como
/// lector: lo que se vigila es quién los CONSUME.
const lectoresPermitidos = <String, List<String>>{
  'horaConPagoEnCamino': [
    // El calendario, por la pantalla de la sesión del día.
    'pantalla_sesion_del_dia.dart',
    'calendario_de_citas.dart',
    // Y el aviso donde ella entra.
    'home_del_nadador.dart',
    'aviso_de_mi_cita.dart',
    // Quien lo escribe.
    'hub.dart',
  ],
  'horaQueSePerdio': [
    'pantalla_sesion_del_dia.dart',
    'calendario_de_citas.dart',
    'home_del_nadador.dart',
    'aviso_de_mi_cita.dart',
    'hub.dart',
  ],
};

List<String> soloCodigo(List<String> lineas) => [
      for (final linea in lineas)
        if (!linea.trimLeft().startsWith('//') &&
            !linea.trimLeft().startsWith('///') &&
            !linea.trimLeft().startsWith('*'))
          linea,
    ];

String nombreEntero(String ruta) => ruta.replaceAll(r'\', '/').split('/').last;

void main() {
  test('el aviso no tiene un segundo lector que nadie vigile', () {
    final fuentes = <String, String>{};
    for (final entidad in Directory('lib').listSync(recursive: true)) {
      if (entidad is! File || !entidad.path.endsWith('.dart')) continue;
      fuentes[nombreEntero(entidad.path)] =
          soloCodigo(entidad.readAsLinesSync()).join('\n');
    }

    // **Guarda anti-vacío**: una cuenta sobre cero archivos sale a cero y se
    // pondría verde sin medir nada.
    expect(
      fuentes.length,
      greaterThan(100),
      reason: 'solo se encontraron ${fuentes.length} archivos en lib/: esta '
          'cuenta NO MIDE NADA',
    );

    final intrusos = <String>[];
    for (final campo in lectoresPermitidos.keys) {
      for (final entrada in fuentes.entries) {
        // Su propia casa no cuenta como lector.
        if (entrada.key == 'estado_nadador.dart') continue;
        if (!entrada.value.contains(campo)) continue;
        if (lectoresPermitidos[campo]!.contains(entrada.key)) continue;
        intrusos.add('${entrada.key} lee $campo y no está en la lista');
      }
    }

    expect(
      intrusos,
      isEmpty,
      reason: 'apareció un lector que nadie vigila:\n  ${intrusos.join('\n  ')}'
          '\n\nSi es legítimo, se añade a la lista Y se le da su prueba. Dos '
          'capas que tienen que coincidir a mano es de donde salió el defecto '
          'real de la 021.',
    );
  });

  test('y la lista no lleva entradas muertas', () {
    // **La guarda de entradas muertas.** Una lista que nombra archivos que ya
    // no leen el campo se afloja sola: cada nombre que sobra es un permiso que
    // nadie revisa. El guardián del vídeo la lleva por esto mismo.
    final fuentes = <String, String>{};
    for (final entidad in Directory('lib').listSync(recursive: true)) {
      if (entidad is! File || !entidad.path.endsWith('.dart')) continue;
      fuentes[nombreEntero(entidad.path)] =
          soloCodigo(entidad.readAsLinesSync()).join('\n');
    }
    expect(fuentes.length, greaterThan(100));

    final muertas = <String>[];
    for (final campo in lectoresPermitidos.keys) {
      for (final permitido in lectoresPermitidos[campo]!) {
        final fuente = fuentes[permitido];
        if (fuente == null) {
          muertas.add('$permitido no existe, y está permitido para $campo');
          continue;
        }
        if (!fuente.contains(campo)) {
          muertas.add('$permitido ya no lee $campo: sobra de la lista');
        }
      }
    }

    expect(
      muertas,
      isEmpty,
      reason: 'entradas muertas en la lista:\n  ${muertas.join('\n  ')}',
    );
  });

  test('las DOS superficies leen el campo: ninguna se quedó sin enchufar', () {
    // La otra dirección, y es la lección de la 020: un control construido y sin
    // enchufar pasa todas las pruebas de comportamiento. Si una de las dos
    // superficies dejara de leerlo, la cuenta de arriba seguiría en cero
    // intrusos y esto es lo único que lo cazaría.
    final calendario =
        File('lib/ui/presencial/calendario_de_citas.dart').readAsStringSync();
    final aviso =
        File('lib/ui/presencial/aviso_de_mi_cita.dart').readAsStringSync();

    for (final campo in ['horaConPagoEnCamino', 'horaQueSePerdio']) {
      expect(
        calendario.contains(campo),
        isTrue,
        reason: 'el calendario dejó de leer $campo',
      );
      expect(
        aviso.contains(campo),
        isTrue,
        reason: 'el aviso dejó de leer $campo',
      );
    }
  });
  test('y el valor VIENE de esa fuente: no basta un parámetro con su nombre',
      () {
    // **Esto lo añadió la medición, y el control 10 es el que lo pidió.**
    //
    // La cuenta de arriba casa el NOMBRE del campo, así que una superficie que
    // reciba `horaQueSePerdio: null` la sigue satisfaciendo: el parámetro se
    // llama igual y el valor viene de la nada. El control 10 estaba predicho a
    // no disparar y **no disparó por exactamente eso**.
    //
    // Así que aquí se afirma el ACCESOR: que cada superficie pasa
    // `estado.<campo>` y no otra cosa. Dos capas que tienen que coincidir a
    // mano es de donde salió el defecto real de la 021, y «tener cuidado» no
    // es un mecanismo.
    final composicion = <String, String>{
      'home_del_nadador.dart': File('lib/ui/hub/home_del_nadador.dart')
          .readAsStringSync(),
      'pantalla_sesion_del_dia.dart':
          File('lib/ui/nadador/pantalla_sesion_del_dia.dart')
              .readAsStringSync(),
    };

    final sinFuente = <String>[];
    for (final campo in lectoresPermitidos.keys) {
      for (final entrada in composicion.entries) {
        if (!entrada.value.contains('estado.$campo')) {
          sinFuente.add('${entrada.key} no pasa estado.$campo');
        }
      }
    }

    expect(
      sinFuente,
      isEmpty,
      reason: 'una superficie dejó de tomar el valor de la fuente compartida:\n'
          '  ${sinFuente.join('\n  ')}\n\n'
          'Recibir un parámetro que se llama igual no es leer la misma fuente: '
          'es tener el hueco con el nombre correcto y el valor equivocado.',
    );
  });
}
