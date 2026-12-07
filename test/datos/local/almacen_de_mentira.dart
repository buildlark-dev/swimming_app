/// Un almacén local en memoria, para las pruebas.
///
/// El mismo doble que `datos_del_nadador_test.dart` tenía privado. Sale aquí
/// porque la feature 013 lo necesita desde otro archivo: el mes de una menor
/// sin autorización vive en el dispositivo, y probar eso pide un dispositivo.
library;

import 'package:natacion_app/datos/local/almacen_local.dart';

class AlmacenDeMentira implements AlmacenLocal {
  final Map<String, Map<String, Map<String, dynamic>>> _datos = {};

  /// Lo que hay guardado, para que una prueba pueda comprobar que **no** se
  /// escribió nada.
  Map<String, Map<String, Map<String, dynamic>>> get todo => Map.of(_datos);

  @override
  Future<Map<String, Map<String, dynamic>>> leerTodo(String coleccion) async =>
      Map.of(_datos[coleccion] ?? {});

  @override
  Future<Map<String, dynamic>?> leer(String coleccion, String clave) async =>
      _datos[coleccion]?[clave];

  @override
  Future<void> escribir(
    String coleccion,
    String clave,
    Map<String, dynamic> documento,
  ) async {
    _datos.putIfAbsent(coleccion, () => {})[clave] = documento;
  }

  @override
  Future<void> borrar(String coleccion, String clave) async =>
      _datos[coleccion]?.remove(clave);

  @override
  Future<void> borrarColeccion(String coleccion) async =>
      _datos.remove(coleccion);

  @override
  Future<void> vaciar() async => _datos.clear();
}
