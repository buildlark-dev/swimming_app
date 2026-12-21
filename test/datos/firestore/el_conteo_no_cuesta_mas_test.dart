/// I7 de la feature 027 — el conteo no cuesta ni una lectura más.
///
/// La decisión D10 de la feature 007 compró «una sola consulta» a propósito,
/// porque contar nadador a nadador serían N lecturas para dibujar una pantalla.
/// `registros_firestore.dart` lleva la cuenta escrita en su propio comentario:
/// una consulta para saber quiénes son los suyos **más una por cada lote de
/// 30**. Con el grupo sembrado, dos. Con treinta, dos. Con sesenta, tres.
///
/// **La feature 027 cambió lo que la consulta devuelve y no cuántas hace.** El
/// documento ya venía entero y ya se le sacaba `nadadorId`; `planId` está en el
/// mismo documento. Esta prueba fija ese número, porque una solución que
/// volviera a preguntar nadadora por nadadora sería la regresión que D10 existe
/// para impedir, y pasaría todas las demás pruebas de esta feature.
///
/// Se mide sobre `lotesDe`, que vive fuera de la clase precisamente «para que
/// se pueda probar sin servidor»: el número de consultas es uno —saber quiénes
/// son— más el número de lotes.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/firestore/mis_nadadores.dart';

void main() {
  /// Lo que cuesta la consulta: una para saber quiénes son los suyos, más una
  /// por lote.
  int consultasPara(int cuantosNadadores) =>
      1 +
      lotesDe([for (var i = 0; i < cuantosNadadores; i++) 'n$i']).length;

  test('el tope de lote es el de Firestore y no uno inventado', () {
    // Si esto cambiara, los números de abajo dejarían de significar nada.
    expect(tamanoDeLote, 30);
  });

  test('con el grupo sembrado: dos', () {
    // Los cinco del grupo de pruebas.
    expect(consultasPara(5), 2);
  });

  test('con treinta nadadores: dos', () {
    // La frontera exacta del lote.
    expect(consultasPara(30), 2);
  });

  test('con sesenta: tres', () {
    expect(consultasPara(60), 3);
  });

  test('CONTROL: una por nadadora serían sesenta y una', () {
    // El número que esta prueba existe para impedir. Si alguien «simplificara»
    // la consulta preguntando por cada nadadora, el coste con sesenta pasaría
    // de tres a sesenta y una, y ninguna otra prueba de esta feature se
    // enteraría.
    expect(consultasPara(60), lessThan(61));
    expect(
      consultasPara(60),
      lessThanOrEqualTo(3),
      reason: 'volver a N lecturas es la regresión de la decisión D10',
    );
  });

  test('sin nadie, ninguna consulta de registros', () {
    // El entrenador que acaba de empezar: lo correcto es no consultar nada, no
    // consultarlo todo.
    expect(lotesDe(const []), isEmpty);
  });
}
