/// A8 de la 023 — **clasificar su hallazgo 10 midiendo, no discutiendo.**
///
/// Sus palabras, del recorrido del 2026-12-16 contra producción:
///
/// > Al darle «Empezar un macrociclo» se niega pidiendo completar la ficha
/// > (Prueba y Estilo Objetivo), en vez de llevarme a definirlos.
///
/// La tarea fijó el criterio por adelantado, para que la respuesta no
/// dependiera de lo que a nadie le pareciera:
///
/// - Si su ficha **tiene** las dos cosas y la puerta se niega igual, es el
///   defecto de lectura que US2 cerró para la categoría saliendo por otro
///   campo, y **va en esta tanda**.
/// - Si **no las tiene**, la puerta dice la verdad y lo que está mal es el
///   recorrido —«empezar» tendría que llevarlo a definirlas—, y **va fuera**,
///   con los hallazgos 5 y 11.
///
/// ## La medición
///
/// Estas pruebas no miran su ficha, que es un dato y no código. Miran **si el
/// camino por el que nace una ficha puede producir esas dos cosas**, que es lo
/// que decide cuál de los dos casos es.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/serializacion.dart';
import 'package:natacion_app/dominio/macrociclo/esqueleto_propuesto.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

void main() {
  group('A8 — la lectura no es la culpable, y eso se mide primero', () {
    test('la ficha escrita con el nombre del enum se lee entera', () {
      // El defecto de US2 era este: se escribía con el nombre del enum y se
      // leía por el que se muestra. Si siguiera vivo en `estiloObjetivo`, una
      // ficha completa volvería sin estilo y la puerta se negaría mintiendo.
      final leida = nadadorDesdeJson({
        'nombre': 'Ana María Restrepo',
        'categoria': Categoria.altoRendimiento.name,
        'estiloObjetivo': Estilo.combinado.name,
        'pruebaObjetivo': '200 Combinado',
      }, id: 'n-ana');

      expect(leida.categoria, Categoria.altoRendimiento);
      expect(
        leida.estiloObjetivo,
        Estilo.combinado,
        reason:
            '«combinado» se muestra como «CI», así que es el estilo donde el '
            'defecto de US2 se habría escondido si quedara algo de él',
      );
      expect(
        faltasParaElMacrociclo(leida),
        isEmpty,
        reason: 'la puerta se negaría sobre una ficha que sí está completa',
      );
    });

    test('y también la escrita con el nombre que se muestra', () {
      // Las fichas guardadas antes de US2 llevan la otra escritura. La puerta
      // tiene que dar lo mismo con las dos, o la respuesta dependería de
      // cuándo se guardó la ficha.
      final leida = nadadorDesdeJson({
        'nombre': 'Ana María Restrepo',
        'categoria': Categoria.altoRendimiento.nombre,
        'estiloObjetivo': Estilo.combinado.nombre,
        'pruebaObjetivo': '200 Combinado',
      }, id: 'n-ana');

      expect(leida.estiloObjetivo, Estilo.combinado);
      expect(faltasParaElMacrociclo(leida), isEmpty);
    });
  });

  group('A8 — EL VEREDICTO: la puerta dice la verdad', () {
    test('una ficha nacida del alta no tiene prueba ni estilo objetivo', () {
      // **Esto es lo que clasifica el hallazgo 10.** El alta del servidor
      // escribe exactamente tres cosas en la ficha —`firebase/functions/src/
      // perfil.ts`: nombre, fecha de nacimiento y, si viene, categoría— y
      // **nunca** la prueba ni el estilo objetivo. Esta prueba lee la ficha
      // tal como el alta la deja.
      //
      // Así que quien se registra llega a «Empezar un macrociclo» sin las dos
      // cosas que la puerta pide, y la puerta no se equivoca: las pide porque
      // no están. Lo que falta es el camino para ponerlas, y eso es el
      // recorrido, no la lectura.
      //
      // Las dos las llena el entrenador en su ficha —`pantalla_perfiles.dart`
      // las tiene— pero la negativa no lleva allí: termina ahí.
      final comoLaDejaElAlta = nadadorDesdeJson({
        'nombre': 'Daniela Ocampo',
        'fechaNacimiento': '2014-04-18',
        'categoria': Categoria.precompetitivo.name,
      }, id: 'n-nueva');

      expect(
        faltasParaElMacrociclo(comoLaDejaElAlta).map((f) => f.campo),
        containsAll(<String>['estiloObjetivo', 'pruebaObjetivo']),
        reason:
            'si el alta sí las escribiera, el hallazgo 10 sería un defecto de '
            'lectura y entraría en esta tanda',
      );
    });

    test('EL CONTROL: puestas las dos, la puerta deja pasar', () {
      // Sin esta, una puerta que se negara siempre pasaría la de arriba, y el
      // veredicto habría salido de una puerta rota en vez de de una ficha
      // incompleta.
      final completa = nadadorDesdeJson({
        'nombre': 'Daniela Ocampo',
        'fechaNacimiento': '2014-04-18',
        'categoria': Categoria.precompetitivo.name,
        'estiloObjetivo': Estilo.libre.name,
        'pruebaObjetivo': '100 Libre',
      }, id: 'n-nueva');

      expect(faltasParaElMacrociclo(completa), isEmpty);
    });
  });
}
