/// El presupuesto, desenvuelto, para las pruebas que no están midiendo la
/// negativa.
///
/// `calcularPresupuesto` devuelve un sellado desde la feature 014: el objetivo
/// de una semana depende de dónde cae en su mesociclo, y un escalón que saca
/// el volumen del rango de la categoría es un impedimento y no un recorte.
///
/// La mayoría de las pruebas que lo llaman están midiendo otra cosa —el
/// reparto, la cuantización, el determinismo— y lo que necesitan es el
/// presupuesto. **Las que miden la negativa no usan esto**: comprueban el
/// sellado, que para eso está.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/presupuesto.dart';

Presupuesto elPresupuesto(PeticionGeneracion peticion) {
  final resultado = calcularPresupuesto(peticion);

  expect(
    resultado,
    isA<PresupuestoListo>(),
    reason: resultado is NoSePudoPresupuestar
        ? 'no se pudo presupuestar: '
              '${resultado.impedimentos.map((i) => i.explicacion).join(' | ')}'
        : 'no se pudo presupuestar',
  );

  return (resultado as PresupuestoListo).presupuesto;
}
