/// **La primera prueba de la feature**, y el plan dice por qué.
///
/// Toda la defensa del principio IV descansa en una afirmación: *un mes
/// derivado de una estructura que él confirmó es un mes que él firmó.* La
/// constitución la respalda, pero solo para una estructura **fija** — «fijada
/// esa estructura, mesociclos, microciclos y sesiones se derivan por
/// construcción» —, y una estructura es fija solo si editarla no puede alcanzar
/// un mes ya generado de ella.
///
/// Si una edición alcanzara hacia atrás, lo que ella está siguiendo sería algo
/// sobre lo que él ya cambió de opinión, y su firma estaría sobre un objeto que
/// se mueve. Eso es FR-006, y no es un detalle de comodidad.
///
/// **La regla de la edición vive en el dominio** y no solo en el servidor en
/// TypeScript. Es la lección que la feature 012 dejó escrita en la relectura de
/// su propio principio II: una regla escrita dentro del repositorio de Firestore
/// se movió al dominio «donde se puede comprobar sin un servidor». El servidor
/// la hace cumplir en una transacción (garantía S6, probada en
/// `demostracion_transaccion.test.js`); esto comprueba qué tiene que pasar.
///
/// **Por qué el mes se construye aquí y no se genera con el motor**: lo que se
/// pone a prueba es si una edición *alcanza* un mes que ya existe. Cómo se
/// compuso ese mes no cambia la respuesta, así que construirlo a mano aísla la
/// variable en lugar de debilitar la prueba. Que el motor componga de verdad lo
/// fija `determinista_test.dart` (T028).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/demostracion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/edicion_de_estructura.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

void main() {
  final confirmadaEn = DateTime(2026, 12, 1, 9);
  final editadaEn = DateTime(2026, 12, 20, 11);

  EstructuraDeDemostracion version1() => EstructuraDeDemostracion(
    id: 'demo-pre-base',
    categoria: Categoria.precompetitivo,
    componenteAcentuado: 'Base aerobia',
    faseAtr: FaseAtr.acumulacion,
    titulo: 'Un mes de fondo',
    paraQueSirve: 'Para aguantar más.',
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '200 Libre',
    diasPorSemana: 3,
    duracionSesionMinutos: 90,
    confirmadaPor: 'Sebastián Gallón',
    confirmadaEn: confirmadaEn,
    version: 1,
    vigente: true,
    versionMetodologia: '3.6.0',
  );

  /// El mes que ella ya tiene, salido de la versión 1.
  MesDeDemostracion suMes(EstructuraDeDemostracion de) => MesDeDemostracion(
    nadadorId: 'n-sin-comunidad',
    estructuraId: de.id,
    estructuraVersion: de.version,
    confirmadaPor: de.confirmadaPor,
    componenteAcentuado: de.componenteAcentuado,
    empieza: DateTime(2026, 12, 5),
    plan: Plan(
      nombre: 'Un mes de fondo',
      categoria: de.categoria,
      estiloObjetivo: de.estiloObjetivo,
      pruebaObjetivo: de.pruebaObjetivo,
      faseAtr: de.faseAtr,
      estado: EstadoPlan.publicado,
      origen: OrigenPlan.automatico,
    ),
    longitudPiscina: 25,
    versionMetodologia: de.versionMetodologia,
    auditoria: const <String, dynamic>{'cumple': true},
  );

  group('editar crea una versión y no toca la anterior', () {
    test('la nueva es la 2, y apunta a la 1', () {
      final edicion = editarEstructura(
        actual: version1(),
        nuevoId: 'demo-pre-base-v2',
        titulo: 'Un mes de fondo, revisado',
        paraQueSirve: 'Para aguantar más, con menos volumen la última semana.',
        componenteAcentuado: 'Base aerobia',
        faseAtr: FaseAtr.acumulacion,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: '200 Libre',
        diasPorSemana: 3,
        duracionSesionMinutos: 90,
        editadaEn: editadaEn,
        versionMetodologia: '3.6.0',
      );

      expect(edicion.nueva.version, 2);
      expect(edicion.nueva.versionAnterior, 'demo-pre-base');
      expect(edicion.nueva.vigente, isTrue);
    });

    test('la anterior queda retirada, y por lo demás intacta', () {
      final antes = version1();
      final edicion = editarEstructura(
        actual: antes,
        nuevoId: 'demo-pre-base-v2',
        titulo: 'Otro título',
        paraQueSirve: 'Otro texto.',
        componenteAcentuado: 'Base aerobia',
        faseAtr: FaseAtr.transformacion,
        estiloObjetivo: Estilo.espalda,
        pruebaObjetivo: '100 Espalda',
        diasPorSemana: 3,
        duracionSesionMinutos: 120,
        editadaEn: editadaEn,
        versionMetodologia: '3.7.0',
      );

      // **Solo `vigente` cambia.** Si cambiara algo más, el mes que apunta a
      // esta versión estaría siguiendo algo distinto de lo que él firmó.
      expect(edicion.retirada.vigente, isFalse);
      expect(edicion.retirada.id, antes.id);
      expect(edicion.retirada.version, antes.version);
      expect(edicion.retirada.titulo, antes.titulo);
      expect(edicion.retirada.paraQueSirve, antes.paraQueSirve);
      expect(edicion.retirada.componenteAcentuado, antes.componenteAcentuado);
      expect(edicion.retirada.faseAtr, antes.faseAtr);
      expect(edicion.retirada.estiloObjetivo, antes.estiloObjetivo);
      expect(edicion.retirada.pruebaObjetivo, antes.pruebaObjetivo);
      expect(
        edicion.retirada.duracionSesionMinutos,
        antes.duracionSesionMinutos,
      );
      expect(edicion.retirada.confirmadaEn, antes.confirmadaEn);
      expect(edicion.retirada.versionMetodologia, antes.versionMetodologia);
    });

    test('la firma de la nueva es nueva, no heredada', () {
      // Confirmar una edición es firmar otra vez. Arrastrar `confirmadaEn`
      // haría que la versión 2 dijera que se firmó antes de existir.
      final edicion = editarEstructura(
        actual: version1(),
        nuevoId: 'demo-pre-base-v2',
        titulo: 'Un mes de fondo, revisado',
        paraQueSirve: 'Para aguantar más.',
        componenteAcentuado: 'Base aerobia',
        faseAtr: FaseAtr.acumulacion,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: '200 Libre',
        diasPorSemana: 3,
        duracionSesionMinutos: 90,
        editadaEn: editadaEn,
        versionMetodologia: '3.6.0',
      );

      expect(edicion.nueva.confirmadaEn, editadaEn);
      expect(edicion.nueva.confirmadaEn, isNot(confirmadaEn));
      expect(edicion.nueva.confirmadaPor, 'Sebastián Gallón');
    });

    test('la tercera versión apunta a la segunda, no a la primera', () {
      final dos = editarEstructura(
        actual: version1(),
        nuevoId: 'v2',
        titulo: 'Dos',
        paraQueSirve: 'Dos.',
        componenteAcentuado: 'Base aerobia',
        faseAtr: FaseAtr.acumulacion,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: '200 Libre',
        diasPorSemana: 3,
        duracionSesionMinutos: 90,
        editadaEn: editadaEn,
        versionMetodologia: '3.6.0',
      ).nueva;

      final tres = editarEstructura(
        actual: dos,
        nuevoId: 'v3',
        titulo: 'Tres',
        paraQueSirve: 'Tres.',
        componenteAcentuado: 'Base aerobia',
        faseAtr: FaseAtr.acumulacion,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: '200 Libre',
        diasPorSemana: 3,
        duracionSesionMinutos: 90,
        editadaEn: DateTime(2027, 1, 15),
        versionMetodologia: '3.6.0',
      ).nueva;

      expect(tres.version, 3);
      expect(tres.versionAnterior, 'v2');
    });
  });

  group('el mes que ella ya tiene no se mueve', () {
    test('sigue apuntando a la versión 1 después de la edición', () {
      final antes = version1();
      final mes = suMes(antes);

      editarEstructura(
        actual: antes,
        nuevoId: 'demo-pre-base-v2',
        titulo: 'Otro título',
        paraQueSirve: 'Otro texto.',
        componenteAcentuado: 'Ritmo',
        faseAtr: FaseAtr.transformacion,
        estiloObjetivo: Estilo.espalda,
        pruebaObjetivo: '100 Espalda',
        diasPorSemana: 3,
        duracionSesionMinutos: 120,
        editadaEn: editadaEn,
        versionMetodologia: '3.7.0',
      );

      expect(mes.estructuraId, 'demo-pre-base');
      expect(mes.estructuraVersion, 1);
    });

    test('y su plan es idéntico, campo por campo', () {
      // Lo que el plan de la feature pide comprobar: idéntico **campo por
      // campo**, no «parece igual».
      final antes = version1();
      final mes = suMes(antes);

      final planAntes = (
        nombre: mes.plan.nombre,
        categoria: mes.plan.categoria,
        estilo: mes.plan.estiloObjetivo,
        prueba: mes.plan.pruebaObjetivo,
        fase: mes.plan.faseAtr,
        estado: mes.plan.estado,
        origen: mes.plan.origen,
        piscina: mes.longitudPiscina,
        acento: mes.componenteAcentuado,
        firmadoPor: mes.confirmadaPor,
        metodologia: mes.versionMetodologia,
        empieza: mes.empieza,
        termina: mes.termina,
      );

      editarEstructura(
        actual: antes,
        nuevoId: 'demo-pre-base-v2',
        titulo: 'Otro título',
        paraQueSirve: 'Otro texto.',
        componenteAcentuado: 'Ritmo',
        faseAtr: FaseAtr.transformacion,
        estiloObjetivo: Estilo.espalda,
        pruebaObjetivo: '100 Espalda',
        diasPorSemana: 3,
        duracionSesionMinutos: 120,
        editadaEn: editadaEn,
        versionMetodologia: '3.7.0',
      );

      expect((
        nombre: mes.plan.nombre,
        categoria: mes.plan.categoria,
        estilo: mes.plan.estiloObjetivo,
        prueba: mes.plan.pruebaObjetivo,
        fase: mes.plan.faseAtr,
        estado: mes.plan.estado,
        origen: mes.plan.origen,
        piscina: mes.longitudPiscina,
        acento: mes.componenteAcentuado,
        firmadoPor: mes.confirmadaPor,
        metodologia: mes.versionMetodologia,
        empieza: mes.empieza,
        termina: mes.termina,
      ), planAntes);
    });

    test('la edición no puede alcanzarlo porque el mes lleva su plan dentro', () {
      // **El motivo estructural, dicho en una prueba.** El mes no guarda una
      // referencia a la estructura de la que leer sesiones: guarda el plan
      // compuesto. Una edición no tiene por dónde propagarse.
      final mes = suMes(version1());

      expect(mes.plan.sesiones, isNotNull);
      expect(MesDeDemostracion.camposDeclarados, contains('plan'));
      expect(
        MesDeDemostracion.camposDeclarados,
        isNot(contains('estructura')),
        reason:
            'si el mes guardara la estructura en vez de su plan, editarla '
            'alcanzaría hacia atrás y la firma estaría sobre algo que se mueve',
      );
    });
  });

  group('lo retirado sigue existiendo, y por eso', () {
    test('una versión retirada no se ofrece, pero se puede leer', () {
      // No se borra: el mes de ella apunta a ella por identificador. Pero
      // retirada no entra en el catálogo.
      final edicion = editarEstructura(
        actual: version1(),
        nuevoId: 'demo-pre-base-v2',
        titulo: 'Revisado',
        paraQueSirve: 'Revisado.',
        componenteAcentuado: 'Base aerobia',
        faseAtr: FaseAtr.acumulacion,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: '200 Libre',
        diasPorSemana: 3,
        duracionSesionMinutos: 90,
        editadaEn: editadaEn,
        versionMetodologia: '3.6.0',
      );

      final catalogo = CatalogoDeDemostracion.desde([
        edicion.retirada,
        edicion.nueva,
      ]);

      expect(catalogo, isA<NoHaySuficientes>());
      expect((catalogo as NoHaySuficientes).cuantasHay, 1);
      expect(edicion.retirada.titulo, 'Un mes de fondo');
    });
  });
}
