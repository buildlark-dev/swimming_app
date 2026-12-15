/// Lee `lib/` para que un candado pueda mirar el árbol en vez de confiar en una
/// lista escrita a mano.
///
/// **Por qué existe.** La feature 016 escribió un candado de tipografía con la
/// lista de ranuras a mano, y se dejó fuera justo la que tenía el defecto que
/// buscaba. La 018 encontró lo mismo en el código de la app: el contador que
/// despierta a quien cachea su lista se le dio a `Análisis` y no a la pestaña
/// `Nadadores`. Las dos veces el fallo fue el mismo: una enumeración a mano no
/// sabe lo que no sabe.
///
/// Esto es la generalización de `ranurasQueUsaLaApp()` de la 016, que hace lo
/// mismo para un solo caso.
library;

import 'dart:io';

/// Un archivo de `lib/` con su ruta normalizada y su fuente.
class ArchivoDeLib {
  const ArchivoDeLib(this.ruta, this.fuente);

  /// Siempre con `/`, también en Windows: una prueba que compara rutas no
  /// debería fallar según en qué máquina corre.
  final String ruta;

  final String fuente;

  @override
  String toString() => ruta;
}

/// Todos los `.dart` de [desde], recursivamente.
///
/// Lanza si el directorio no existe: una lectura que devuelve la lista vacía
/// porque se corrió desde otro sitio haría pasar cualquier candado sin medir
/// nada, que es exactamente el fallo que esto viene a evitar.
List<ArchivoDeLib> archivosDeLib({String desde = 'lib'}) {
  final directorio = Directory(desde);
  if (!directorio.existsSync()) {
    throw StateError(
      'No existe «$desde» desde ${Directory.current.path}. '
      'Un candado que lee el árbol tiene que fallar cuando no lo encuentra, '
      'no pasar con cero archivos.',
    );
  }

  final archivos = <ArchivoDeLib>[];
  for (final entrada in directorio.listSync(recursive: true)) {
    if (entrada is! File || !entrada.path.endsWith('.dart')) continue;
    archivos.add(
      ArchivoDeLib(
        entrada.path.replaceAll(r'\', '/'),
        entrada.readAsStringSync(),
      ),
    );
  }

  if (archivos.isEmpty) {
    throw StateError('«$desde» no tiene ningún .dart; eso no puede ser.');
  }

  return archivos;
}

/// El cuerpo del método [nombre] dentro de [fuente], o `null` si no está.
///
/// Cuenta llaves desde la primera `{` que sigue a la firma. **`null` significa
/// dos cosas distintas y quien llame tiene que distinguirlas**: que el método no
/// aparece, o que aparece y las llaves no cierran —fuente rara, una llave dentro
/// de un comentario—. Para lo segundo está [cuerpoDeMetodoOFalla], que lanza en
/// vez de devolver `null`, porque un candado que confunde «no lo encontré» con
/// «no está» mide cero.
String? cuerpoDeMetodo(String fuente, String nombre) {
  final firma = RegExp(
    '(^|\\s)$nombre\\s*\\([^)]*\\)[^{;]*\\{',
    multiLine: true,
  );
  final encontrada = firma.firstMatch(fuente);
  if (encontrada == null) return null;

  var profundidad = 0;
  final desde = encontrada.end - 1; // la `{` de la firma
  for (var i = desde; i < fuente.length; i++) {
    final caracter = fuente[i];
    if (caracter == '{') profundidad++;
    if (caracter == '}') {
      profundidad--;
      if (profundidad == 0) return fuente.substring(desde + 1, i);
    }
  }

  return null; // las llaves no cerraron
}

/// Como [cuerpoDeMetodo], pero lanza cuando el método está y no se pudo leer.
String? cuerpoDeMetodoOFalla(ArchivoDeLib archivo, String nombre) {
  final cuerpo = cuerpoDeMetodo(archivo.fuente, nombre);
  if (cuerpo != null) return cuerpo;

  final aparece = RegExp(
    '(^|\\s)$nombre\\s*\\(',
    multiLine: true,
  ).hasMatch(archivo.fuente);

  if (aparece) {
    throw StateError(
      '«$nombre» aparece en ${archivo.ruta} y no se pudo leer su cuerpo. '
      'Antes de dar el candado por bueno hay que mirar ese archivo a mano: '
      'un candado que se calla aquí deja pasar justo lo que busca.',
    );
  }

  return null;
}
