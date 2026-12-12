/// **El estilo con el que se audita sale de la petición, no de la ficha.**
///
/// Esta es la afirmación que la US3 tenía más probabilidades de equivocar, así
/// que se mide en vez de razonarse.
///
/// `Nadador.faltas` exigía `estiloObjetivo` con este motivo escrito: «sin él no
/// se puede validar la distribución de estilos». **El motivo es falso.** El
/// criterio que valida la distribución lee `plan.estiloObjetivo`, y el plan
/// recibe el suyo de `peticion.estiloObjetivo` en `generador.dart:131`. La
/// ficha de la nadadora no participa.
///
/// Es lo que hace que quitarlo de `faltas` sea seguro, y no una concesión: el
/// lector que supuestamente lo necesitaba nunca lo leyó de ahí.
///
/// Lo que sí lo lee de la ficha es la solicitud del macrociclo, y eso se
/// comprueba aparte, en `una_sola_regla_de_perfil_test.dart` (T036).
///
/// ## Un hallazgo que salió de escribir esta prueba
///
/// La primera versión afirmaba que un plan generado pasa la auditoría de
/// estilos, y con `Estilo.espalda` **no pasa**: `PriorizacionEstilos` tiene
/// tabla para libre, pecho y mariposa, y espalda solo aparece como estilo
/// complementario de los tres. Así que una nadadora cuyo objetivo sea espalda
/// recibe un plan que la auditoría no deja aprobar.
///
/// **No se arregla aquí ni se inventa una fila.** La sección 13 es suya y el
/// principio I dice que la metodología manda; añadir rangos para espalda a ojo
/// sería el software decidiendo metodología. Queda preguntado.
///
/// Lo que sí hace esta prueba es medir el **origen** del estilo de forma
/// diferencial, que es lo que T031 afirma: dos peticiones con estilos
/// distintos, y lo que la auditoría nombra cambia con la petición. Eso vale
/// tanto si el plan se aprueba como si no, y por eso es mejor que la
/// afirmación que escribí primero.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/auditoria/auditoria.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

import '../notacion/ayuda_pruebas.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();

  PeticionGeneracion peticion(Estilo estilo, String prueba) =>
      PeticionGeneracion(
        categoria: Categoria.precompetitivo,
        estiloObjetivo: estilo,
        pruebaObjetivo: prueba,
        faseAtr: FaseAtr.acumulacion,
        componenteAcentuado: 'Base aerobia',
        diasDisponibles: [
          DateTime(2026, 12, 7),
          DateTime(2026, 12, 9),
          DateTime(2026, 12, 11),
        ],
        longitudPiscina: 25,
        duracionSesionMinutos: 90,
      );

  Plan elPlan(PeticionGeneracion cual) =>
      (Generador(biblioteca: biblioteca).generar(cual) as MicrocicloGenerado)
          .plan;

  group('T031 — el plan lleva el estilo que ella eligió', () {
    test('libre en la petición, libre en el plan', () {
      expect(
        elPlan(peticion(Estilo.libre, '200 Libre')).estiloObjetivo,
        Estilo.libre,
      );
    });

    test('espalda en la petición, espalda en el plan', () {
      // **El control de la de arriba.** Con un solo estilo, un plan que
      // siempre dijera «libre» habría pasado. Dos estilos distintos miden que
      // el plan sigue a la petición en vez de traer uno propio.
      expect(
        elPlan(peticion(Estilo.espalda, '100 Espalda')).estiloObjetivo,
        Estilo.espalda,
      );
    });
  });

  group('T031 — y la auditoría lo lee del plan', () {
    /// Lo que la auditoría dice del estilo de este plan.
    String loQueDiceDelEstilo(Estilo estilo, String prueba) => Auditoria()
        .impedimentosPara(elPlan(peticion(estilo, prueba)))
        .map((i) => i.toString())
        .join(' | ');

    test('nombra el estilo de la petición, y cambia con ella', () {
      // **Diferencial a propósito.** Que la auditoría mencione un estilo no
      // dice de dónde lo saca; que mencione **otro** cuando la petición trae
      // otro, sí. Y como aquí no se construye ninguna ficha, no hay un estilo
      // de perfil del que pudiera estar tirándolo.
      expect(
        loQueDiceDelEstilo(Estilo.espalda, '100 Espalda'),
        contains('Espalda'),
      );
      expect(
        loQueDiceDelEstilo(Estilo.espalda, '100 Espalda'),
        isNot(contains('Mariposa')),
      );
    });

    test('con un estilo que sí tiene priorización, no se queja de eso', () {
      // Libre y mariposa tienen tabla; espalda no. Esto separa las dos cosas:
      // la auditoría resuelve bien el estilo del plan, y lo que falta es una
      // fila de la sección 13, no un lector equivocado.
      for (final caso in {
        Estilo.libre: '200 Libre',
        Estilo.mariposa: '100 Mariposa',
      }.entries) {
        expect(
          loQueDiceDelEstilo(caso.key, caso.value),
          isNot(contains('no tiene priorización definida')),
          reason: '${caso.key.nombre} sí está en la tabla',
        );
      }
    });

    test('y no hace falta ninguna ficha para auditarlo', () {
      // La prueba entera de esta afirmación: en este archivo no se construye
      // un `Nadador` en ningún sitio. La auditoría no tiene de dónde leer un
      // estilo de perfil, y audita igual.
      final plan = elPlan(peticion(Estilo.mariposa, '100 Mariposa'));

      expect(plan.estiloObjetivo, Estilo.mariposa);
      expect(() => Auditoria().impedimentosPara(plan), returnsNormally);
    });
  });
}
