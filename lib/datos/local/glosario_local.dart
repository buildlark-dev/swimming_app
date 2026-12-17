/// Los términos que él aclaró, en el dispositivo.
///
/// **Local a propósito.** Lo que él escriba sobre una palabra tiene que seguir
/// ahí mañana, y ella lo lee al borde de la piscina sin señal (FR-007). El
/// precedente de por qué importa es la firma de la 023: parecía guardada y no
/// lo estaba.
library;

import 'package:natacion_app/datos/local/almacen_local.dart';
import 'package:natacion_app/dominio/notacion/glosario.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

const String _coleccion = 'glosario';

class GlosarioLocal implements RepositorioGlosario {
  const GlosarioLocal(this.almacen);

  final AlmacenLocal almacen;

  @override
  Future<List<TerminoGlosario>> listar() async {
    final todos = await almacen.leerTodo(_coleccion);
    return todos.values.map(_desdeJson).toList();
  }

  @override
  Future<void> guardar(TerminoGlosario termino) =>
      almacen.escribir(_coleccion, _clave(termino.termino), _aJson(termino));

  /// La misma normalización que usa el glosario para buscar, para que guardar
  /// «caucho» y preguntar por «CAUCHO» no dejen dos entradas.
  static String _clave(String termino) => termino.trim().toUpperCase();

  static Map<String, dynamic> _aJson(TerminoGlosario t) => {
    'termino': t.termino,
    'definicion': t.definicion,
    'fechaIncorporacion': t.fechaIncorporacion.toIso8601String(),
  };

  static TerminoGlosario _desdeJson(Map<String, dynamic> json) =>
      TerminoGlosario(
        termino: json['termino'] as String,
        definicion: json['definicion'] as String,
        fechaIncorporacion: DateTime.parse(
          json['fechaIncorporacion'] as String,
        ),
      );
}
