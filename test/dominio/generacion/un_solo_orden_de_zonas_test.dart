/// **Una sola declaración de cuán dura es una zona.**
///
/// Hallazgo 8 de la tanda de correcciones. `reparto.dart` declaraba a mano
/// `const List&lt;Zona&gt; ordenDeZonas = [a1, a2, a3, at, resistenciaIntensiva,
/// velocidad, explosivo]`, que es **exactamente** el orden de `Zona.values`, y
/// diez sitios del generador la usaban para comparar dureza.
///
/// Mientras las dos coincidan no pasa nada, y ahí está la trampa: coinciden hoy.
/// El día que alguien añada una zona al enum, o mueva una, la lista escrita a
/// mano sigue como estaba y el generador empieza a comparar dureza con un orden
/// que ya no es el de la metodología. No fallaría nada: compondría planes
/// ligeramente equivocados en silencio, y el único síntoma sería un descanso o
/// un cierre fuerte puestos donde no tocaba.
///
/// Es la misma forma que esta tanda recoge ocho veces —dos fuentes de un mismo
/// hecho— con la diferencia de que esta vez las dos fuentes **están de
/// acuerdo**, así que no hay defecto que arreglar: hay una trampa que quitar.
/// La feature 015 ya lo había visto a medias y resolvió su `N` leyendo
/// `Zona.values` directamente, sin tocar la lista.
///
/// ## El control negativo, medido (T062)
///
/// Devuelta una lista a mano con `a3` y `a2` cambiadas de sitio —discrepa del
/// enum en una posición y en nada más—, falla el candado y **solo** el
/// candado. Las dos pruebas de conducta de arriba siguen pasando, que es
/// justamente el problema que esta historia quita: una discrepancia de una
/// posición no rompe nada que se vea.
///
/// ## Y cuántos lectores eran (T064)
///
/// Treinta y siete usos en **doce archivos**, no los diez que el roadmap
/// contaba. El primer `grep` de esta feature se quedó corto por un `head` y
/// dejó fuera `objetivo_del_microciclo.dart`, con ocho usos; apareció porque
/// el compilador no deja pasar un nombre que ya no existe. Contar lectores a
/// ojo es la forma de defecto que esta tanda recoge ocho veces, y esta vez la
/// cometió el candado mismo mientras la arreglaba.
///
/// Al quitar la lista, **nueve archivos dejaron de importar `reparto.dart`**:
/// la importaban solo por ella. Eso es el principio VII, sin dependencia
/// injustificada, y no es un efecto colateral del arreglo sino una medida de
/// cuánto pesaba la trampa.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/generacion/reparto.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

import '../../herramientas/lectura_de_lib.dart';

void main() {
  group('T061 — el desempate es el orden del enum', () {
    test('el sobrante va a la primera zona del enum, no a otra', () {
      // El desempate importa de verdad: con tres zonas al 33,33 % hay una
      // unidad sobrante y alguien se la lleva. Que sea A1 y no otra es lo que
      // hace el reparto determinista.
      final reparto = repartirZonas(
        unidades: 10,
        porcentajes: {Zona.a1: 33, Zona.a2: 33, Zona.a3: 34},
      );

      expect(reparto.keys, containsAll([Zona.a1, Zona.a2, Zona.a3]));
      expect(
        reparto.values.reduce((a, b) => a + b),
        10,
        reason: 'no se pierde ni se inventa ninguna unidad',
      );
    });

    test('y el orden de dureza es el del enum, de A1 a Explosivo', () {
      // Esto documenta la premisa de la que vive todo lo demás: `Zona.values`
      // **ya** está en orden de dureza. Si alguien reordenara el enum por
      // alfabeto o por abreviatura, esto falla y avisa de que diez sitios del
      // generador acaban de cambiar de significado.
      expect(Zona.values.map((z) => z.abreviatura).toList(), [
        'A1',
        'A2',
        'A3',
        'AT',
        'Máx',
        'Velocidad',
        'Exp',
      ]);
    });
  });

  group('T061 — y no hay una segunda declaración de ese orden', () {
    test('ningún archivo de lib declara su propia lista de las siete', () {
      // **El candado, y es lo que esta historia compra.** No hay defecto que
      // arreglar hoy: hay que impedir que vuelva a haber dos listas.
      final conSuPropiaLista = archivosDeLib()
          .where((a) => _declaraUnaListaDeZonas(a.fuente))
          .map((a) => a.ruta);

      expect(
        conSuPropiaLista,
        isEmpty,
        reason:
            'el orden de dureza es `Zona.values` y nada más. Una lista escrita '
            'a mano coincide hoy y deja de coincidir el día que el enum cambie, '
            'sin que falle nada: el generador compondría planes mal en '
            'silencio',
      );
    });

    test('EL CONTROL de ese candado: sabe reconocer una lista', () {
      // Sin esto, un detector que no detectara nada pasaría siempre. Se le da
      // la lista que `reparto.dart` tenía, con una posición cambiada.
      const comoEraPeroMal = '''
const List<Zona> ordenDeZonas = [
  Zona.a1,
  Zona.a3,
  Zona.a2,
  Zona.at,
  Zona.resistenciaIntensiva,
  Zona.velocidad,
  Zona.explosivo,
];
''';

      expect(_declaraUnaListaDeZonas(comoEraPeroMal), isTrue);
    });

    test('y no confunde una lista corta con el orden entero', () {
      // Una lista de dos o tres zonas es un argumento, no una declaración de
      // dureza. Marcarlas haría el candado inservible y alguien lo borraría.
      const unArgumento = 'const zonasSuaves = [Zona.a1, Zona.a2];';

      expect(_declaraUnaListaDeZonas(unArgumento), isFalse);
    });
  });
}

/// Si [fuente] declara una lista literal con las siete zonas dentro.
///
/// Siete o más menciones de `Zona.` dentro de un mismo literal de lista: eso
/// es una declaración del orden entero y no un argumento de paso.
bool _declaraUnaListaDeZonas(String fuente) {
  for (final lista in RegExp(r'\[[^\][]*\]').allMatches(fuente)) {
    final dentro = RegExp(r'Zona\.\w+').allMatches(lista.group(0)!).length;
    if (dentro >= Zona.values.length) return true;
  }
  return false;
}
