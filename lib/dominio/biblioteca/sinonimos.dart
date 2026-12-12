/// Las formas en que él escribe un ejercicio que la Biblioteca llama de otra.
///
/// Hallazgo 6 de la tanda de correcciones: escribía `25 Rozando superficie` y
/// la Biblioteca tiene `ROZAR SUPERFICIE`. La normalización de
/// `biblioteca.dart` solo arregla mayúsculas y espacios —a propósito, porque la
/// regla de no invención exige coincidencia exacta—, así que la flexión no
/// resolvía y el tramo desaparecía.
///
/// ## Declarados, nunca deducidos
///
/// `indice_terminos.dart` ya dejó escrito por qué, y esto obedece eso mismo:
/// una similitud por letras emparejaría `PATADA` con `BRAZADA` antes que
/// `dosiflexión` con `dorsiflexión`. Lo que se parece en letras no se parece en
/// natación. Así que aquí no hay distancia de edición ni fonética: hay una
/// tabla que alguien escribió a mano y que él puede extender.
///
/// ## Y no sustituyen a la Biblioteca, llegan después
///
/// `buscar` consulta esta tabla **solo cuando el nombre exacto no resolvió**.
/// Al revés, añadir un sinónimo podría cambiar el significado de un nombre que
/// ya existía, y eso convertiría un dato nuevo en un cambio de conducta a
/// distancia.
library;

/// Flexión suya → `nombreBase` de la Biblioteca.
///
/// Las claves se comparan normalizadas (mayúsculas y espacios colapsados), así
/// que da igual cómo se escriban aquí. Los valores **tienen que existir** en
/// `assets/biblioteca/ejercicios.json`: hay una prueba de carga que falla si
/// uno apunta a la nada, porque un sinónimo que no resuelve es una mentira en
/// los datos y el analizador diría «no está en la Biblioteca» de algo que sí
/// está.
const sinonimosDeEjercicios = <String, String>{
  // El que encontró el defecto, escribiéndolo él en su hoja.
  'ROZANDO SUPERFICIE': 'ROZAR SUPERFICIE',
};

/// El `nombreBase` que le corresponde a [nombre], si hay sinónimo declarado.
String? sinonimoDe(String nombre) => sinonimosDeEjercicios[_clave(nombre)];

String _clave(String texto) =>
    texto.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
