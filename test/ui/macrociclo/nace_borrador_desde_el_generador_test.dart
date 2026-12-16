/// Lo que sale por la puerta nueva nace borrador y marcado (T019, 017, FR-005).
///
/// El principio IV lo exige de toda automatización: la salida nace en
/// `borrador`, queda marcada con **cómo** se generó, y no llega a un nadador
/// sin su firma. La feature 009 ya lo cumple; lo que esta prueba fija es que
/// **sigue siendo verdad entrando por el generador**.
///
/// Se mira el objeto guardado y no el código de `derivar_macrociclo.dart`:
/// leer el código diría lo que el código pretende, no lo que llega al disco.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

import 'ayuda_macrociclo.dart';

void main() {
  final delGenerador = PeticionGeneracion(
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '200 Libre',
    faseAtr: FaseAtr.acumulacion,
    componenteAcentuado: 'Técnica',
    // **Cuatro días, no dos.** Con dos, la derivación falla de verdad y la
    // pantalla lo dice: «No se pudo derivar en Acumulación, semana 1 de 7».
    // Precompetitivo pide más sesiones de las que caben en dos días, así que
    // una petición de dos días es incompatible con la categoría — y que la app
    // lo diga en vez de derivar algo flojo es lo correcto. Queda anotado para
    // el recorrido: prerrellenar los días desde el generador puede traer menos
    // de los que la categoría necesita.
    diasDisponibles: [
      DateTime(2026, 11, 2),
      DateTime(2026, 11, 3),
      DateTime(2026, 11, 5),
      DateTime(2026, 11, 6),
    ],
    longitudPiscina: 25,
    duracionSesionMinutos: 90,
    alcance: AlcancePedido.macrociclo,
  );

  testWidgets('T019 — confirmada desde el generador, todo nace borrador', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repos = RepositoriosDelMacrociclo();
    List<Plan> mesociclos = const [];

    await tester.pumpWidget(
      montarEstructura(
        repos: repos,
        desdeElGenerador: delGenerador,
        alConfirmar: (guardado) => mesociclos = guardado.mesociclos,
      ),
    );
    await tester.pumpAndSettle();

    // **Los dos modelos ya vienen de la ficha, no del generador.** Es lo que
    // `sugerenciasDesdeLaFicha` hace y lo que `lo_que_viene_del_generador_test`
    // fija: salen de lo que él observó de ella, que es suyo. Aquí no se
    // escriben a mano porque escribirlos encima mediría otra cosa.
    // **Hay que tomar la propuesta.** Dar la fecha de entrada no construye los
    // bloques: eso lo hace elegir un lapso o el día, que es lo que llama a
    // `_tomarLaPropuesta`. Sin bloques no se puede confirmar, y la prueba
    // diría «no derivó nada» cuando lo que pasa es que no se le pidió nada.
    await elegirLaFecha(tester);

    await tester.ensureVisible(
      find.byKey(const Key('confirmar-la-estructura')),
    );
    await tester.tap(find.byKey(const Key('confirmar-la-estructura')));
    await tester.pumpAndSettle();

    // **El objeto que se entregó, no una consulta al repositorio.** Es lo que
    // acaba de guardarse y lo que sigue camino hacia la revisión; preguntarle
    // al repositorio por su cuenta mediría cómo está indexado, no qué nació.
    expect(mesociclos, isNotEmpty, reason: 'no derivó nada al confirmar');

    for (final plan in mesociclos) {
      expect(
        plan.estado,
        EstadoPlan.borrador,
        reason: 'un mesociclo llegó firmado sin que él lo firmara',
      );
    }

    // **T053 (FR-017): queda donde queda lo de siempre.** Las dos puertas
    // guardan con la misma llamada, así que es verdad por construcción. Se
    // mide igual: «por construcción» es un argumento, y el principio III pide
    // una medida. Esta es la lectura por la que el entrenador encuentra los
    // macrociclos de los suyos, vengan de donde vengan.
    final suyos = await repos.macrociclos.macrocicloPorNadador();
    expect(
      suyos['n-ana'],
      isNotNull,
      reason: 'confirmado desde el generador y no aparece donde los demás',
    );
  });
}

