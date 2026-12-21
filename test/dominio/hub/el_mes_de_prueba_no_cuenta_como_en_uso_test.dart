/// FR-001 — un plan cuenta como «en uso» solo por respuestas a él mismo.
///
/// **La compuerta de la feature 027.** Lo que afirma esta prueba es lo que el
/// recorrido del entrenador encontró y lo que la fase 0 midió de punta a punta
/// el 2026-12-20: contestar una sesión del mes de prueba sella el registro con
/// `planId: planActual.id`, y para la demostración ese identificador **es el de
/// la nadadora** —no hay documento en `planes/` que le corresponda, así que el
/// del mes es el suyo y el del plan también—. La consulta que alimenta el
/// resumen filtraba por nadadora y no por plan, así que un plan que él entregó
/// se contaba «en uso» por un mes que él no escribió.
///
/// PREDICCIÓN ESCRITA ANTES DE CORRERLA: esta prueba **falla hoy**. Con un plan
/// publicado suyo, una asignación a ella y CERO respuestas a sesiones de ese
/// plan, `idsEnUso` **sí** lo contiene. Si pasara antes del cambio, el defecto
/// no está donde la medición dice: hay que parar, averiguar dónde está y
/// escribirlo en `research.md` antes de seguir. No se afloja la compuerta hasta
/// que falle: la compuerta está bien y el código está mal.
///
/// Sobre la forma del argumento: en la fase 2 del plan, `nadadoresConRegistros`
/// pasa de «quién contestó algo» a «qué planes ha contestado cada nadadora».
/// **La afirmación de abajo no cambia con eso**, solo cambia la línea que
/// siembra. Eso es a propósito: la compuerta mide el resultado, no la firma.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/asignacion.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/hub/resumen_del_entrenador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

void main() {
  final hoy = DateTime(2026, 12, 21);

  /// Ella. Su identificador es también el del plan de su mes de prueba, y de
  /// ahí sale toda esta feature.
  const ana = 'n-ana';

  /// El plan que él sí escribió, entregado y asignado a ella.
  const suyo = 'p-del-entrenador';

  Plan publicado(String id) => Plan(
    id: id,
    nombre: 'Mesociclo 1',
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    estado: EstadoPlan.publicado,
    versionMetodologia: '3.6.0',
  );

  ResumenDelEntrenador resumenCon(Map<String, Set<String>> queHaContestado) =>
      ResumenDelEntrenador.de(
        planes: [publicado(suyo)],
        asignaciones: [
          // `Asignacion` exige `asignadaEn` además de las dos partes: la pone
          // el servidor, igual que la del consentimiento.
          Asignacion(planId: suyo, nadadorId: ana, asignadaEn: hoy),
        ],
        nadadoresConRegistros: queHaContestado,
      );

  group('un plan entregado y un mes de prueba contestado', () {
    test('lo que ella contestó de su mes no pone el plan de él «en uso»', () {
      // Lo único que ella ha contestado son sesiones de su mes de prueba, y el
      // identificador de plan de esos registros es el suyo.
      final resumen = resumenCon({
        ana: {ana},
      });

      // Primero, que el caso sembrado sea el que decimos: el plan existe y está
      // entregado a ella. Sin esto la afirmación de abajo podría pasar porque
      // no hay plan ninguno que contar.
      expect(
        resumen.todos,
        contains(suyo),
        reason: 'el caso tiene que tener el plan de él, o no mide nada',
      );

      expect(
        resumen.idsEnUso,
        isNot(contains(suyo)),
        reason:
            'un plan que él entregó no está «en uso» porque ella contestara un '
            'mes de prueba que él no escribió',
      );
    });

    test('pero en cuanto contesta una sesión SUYA, el plan sí está en uso', () {
      // **Esta prueba existe para que la de arriba no pase en vacío.** Sin
      // ella, la compuerta pasaría igual si «en uso» dejara de contar
      // cualquier cosa, que es el defecto contrario y tan malo como el
      // primero: un entrenador que entrega un plan y lo ve sin usar aunque su
      // nadadora lo esté nadando.
      final resumen = resumenCon({
        ana: {ana, suyo},
      });

      expect(
        resumen.idsEnUso,
        contains(suyo),
        reason:
            'el arreglo distingue de qué plan es la respuesta; no apaga el '
            'recuento',
      );
    });

    test('y una respuesta a otro plan suyo tampoco pone este en uso', () {
      // El tercer caso: que lo que decide sea el plan y no «algún plan de él».
      final resumen = resumenCon({
        ana: {'p-otro-suyo'},
      });

      expect(resumen.todos, contains(suyo));
      expect(resumen.idsEnUso, isNot(contains(suyo)));
    });
  });
}
