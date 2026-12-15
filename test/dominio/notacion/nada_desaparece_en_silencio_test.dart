/// **Nada de lo que él escribe desaparece sin una palabra.**
///
/// Hallazgo 6 de la tanda de correcciones, la mitad que no son sinónimos. El
/// analizador reportaba una palabra desconocida solo si venía **entera en
/// mayúsculas**:
///
/// ```dart
/// candidatos.where((t) => t.texto.length > 1 && t.texto == t.texto.toUpperCase())
/// ```
///
/// Así que `(25 ROZANDO SUPERFICIE + 25N)` avisaba y
/// `(25 Rozando superficie + 25N)` se perdía: el tramo no entraba en la sesión
/// y nadie decía nada. Y él escribe en su hoja como escribe cualquiera, con la
/// primera en mayúscula.
///
/// **Los sinónimos no arreglan esto.** Son dos defectos que se veían como uno:
/// con el sinónimo declarado, `Rozando superficie` ahora resuelve; pero
/// `Rozandu superficie` —un dedazo, no una flexión— seguiría desapareciendo si
/// el filtro de mayúsculas siguiera ahí. Lo primero es comodidad; lo segundo
/// es que la app no se coma lo que no entiende.
///
/// ## Los controles negativos, medidos (T041)
///
/// Tres retiradas, porque hay tres piezas:
///
/// 1. **Devuelto el filtro de mayúsculas**: fallan las dos de T039 en
///    minúscula y las dos de T040, y **siguen pasando** las de T039 en
///    mayúscula —que es lo que hacía el defecto invisible: en mayúsculas todo
///    funcionaba, y así se escriben los ejemplos de las pruebas y la sección
///    14 del documento—.
/// 2. **Vaciada la tabla de sinónimos**: fallan las tres de T037, la guarda de
///    vacuidad de T038 —«la tabla no está vacía, o esto no mediría nada», que
///    es exactamente para lo que está— y las dos del tramo que afirman que la
///    flexión resuelve.
/// 3. **Un sinónimo que apunta a un ejercicio inexistente**: falla T038 sola,
///    «todos los declarados apuntan a un ejercicio que existe», y ninguna de
///    T037, porque las que ya resolvían siguen resolviendo. Eso es lo que esa
///    prueba promete: que un dato mentiroso se vea al cargar y no al leer un
///    plan.
///
/// ## Y quitar el filtro a secas reportó de más
///
/// Medido sobre su corpus: `100 Nado Espalda continuo (A1)` empezaba a avisar
/// de `continuo`, y `200 PU/Pp E (50 c/brazo)` de `c/brazo`. Las dos son suyas
/// y las dos son válidas. El filtro era un vocabulario disfrazado —«le que él
/// escribe en mayúsculas es un nombre de ejercicio»— que acertaba casi siempre
/// y fallaba donde no escribe así.
///
/// El discriminador que quedó no mira cómo teclea: si la serie **no declaró
/// estilo**, esas palabras eran todo lo que traía y solo pueden haber querido
/// ser un ejercicio. Es aditivo: nada de lo que se reportaba dejó de
/// reportarse.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/notacion/analizador.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';

import 'ayuda_pruebas.dart';

void main() {
  late Analizador analizador;

  setUp(() => analizador = crearAnalizador());

  /// Lo que el analizador reportó, todo junto y en minúscula.
  String loReportado(String texto) => analizador
      .analizar(texto)
      .pendientes
      .map((p) => '${p.texto} ${p.detalle}')
      .join(' | ')
      .toLowerCase();

  group('T039 — da igual cómo lo escriba de mayúsculas', () {
    test('en mayúsculas se reporta', () {
      // Esto ya funcionaba. Está aquí para que la pareja de abajo signifique
      // algo: sin esta, no se sabría si el caso entero está roto.
      expect(loReportado('25 ROZANDU SUPERFICIE'), contains('rozandu'));
    });

    test('con la primera en mayúscula, igual', () {
      expect(
        loReportado('25 Rozandu superficie'),
        contains('rozandu'),
        reason: 'así escribe cualquiera, y así se perdía',
      );
    });

    test('todo en minúscula, igual', () {
      expect(loReportado('25 rozandu superficie'), contains('rozandu'));
    });

    test('y dentro de un paréntesis, que es donde él lo escribió', () {
      // El caso exacto del hallazgo: `(25 Rozando superficie + 25N)`, con un
      // dedazo para que no lo resuelva el sinónimo.
      expect(
        loReportado('100 AL (25 Rozandu superficie + 25N)'),
        contains('rozandu'),
      );
    });
  });

  group('T040 — y no se pierde ninguno, ni entre varios', () {
    test('tres desconocidos en tres mayúsculas distintas, tres avisos', () {
      // **Sobre varios y no sobre uno, a propósito.** Un analizador que
      // reportara solo el primero pasaría cualquier prueba de una palabra, y
      // lo que él escribe son series enteras.
      final resultado = analizador.analizar(
        '100 Patadu de fuegu + 100 ZANCADU IMPOSIBLE + 100 brazadu rara',
      );

      final reportado = resultado.pendientes
          .map((p) => p.texto.toLowerCase())
          .join(' ');

      for (final cual in ['patadu', 'zancadu', 'brazadu']) {
        expect(reportado, contains(cual), reason: 'falta el aviso de «$cual»');
      }
    });

    test('lo desconocido no entra en la sesión en silencio', () {
      // La afirmación de verdad: no es que haya un aviso, es que **o está en
      // la sesión o está avisado**. Un tramo que no esté en ninguno de los dos
      // sitios se perdió.
      final resultado = analizador.analizar(
        '200 AL + 100 Patadu de fuegu + 200 N',
      );

      final enLaSesion = resultado.series
          .map((s) => s.toString().toLowerCase())
          .join(' ');
      final avisado = resultado.pendientes
          .map((p) => p.texto.toLowerCase())
          .join(' ');

      expect(
        enLaSesion.contains('patadu') || avisado.contains('patadu'),
        isTrue,
        reason: 'ni en la sesión ni avisado: desapareció',
      );
      expect(
        avisado,
        contains('patadu'),
        reason: 'y donde tiene que estar es en los avisos',
      );
    });

    test('EL CONTROL: lo que sí conoce no se reporta', () {
      // Sin esto, un analizador que reportara **todo** pasaría las de arriba y
      // la app se volvería un muro de avisos sobre notación correcta.
      final resultado = analizador.analizar('200 AL + 4x100 PL / 2\'');

      expect(
        resultado.pendientes.where(
          (p) => p.motivo == MotivoPendiente.ejercicioFueraDeBiblioteca,
        ),
        isEmpty,
      );
    });

    test('EL CONTROL: una letra suelta de notación no se reporta', () {
      // La guarda de longitud se queda. `N`, `E`, `P` son notación, y
      // reportarlas haría ilegible cualquier sesión bien escrita.
      final resultado = analizador.analizar('200 N + 200 E + 200 P');

      expect(
        resultado.pendientes.where(
          (p) => p.motivo == MotivoPendiente.ejercicioFueraDeBiblioteca,
        ),
        isEmpty,
      );
    });
  });
}
