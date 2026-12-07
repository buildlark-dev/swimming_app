/// Reconstruir una estructura guardada, **tal como el servidor la escribe**.
///
/// ## El defecto que esta función existe para cerrar
///
/// Este proyecto guarda los enumerados de dos maneras distintas, y las dos son
/// correctas en su sitio:
///
/// - `planAJson` y compañía escriben el **nombre visible**: `'Iniciación'`,
///   `'CI'`, `'Acumulación'`. Es lo que `Categoria.porNombre` y
///   `Estilo.porNombre` saben leer.
/// - La octava operación del servidor (`demostracion.ts`) escribe la **clave
///   del enumerado**: `'iniciacion'`, `'combinado'`, `'acumulacion'`. No podía
///   ser de otra manera: sus tablas —`LAS_CATEGORIAS`, `LOS_ESTILOS`,
///   `LAS_FASES`— están escritas con esas claves, y el cerrojo de deriva las
///   compara contra `Categoria.values.name`.
///
/// El lector usaba `porNombre` sobre lo que el servidor escribe con `name`, y
/// **ninguna de las dos es la que estaba mal**: lo que faltaba era que
/// coincidieran. `'iniciacion'` no es `'iniciación'`, así que toda estructura
/// de Iniciación, Tecnificación y Alto Rendimiento volvía ilegible, y con la
/// fase pasaba lo mismo en las tres categorías que usan ATR. El catálogo entero
/// era ilegible y el entrenador veía «Una de las estructuras guardadas no se
/// pudo reconstruir» sobre algo que él acababa de firmar.
///
/// **Ninguna prueba lo vio**, y la razón es concreta: el repositorio de
/// Firestore no puede correr bajo `flutter test` —son canales de plataforma—,
/// el doble de memoria guarda objetos y no documentos, y el cerrojo de deriva
/// compara las tablas del servidor con el dominio sin pasar nunca un documento
/// por el lector. El contrato entre quien escribe y quien lee no tenía dueño.
/// Ahora lo tiene: esta función, y
/// `el_servidor_conoce_las_categorias_test.dart` le pasa **todo lo que el
/// servidor acepta escribir**.
///
/// Se lee primero por clave —que es lo que el servidor escribe— y después por
/// nombre visible, para que un documento escrito a mano desde la consola
/// tampoco se pierda.
library;

import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

/// La categoría de un documento guardado, o nula si no se reconoce.
Categoria? categoriaGuardada(Object? valor) {
  final texto = (valor as String? ?? '').trim();
  if (texto.isEmpty) return null;

  for (final categoria in Categoria.values) {
    if (categoria.name == texto) return categoria;
  }
  return Categoria.porNombre(texto);
}

/// El estilo de un documento guardado, o nulo si no se reconoce.
Estilo? estiloGuardado(Object? valor) {
  final texto = (valor as String? ?? '').trim();
  if (texto.isEmpty) return null;

  for (final estilo in Estilo.values) {
    if (estilo.name == texto) return estilo;
  }
  return Estilo.porNombre(texto);
}

/// La fase de un documento guardado.
///
/// **Nulo significa «sin fase»**, que es lo correcto en las dos categorías que
/// no usan ATR, y por eso aquí no se puede distinguir de «no se reconoce». Lo
/// distingue quien llama: una fase ilegible en una categoría que la exige hace
/// saltar la invariante de [EstructuraDeDemostracion], y eso acaba en un nulo
/// de [estructuraDeDemostracionDesdeJson].
FaseAtr? faseGuardada(Object? valor) {
  final texto = (valor as String? ?? '').trim();
  if (texto.isEmpty) return null;

  for (final fase in FaseAtr.values) {
    if (fase.name == texto) return fase;
  }
  return FaseAtr.porNombre(texto);
}

/// Reconstruye una estructura, o devuelve null si lo guardado no lo permite.
///
/// Null es «esto no se puede reconstruir», **no «no hay nada»**: quien llama lo
/// traduce a `NoSePudoLeer`. Se atrapa cualquier error de construcción porque
/// las invariantes de [EstructuraDeDemostracion] son aserciones, y una aserción
/// que salta en manos de una nadadora es una pantalla en blanco.
///
/// **El nombre es largo a propósito**: el archivo `serializacion.dart` ya
/// tiene un `estructuraDesdeJson`, y es el de `EstructuraConfirmada`: la del
/// macrociclo.
/// Los dos tipos son distintos a propósito —hay una prueba entera sobre eso— y
/// dos funciones del mismo nombre no se pueden importar juntas sin prefijo.
EstructuraDeDemostracion? estructuraDeDemostracionDesdeJson(
  Map<String, dynamic> datos,
  String id, {

  /// Si se pidió una categoría concreta, se comprueba que sea la que viene.
  /// Que la consulta traiga otra es un sitio en el que no se puede seguir
  /// adelante a ciegas.
  Categoria? categoriaPedida,

  /// Cómo leer una fecha. Firestore la entrega como `Timestamp` y el almacén
  /// local como texto, y este archivo no sabe de ninguno de los dos.
  required DateTime? Function(Object?) fecha,
}) {
  try {
    final categoria = categoriaGuardada(datos['categoria']);
    if (categoria == null) return null;
    if (categoriaPedida != null && categoria != categoriaPedida) return null;

    final estilo = estiloGuardado(datos['estiloObjetivo']);
    if (estilo == null) return null;

    final confirmadaEn = fecha(datos['confirmadaEn']);
    if (confirmadaEn == null) return null;

    return EstructuraDeDemostracion(
      id: id,
      categoria: categoria,
      componenteAcentuado: datos['componenteAcentuado'] as String? ?? '',
      faseAtr: faseGuardada(datos['faseAtr']),
      titulo: datos['titulo'] as String? ?? '',
      paraQueSirve: datos['paraQueSirve'] as String? ?? '',
      estiloObjetivo: estilo,
      pruebaObjetivo: datos['pruebaObjetivo'] as String? ?? '',
      diasPorSemana: (datos['diasPorSemana'] as num?)?.toInt() ?? 0,
      duracionSesionMinutos:
          (datos['duracionSesionMinutos'] as num?)?.toInt() ?? 0,
      confirmadaPor: datos['confirmadaPor'] as String? ?? '',
      confirmadaEn: confirmadaEn,
      version: (datos['version'] as num?)?.toInt() ?? 1,
      vigente: datos['vigente'] as bool? ?? false,
      versionAnterior: datos['versionAnterior'] as String?,
      versionMetodologia: datos['versionMetodologia'] as String? ?? '',
    );
  } catch (_) {
    return null;
  }
}
