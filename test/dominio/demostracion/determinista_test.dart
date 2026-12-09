/// La misma estructura, la misma piscina y el mismo día: el mismo mes.
///
/// **Es lo que permite decirle que su mes no cambió solo** (FR-015, SC-004).
/// Un generador con azar dentro produce dos meses distintos de la misma
/// estructura, y entonces «esto es lo que el entrenador firmó» deja de ser
/// cierto: lo que ella tiene sería una de las muchas cosas que podrían haber
/// salido de lo que él firmó.
///
/// **El control está aquí dentro a propósito**: cambiando solo la longitud de
/// la piscina, el plan cambia. Sin eso, estas pruebas pasarían igual contra una
/// función que devolviera siempre el mismo mes vacío, o que ignorara sus
/// argumentos.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';

import '../notacion/ayuda_pruebas.dart';
import 'ayuda_demostracion.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  final empieza = DateTime(2026, 12, 7);

  MesArmado armar({
    int longitudPiscina = 25,
    DateTime? desde,
    Categoria categoria = Categoria.precompetitivo,
    String acento = 'Base aerobia',
  }) =>
      armarElMes(
            estructura: estructuraDePrueba(
              categoria: categoria,
              componenteAcentuado: acento,
            ),
            nadadorId: 'n-ana',
            longitudPiscina: longitudPiscina,
            empieza: desde ?? empieza,
            diasQueEntrena: diasDePrueba(categoria),
            biblioteca: biblioteca,
            versionMetodologia: '3.6.0',
          )
          as MesArmado;

  /// Todo lo que una sesión manda nadar, en texto comparable.
  String comoTexto(Sesion sesion) => [
    sesion.fecha?.toIso8601String() ?? 'sin fecha',
    sesion.microcicloId ?? 'sin microciclo',
    sesion.objetivoTecnico,
    sesion.objetivoFisiologico,
    '${sesion.rpePrevisto}',
    for (final parte in sesion.partes)
      '${parte.tipo.name}: ${[for (final serie in parte.series) '${serie.repeticiones}x${serie.distancia} ${serie.estilo?.nombre} '
            '${serie.zona?.name} ${serie.ejercicio ?? ''}'].join(' | ')}',
  ].join(' // ');

  String todoElMes(MesArmado armado) =>
      armado.mes.plan.sesiones.map(comoTexto).join('\n');

  group('dos veces lo mismo', () {
    test('el mes sale idéntico, sesión por sesión', () {
      expect(todoElMes(armar()), todoElMes(armar()));
    });

    test('y con el mismo número de sesiones y microciclos', () {
      final uno = armar().mes;
      final dos = armar().mes;

      expect(uno.plan.sesiones.length, dos.plan.sesiones.length);
      expect(uno.plan.microciclos.length, dos.plan.microciclos.length);
      expect(uno.plan.metros, dos.plan.metros);
    });

    test('también en las cinco categorías', () {
      for (final categoria in Categoria.values) {
        expect(
          todoElMes(armar(categoria: categoria)),
          todoElMes(armar(categoria: categoria)),
          reason: '${categoria.nombre} no sale igual dos veces',
        );
      }
    });

    test('la auditoría también sale igual', () {
      expect('${armar().mes.auditoria}', '${armar().mes.auditoria}');
    });
  });

  group('EL CONTROL: lo que cambia, cambia', () {
    test('otra piscina da otro plan', () {
      // El único dato de ella que entra. Si esto no cambiara nada, las pruebas
      // de arriba estarían comparando una función que ignora sus argumentos.
      expect(
        todoElMes(armar(longitudPiscina: 25)),
        isNot(todoElMes(armar(longitudPiscina: 50))),
      );
    });

    test('otro día de inicio da otras fechas', () {
      expect(
        todoElMes(armar(desde: DateTime(2026, 12, 7))),
        isNot(todoElMes(armar(desde: DateTime(2026, 12, 14)))),
      );
    });

    test('otro componente acentuado nombra otro mes', () {
      // FR-008: el acento es lo que distingue a las tres estructuras.
      //
      // **Y hasta hoy solo las nombraba.** Esta prueba pasaba porque el
      // objetivo técnico de cada sesión llevaba el acento dentro —«Base
      // aerobia en Mariposa»—; al quitar esa frase el 2026-12-09, los dos
      // meses salieron **idénticos series por serie**. El acento pone el
      // nombre del microciclo y nada más: el reparto de zonas lo manda la
      // fase ATR, no el acento.
      //
      // Lo que sí cambia, cambia, y eso se mide aquí.
      expect(
        armar(acento: 'Base aerobia').mes.plan.microciclos.first.nombre,
        isNot(armar(acento: 'Técnica').mes.plan.microciclos.first.nombre),
      );
    });

    test('pero todavía no cambia lo que se nada, y eso es de la 013', () {
      // **El hallazgo, medido en lugar de tapado.** Elegir entre tres
      // estructuras que entrenan lo mismo no es elegir, y el principio VI
      // llama a eso escasez inventada. No se arregla aquí porque el acento
      // vive en la demostración (013) y no en el generador (014).
      //
      // El día que el acento mueva el reparto, esta prueba falla y dice que
      // hay que subirla a `isNot`.
      expect(
        todoElMes(armar(acento: 'Base aerobia')),
        todoElMes(armar(acento: 'Técnica')),
        reason: 'si ya se diferencian, cámbialo a isNot y borra esta prueba',
      );
    });

    test('otra categoría da otro mes', () {
      expect(
        todoElMes(armar(categoria: Categoria.precompetitivo)),
        isNot(todoElMes(armar(categoria: Categoria.competitivo))),
      );
    });
  });
}
