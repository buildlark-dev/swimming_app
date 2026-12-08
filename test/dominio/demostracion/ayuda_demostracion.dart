/// Lo que las pruebas del mes de demostración necesitan montar.
///
/// Una estructura **confirmada y válida** de cualquier categoría, con la fase
/// que esa categoría admite y una duración que alcanza para su volumen mínimo.
/// Las dos cosas las comprueba el servidor antes de guardar, así que una
/// estructura de prueba que no las cumpliera probaría un caso que no puede
/// existir.
library;

import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/generacion/ritmos.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

/// La duración mínima que el motor acepta para esta categoría, redondeada
/// hacia arriba a cinco minutos. La misma cuenta que hace la pantalla del
/// entrenador.
int duracionQueAlcanza(Categoria categoria) {
  final minutos = EstimacionDuracion(
    categoria,
  ).minutosPara(categoria.volumenPorSesion.minimo);
  return ((minutos + 4) ~/ 5) * 5;
}

/// Los días en que entrena la nadadora de prueba, para su categoría.
///
/// Tantos como `diasQueHacenFalta` pide, y repartidos como los reparte
/// `_primerosDias` en la pantalla de estructura del entrenador. **Empiezan en
/// lunes a propósito**: las pruebas que fechan el mes arrancan un lunes, así
/// que su primera sesión sigue cayendo el día en que elige.
List<int> diasDePrueba([Categoria categoria = Categoria.precompetitivo]) =>
    switch (diasQueHacenFalta(categoria.sesionesPorSemana)) {
      1 => const [3],
      2 => const [2, 4],
      3 => const [1, 3, 5],
      4 => const [1, 2, 4, 5],
      5 => const [1, 2, 3, 4, 5],
      6 => const [1, 2, 3, 4, 5, 6],
      _ => const [1, 2, 3, 4, 5, 6, 7],
    };

EstructuraDeDemostracion estructuraDePrueba({
  String id = 'e-1',
  Categoria categoria = Categoria.precompetitivo,
  String componenteAcentuado = 'Base aerobia',
  String titulo = 'Un mes de fondo',
  Estilo estiloObjetivo = Estilo.libre,
  String pruebaObjetivo = '200 Libre',
  int version = 1,
  bool vigente = true,
  String? versionAnterior,
  int? duracionSesionMinutos,
}) => EstructuraDeDemostracion(
  id: id,
  categoria: categoria,
  componenteAcentuado: componenteAcentuado,
  // Obligatoria donde la categoría la usa, prohibida donde no (FR-008b).
  faseAtr: categoria.usaAtr ? FaseAtr.acumulacion : null,
  titulo: titulo,
  paraQueSirve: 'Para aguantar más sin cansarte tanto al final.',
  estiloObjetivo: estiloObjetivo,
  pruebaObjetivo: pruebaObjetivo,
  diasPorSemana: categoria.sesionesPorSemana,
  duracionSesionMinutos: duracionSesionMinutos ?? duracionQueAlcanza(categoria),
  confirmadaPor: 'Sebastián Gallón',
  confirmadaEn: DateTime(2026, 12, 6),
  version: version,
  vigente: vigente,
  versionAnterior: versionAnterior,
  versionMetodologia: '3.6.0',
);
