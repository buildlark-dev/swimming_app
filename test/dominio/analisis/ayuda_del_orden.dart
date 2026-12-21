/// Lo que comparten las pruebas del orden de la lectura (feature 026).
///
/// Va aparte porque cuatro pruebas siembran el mismo plan, y copiarlo cuatro
/// veces hace que un arreglo tenga que acertar cuatro sitios.
library;

import 'package:natacion_app/dominio/analisis/lectura_del_nadador.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';

import 'dobles_de_analisis.dart';

final DateTime hoyDelOrden = DateTime(2026, 12, 17);

final DateTime haceDosSemanas = DateTime(2026, 12, 3);
final DateTime haceUnaSemana = DateTime(2026, 12, 10);
final DateTime dentroDeTresDias = DateTime(2026, 12, 20);
final DateTime dentroDeUnMes = DateTime(2027, 1, 17);
final DateTime dentroDeTresMeses = DateTime(2027, 3, 17);

/// Pasado, hoy, futuro y una sin fecha.
Plan planCompleto() => mesociclo(
  id: 'plan-1',
  sesiones: [
    sesionDe(id: 'hace-dos-semanas', fecha: haceDosSemanas),
    sesionDe(id: 'hace-una-semana', fecha: haceUnaSemana),
    sesionDe(id: 'hoy', fecha: hoyDelOrden),
    sesionDe(id: 'dentro-de-tres-dias', fecha: dentroDeTresDias),
    sesionDe(id: 'dentro-de-un-mes', fecha: dentroDeUnMes),
    sesionDe(id: 'dentro-de-tres-meses', fecha: dentroDeTresMeses),
    sesionDe(id: 'sin-fecha', fecha: null),
  ],
);

Future<LecturaDelNadador> leer(
  List<Plan> mesociclos, {
  DateTime? cuando,
}) => leerAlNadador(
  nadador: ana(),
  mesociclos: mesociclos,
  registros: RegistrosDeMentira(),
  planes: PlanesDeMentira(mesociclos),
  hoy: cuando ?? hoyDelOrden,
);

extension LosIds on LecturaDelNadador {
  List<String> get ids => [for (final r in respuestas) r.sesion.id ?? '(sin id)'];
}
