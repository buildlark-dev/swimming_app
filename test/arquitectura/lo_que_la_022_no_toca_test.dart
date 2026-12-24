/// **Las invariantes heredadas que esta feature NO toca, afirmadas aquí.**
///
/// Molde: el guardián con lista explícita de la 019, **incluida su guarda de
/// entradas muertas**. Sin ella, una entrada que deja de corresponder a nada
/// sigue pasando en verde para siempre, y el guardián se vuelve decorativo sin
/// avisar.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _sinComentarios(String ruta) => File(ruta)
    .readAsLinesSync()
    .where((l) {
      final t = l.trimLeft();
      return !t.startsWith('//') && !t.startsWith('*') && !t.startsWith('/*');
    })
    .join('\n');

void main() {
  test('el trabajo programado sigue siendo UNO solo', () {
    // Un segundo `onSchedule` haría que una retención corta durase un día, y es
    // justo lo que esta feature se prohibió a sí misma: la retención caduca al
    // leerse. El cerrojo original vive en cancelar_y_vencer_test.dart; esto lo
    // afirma otra vez desde el lado de la 022 para que su violación se note aquí.
    final fuentes = Directory('firebase/functions/src')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.ts'))
        .toList();

    expect(fuentes.length, greaterThan(5), reason: 'no se recorrió functions/src');

    final programados = <String>[];
    for (final f in fuentes) {
      final fuente = _sinComentarios(f.path);
      if (fuente.contains('onSchedule(')) {
        programados.add(f.path.replaceAll(r'\', '/').split('/').last);
      }
    }
    expect(
      programados,
      hasLength(1),
      reason: 'hay ${programados.length} trabajos programados '
          '(${programados.join(', ')}) y solo puede haber uno: la 022 decidió '
          'que la retención se CALCULA y no se barre, precisamente para no '
          'añadir el segundo',
    );
  });

  test('el techo de instancias sigue en un solo sitio', () {
    // Un despliegue de la 020 falló con «Quota exceeded for total allowable CPU
    // per project per region» y se llevó OCHO funciones, el webhook de pagos
    // entre ellas. El síntoma no se parece a su causa.
    final indice = _sinComentarios('firebase/functions/src/index.ts');
    expect(
      indice.contains('maxInstances'),
      isTrue,
      reason: 'el techo de instancias ya no está en index.ts: sin él, un '
          'despliegue puede tirar funciones que nadie tocó',
    );
  });

  test('ninguna dependencia nueva', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    // Las que esta feature NO podía añadir, por nombre.
    for (final prohibida in ['table_calendar', 'syncfusion', 'calendar_view']) {
      expect(
        pubspec.contains(prohibida),
        isFalse,
        reason: 'se añadió «$prohibida»: el calendario se construyó con lo que '
            'ya hay, que es lo que el principio VII exige',
      );
    }
  });

  test('el conteo de la cuota de vídeo sigue teniendo UNA sola casa', () {
    final fuentes = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

    expect(fuentes.length, greaterThan(100), reason: 'no se recorrió lib/');

    final casas = <String>[];
    for (final f in fuentes) {
      // La firma real es `Future<int>`: este guardian busco `int` a secas en
      // su primer borrador y fallo por NO ENCONTRAR NADA, que es la misma
      // trampa que la compuerta de esta feature ya documento en el hallazgo 10.
      if (_sinComentarios(f.path).contains('Future<int> contarMesesGastados(')) {
        casas.add(f.path.replaceAll(r'\', '/').split('/').last);
      }
    }
    expect(
      casas,
      hasLength(1),
      reason: 'el conteo de meses gastados tiene ${casas.length} casas '
          '(${casas.join(', ')}): la 020 gastó una feature entera en dejarle una',
    );
  });

  test('la plaza de encuentro de la 021 no tiene campos de la 022 colgados', () {
    final encuentro = _sinComentarios('lib/dominio/encuentro/encuentro.dart');
    for (final ajeno in [
      'centavosCotizados',
      'sostenidaHasta',
      'yaSeTraslado',
      'lugar',
    ]) {
      expect(
        encuentro.contains(ajeno),
        isFalse,
        reason: 'se le colgó «$ajeno» a la plaza de la 021: la hora de la 022 '
            'es su HERMANA, no una extensión suya, porque el ciclo de vida no '
            'coincide',
      );
    }
  });

  test('GUARDA DE ENTRADAS MUERTAS: todo lo que este guardián nombra existe', () {
    // **Sin esto el guardián se vuelve decorativo sin avisar**: una ruta que
    // deja de existir hace que su afirmación pase en vacío para siempre.
    for (final ruta in [
      'firebase/functions/src/index.ts',
      'lib/dominio/encuentro/encuentro.dart',
      'pubspec.yaml',
    ]) {
      expect(
        File(ruta).existsSync(),
        isTrue,
        reason: 'este guardián vigila «$ruta» y ese archivo ya no está: su '
            'afirmación lleva pasando en vacío desde que se movió',
      );
    }
  });
}
