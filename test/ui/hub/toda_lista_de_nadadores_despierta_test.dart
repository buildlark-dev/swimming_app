/// **Toda lista de nadadores que se cachee tiene que despertar.**
///
/// El candado del hallazgo 3 de la 018, y **lee `lib/`** en vez de nombrar
/// pantallas. Eso es deliberado y tiene dos precedentes, los dos malos:
///
/// - La feature 016 escribió su candado de tipografía con la lista de ranuras a
///   mano y se dejó fuera justo la que tenía el defecto que buscaba.
/// - La feature 012 construyó `_vecesQueCambioLaComunidad` para despertar a
///   quien cachea su lista, lo gastó en `Análisis` y en ninguna otra, **y no
///   escribió ni una prueba que lo mencionara**. Siete features después, él
///   aceptaba a una nadadora y no aparecía en la pestaña `Nadadores`.
///
/// Una enumeración a mano no sabe lo que no sabe. Así que aquí la parte escrita
/// a mano es la **expectativa** y la parte derivada es la **medición**: si
/// aparece una pantalla nueva que cachea la lista, esto falla y hay que venir a
/// decir que despierta.
///
/// ## Qué cuenta como «cachear»
///
/// Una clase `State` con un **campo** `List<Nadador>` y un `initState`. Guardar
/// la lista en el estado **es** cachearla.
///
/// Tiene que ser un campo declarado —`List<Nadador> algo =` o `;`— y no la
/// mera aparición del tipo. La primera versión de este candado buscaba el texto
/// `List<Nadador>` en el cuerpo y sacó una cuarta pantalla, `PantallaPrincipal`,
/// que es el propio HUB: lo tenía dentro de un `FutureBuilder<List<Nadador>>`,
/// que no cachea nada porque se rehace en cada build. El candado encontró un
/// defecto en su propia regla antes de encontrar ninguno en la app, que es para
/// lo que sirve medir en vez de razonar.
///
/// Con la regla afinada, el HUB queda fuera sin necesidad de una excepción
/// escrita a mano, que es mejor: una excepción escrita tapa también lo que
/// aparezca después en ese archivo.
///
/// ## Y la cobertura es transitiva
///
/// La llave no hace falta en el sitio donde se construye cada una: basta que un
/// ancestro la lleve, porque al cambiar la llave Flutter monta de nuevo todo el
/// subárbol. `PantallaPerfiles` se construye dentro de `PlanesDelEntrenador`,
/// así que una sola llave cubre las dos. Exigir una llave en cada sitio sería
/// pedir una segunda declaración de lo mismo, que es la forma de defecto que
/// esta tanda persigue.
///
/// ## Los dos controles negativos, medidos (T016)
///
/// 1. **Quitada la llave de `Análisis`** —dejándole un `ValueKey('analisis')`
///    fijo—, falla nombrando exactamente `PantallaAnalisis`.
/// 2. **Añadida una pantalla de mentira** que cachea `List<Nadador>` en
///    `initState` y no recibe la llave, falla **dos veces** nombrándola: en el
///    conjunto esperado y en la cobertura.
///
/// El segundo es el que importa. Un candado que solo atrapa lo que ya conocía
/// no habría evitado nada: el hallazgo 3 es una pantalla que nadie miró.
///
/// ## Y tres veces este candado se equivocó antes de acertar
///
/// Las tres quedan escritas donde pasaron, porque un candado en el que no se
/// confía no sirve, y la confianza se gana con las veces que falló:
///
/// - Buscaba el texto `List<Nadador>` en el cuerpo del estado, y sacaba una
///   cuarta pantalla —el propio HUB— que lo tiene en un `FutureBuilder`.
/// - Buscaba la llave en los 220 caracteres siguientes a la llamada, y el
///   comentario que explica la llave ocupa más: medía que ninguna de las tres
///   estaba cubierta, con las tres cubiertas.
/// - Contaba la declaración del constructor como sitio de construcción, porque
///   su ventana de 30 caracteres hacia atrás cortaba justo en `const`.
library;

import 'package:flutter_test/flutter_test.dart';

import '../../herramientas/lectura_de_lib.dart';

/// Las que hoy cachean la lista, y están las tres probadas en
/// `la_nadadora_aceptada_aparece_test.dart`.
const esperadas = <String>{
  'PantallaAnalisis',
  'PantallaPerfiles',
  'PlanesDelEntrenador',
};

const elContador = 'vecesQueCambioLaComunidad';

void main() {
  late List<ArchivoDeLib> archivos;

  setUpAll(() => archivos = archivosDeLib());

  test('el candado no mide en vacío: hay fuente y menciona lo que creemos', () {
    // Sin esto, correr la suite desde otro directorio dejaría todo lo de abajo
    // pasando sobre cero archivos.
    expect(archivos.length, greaterThan(100));
    expect(
      archivos.where((a) => a.fuente.contains(elContador)),
      isNotEmpty,
      reason:
          'si el contador se renombró, este candado deja de medir y hay que '
          'venir a cambiarle el nombre aquí',
    );
  });

  test('las que cachean la lista son exactamente las esperadas', () {
    final medidas = _lasQueCachean(archivos).keys.toSet();

    expect(
      medidas,
      esperadas,
      reason:
          'si aparece una pantalla nueva aquí, dale la llave del contador y '
          'añádela arriba DESPUÉS de probar que despierta. Si desapareció '
          'una, quítala. Lo que no se puede es dejar una lista cacheada sin '
          'quien la despierte: eso es el hallazgo 3, y así estuvo siete '
          'features',
    );
  });

  test('y todas están cubiertas por la llave del contador', () {
    final cacheadoras = _lasQueCachean(archivos);
    final cubiertas = _lasCubiertas(archivos, cacheadoras);

    final sinCubrir = cacheadoras.keys.where((c) => !cubiertas.contains(c));

    expect(
      sinCubrir,
      isEmpty,
      reason:
          'cada una tiene que llevar la llave del contador donde se construye, '
          'o estar dentro de otra que la lleve. Sin eso lee su lista una vez y '
          'se queda con la de antes',
    );
  });

  test('EL CONTROL del de arriba: sin llaves, ninguna estaría cubierta', () {
    // Mide que la comprobación de cobertura sepa decir «no». Sin esto, un
    // `_lasCubiertas` que devolviera todo pasaría la prueba anterior siempre,
    // que es exactamente cómo dos pruebas de la 016 no medían nada.
    final cacheadoras = _lasQueCachean(archivos);
    final sinLlaves = archivos
        .map((a) => ArchivoDeLib(a.ruta, a.fuente.replaceAll(elContador, 'x')))
        .toList();

    expect(_lasCubiertas(sinLlaves, cacheadoras), isEmpty);
  });
}

/// Clase de widget → archivos donde se construye, para las que cachean.
Map<String, Set<String>> _lasQueCachean(List<ArchivoDeLib> archivos) {
  final cacheadoras = <String, Set<String>>{};

  for (final archivo in archivos) {
    // `class _XState extends State<X>`: de ahí sale el nombre del widget.
    for (final estado in RegExp(
      r'class\s+(\w+)\s+extends\s+State<(\w+)>',
    ).allMatches(archivo.fuente)) {
      final cuerpo = _cuerpoDeClase(archivo.fuente, estado.start);
      if (cuerpo == null) continue;
      // Un campo declarado, no el tipo suelto: `List<Nadador> _x =` o `;`.
      if (!RegExp(r'List<Nadador>\s+\w+\s*[=;]').hasMatch(cuerpo)) continue;
      if (!cuerpo.contains('void initState')) continue;

      cacheadoras[estado.group(2)!] = _dondeSeConstruye(
        archivos,
        estado.group(2)!,
      );
    }
  }

  return cacheadoras;
}

/// Archivos de `lib/` donde se construye [clase], sin contar su declaración.
Set<String> _dondeSeConstruye(List<ArchivoDeLib> archivos, String clase) {
  final sitios = <String>{};

  for (final archivo in archivos) {
    for (final uso in RegExp(
      '(^|[^\\w])$clase\\s*\\(',
    ).allMatches(archivo.fuente)) {
      // **Su propia declaración de constructor no es un sitio de
      // construcción**, y distinguirla por lo que viene antes no funciona:
      // la primera versión miraba 30 caracteres hacia atrás buscando `const `
      // y la ventana cortaba justo en `const`, sin el espacio. Entonces
      // `pantalla_perfiles.dart` contaba como sitio, y como ese archivo no
      // lleva la llave, `PantallaPerfiles` salía sin cubrir con la llave
      // puesta. El candado se equivocaba, no la app.
      //
      // Se distingue por lo que viene **después**, que no es ambiguo: todos
      // estos constructores reciben parámetros con nombre, así que una
      // declaración es `Clase({` y una construcción nunca abre con `{`.
      final abre = archivo.fuente.indexOf('(', uso.end - 1);
      final despues = archivo.fuente
          .substring(abre + 1, (abre + 40).clamp(0, archivo.fuente.length))
          .trimLeft();
      if (despues.startsWith('{')) continue;

      sitios.add(archivo.ruta);
    }
  }

  return sitios;
}

/// Las que llevan la llave, o viven dentro de una que la lleva.
Set<String> _lasCubiertas(
  List<ArchivoDeLib> archivos,
  Map<String, Set<String>> cacheadoras,
) {
  final porRuta = {for (final a in archivos) a.ruta: a};

  // Primera vuelta: las que llevan la llave en su propio sitio.
  final cubiertas = <String>{};
  for (final entrada in cacheadoras.entries) {
    for (final ruta in entrada.value) {
      if (_seConstruyeConLaLlave(porRuta[ruta]!.fuente, entrada.key)) {
        cubiertas.add(entrada.key);
      }
    }
  }

  // Y punto fijo: una está cubierta si todos sus sitios viven en archivos que
  // declaran una cubierta.
  var crecio = true;
  while (crecio) {
    crecio = false;
    for (final entrada in cacheadoras.entries) {
      if (cubiertas.contains(entrada.key)) continue;
      if (entrada.value.isEmpty) continue;

      final todosDentroDeUnaCubierta = entrada.value.every(
        (ruta) => cubiertas.any(
          (cubierta) => porRuta[ruta]!.fuente.contains('State<$cubierta>'),
        ),
      );

      if (todosDentroDeUnaCubierta) {
        cubiertas.add(entrada.key);
        crecio = true;
      }
    }
  }

  return cubiertas;
}

/// Si alguna construcción de [clase] en [fuente] le pasa `key:` con el contador.
///
/// Busca dentro del paréntesis **balanceado** de la llamada, y solo en los
/// `key:` que son argumento directo de esta clase —profundidad 1—, no en los de
/// los widgets anidados dentro.
///
/// La primera versión miraba los 220 caracteres siguientes, suponiendo que la
/// llave va de primera. No va: en los dos sitios hay un comentario de cinco
/// líneas delante explicando por qué existe, y el candado medía cero —decía que
/// ninguna de las tres estaba cubierta, con las tres cubiertas—. Lo encontró su
/// propio control.
bool _seConstruyeConLaLlave(String fuente, String clase) {
  for (final uso in RegExp('(^|[^\\w])$clase\\s*\\(').allMatches(fuente)) {
    final abre = fuente.indexOf('(', uso.end - 1);
    if (abre == -1) continue;

    var profundidad = 0;
    final argumentosDirectos = StringBuffer();

    for (var i = abre; i < fuente.length; i++) {
      final caracter = fuente[i];
      if (caracter == '(' || caracter == '[' || caracter == '{') profundidad++;
      if (caracter == ')' || caracter == ']' || caracter == '}') {
        profundidad--;
        if (profundidad == 0) break;
      }
      // Profundidad 1 es lo que esta clase recibe; más adentro es de otro.
      // La interpolación `${...}` sube dos niveles, así que se admite hasta 3
      // para que `ValueKey('x-${ctx.contador}')` siga contándose.
      if (profundidad <= 3) argumentosDirectos.write(caracter);
    }

    final texto = argumentosDirectos.toString();
    for (final linea in texto.split(String.fromCharCode(10))) {
      final limpia = linea.trim();
      if (limpia.startsWith('key:') && limpia.contains(elContador)) {
        return true;
      }
    }
  }
  return false;
}

/// El cuerpo de la clase que empieza en [inicio], por conteo de llaves.
String? _cuerpoDeClase(String fuente, int inicio) {
  final abre = fuente.indexOf('{', inicio);
  if (abre == -1) return null;

  var profundidad = 0;
  for (var i = abre; i < fuente.length; i++) {
    if (fuente[i] == '{') profundidad++;
    if (fuente[i] == '}') {
      profundidad--;
      if (profundidad == 0) return fuente.substring(abre + 1, i);
    }
  }
  return null;
}
