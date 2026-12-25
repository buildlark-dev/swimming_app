/// **Las dos identidades, con valores que no se parecen** (feature 028, T006).
///
/// ## Por qué existe este archivo, y por qué es la línea más importante
///
/// El recorrido del 2026-12-24 encontró un defecto que abarcaba DOS features
/// enteras: la app escribía el id de la **ficha** en el hueco donde la regla
/// compara `request.auth.uid`. **4175 pruebas Dart y 410 de reglas estaban
/// verdes encima**, y la razón no era mala suerte: todas pasaban **un solo
/// valor** para los dos identificadores, así que los dos eran
/// indistinguibles y ninguna podía notar que se habían cambiado de sitio.
///
/// Esta feature crea el primer caso del producto en que los dos **de verdad**
/// difieren:
///
/// - Quien se da de alta sola: el id de ficha **es** su uid
///   (`perfil.ts`, `yaExiste ?? uid`).
/// - Una ficha que el entrenador crea: existe **antes** que cualquier cuenta,
///   así que su id **no puede** ser un uid.
/// - El enlace entre las dos: `usuarios/{uid}.nadadorId`, cuya rama para una
///   ficha anterior a la cuenta **nunca la había escrito nada**.
///
/// Así que es el primero que se puede probar bien y el primero que se puede
/// equivocar sin que se note.
///
/// ## Lo que esto obliga (FR-020)
///
/// Las fixtures reparten valores **visiblemente distintos**, de modo que pasar
/// uno donde va el otro **rompa** la prueba. Los prefijos lo dicen en voz alta:
/// una cuenta empieza por `cuenta-`, una ficha por `ficha-`. Leer un
/// `cuenta-...` en un sitio que espera una ficha salta a la vista en el mensaje
/// de fallo, que es justo lo que no pasaba antes.
///
/// El control 9 lo mide igualando los dos y comprobando que las pruebas caen.
library;

/// El id de **cuenta**: lo que `request.auth.uid` compara. Nunca un id de
/// ficha.
String cuentaDe(String quien) => 'cuenta-$quien';

/// El id de **ficha**: el documento en `nadadores`. Para una ficha que él crea
/// no es, y no puede ser, el uid de nadie.
String fichaDe(String quien) => 'ficha-$quien';

/// Un par listo para una persona que **se dio de alta sola**: ahí los dos
/// coinciden de verdad en el producto, y la fixture lo refleja en vez de
/// fingir lo contrario. Se usa donde la prueba habla de ese camino.
({String cuenta, String ficha}) laQueSeDioDeAltaSola(String quien) {
  final uid = cuentaDe(quien);
  return (cuenta: uid, ficha: uid);
}

/// Un par para una persona **que él inscribió**: la ficha nació antes que la
/// cuenta, así que los dos valores son distintos y tienen que serlo.
({String cuenta, String ficha}) laQueElInscribio(String quien) {
  return (cuenta: cuentaDe(quien), ficha: fichaDe(quien));
}
