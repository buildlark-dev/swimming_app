// La compuerta de la feature 019, mitad del dominio (T008).
//
// ## Por qué esta compuerta tiene otra forma que las tres anteriores
//
// Las features 025, 026 y 027 abrieron reproduciendo un defecto: una prueba que
// afirmaba lo correcto y fallaba porque el código hacía lo incorrecto. Aquí no
// hay defecto. No hay vídeo, que es distinto.
//
// Y eso importa, porque la tentación en una feature que añade es escribir una
// prueba contra algo que todavía no existe —un fichero, una clase, una regla—,
// verla fallar y llamarlo compuerta. **Eso no mide nada**: un fallo de
// compilación disfrazado de prueba. Esta feature lo tiene fresco, porque la
// compuerta de la 027 se sembró así en su primer intento y hubo que rehacerla.
//
// Así que esta afirma algo **sobre el sistema tal y como está hoy**, dentro de
// código que ya existe, y falla **sobre su propia afirmación**.
//
// ## La predicción, escrita antes de correrla
//
// `PeticionDeFeedback` ya tiene el campo `video` y ya existe
// `ReferenciaDeVideo`: los dejó puestos la feature 010 para un día que no había
// llegado. Lo que hay en medio es una negativa deliberada, en
// `lib/dominio/analisis/peticion_de_feedback.dart`:
//
//     if (video != null) throw const VideoTodaviaNo();
//
// Predicción: esta prueba **falla al construir la petición**, lanzando
// `VideoTodaviaNo`, cuyo mensaje dice que el campo existe «para que la puerta
// del servidor esté escrita y probada, no para usarse todavía».
//
// Si PASA antes del cambio, la negativa no está donde la medición dice: hay que
// parar, averiguar dónde está y escribirlo en research.md antes de tocar una
// línea de producción.

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/analisis/peticion_de_feedback.dart';

void main() {
  test('una petición de feedback acepta un vídeo y lo conserva', () {
    final subido = DateTime(2026, 12, 22, 18, 30);

    final peticion = PeticionDeFeedback(
      nadadorId: 'u-ana',
      planId: 'p-uno',
      sesionId: 's-tres',
      pregunta: '¿Voy bien de rolido en el 200?',
      pedidaEn: DateTime(2026, 12, 22, 19),
      video: ReferenciaDeVideo(
        ruta: 'videos/u-ana/v-uno',
        subidoEn: subido,
      ),
    );

    // Lo que la feature promete: que el vídeo llegue y siga ahí. Se afirma
    // sobre la referencia entera y no solo sobre «no es nulo», porque una
    // petición que acepta el vídeo y lo tira pasaría esa versión más floja.
    expect(peticion.video, isNotNull);
    expect(peticion.video!.ruta, 'videos/u-ana/v-uno');
    expect(peticion.video!.subidoEn, subido);

    // Y que aceptar un vídeo no se lleva por delante lo que la petición ya era.
    expect(peticion.pregunta, '¿Voy bien de rolido en el 200?');
    expect(peticion.nadadorId, 'u-ana');
  });

  test('una petición sin vídeo sigue siendo válida y lo deja nulo', () {
    // El caso que impide que la prueba de arriba pase en vacío: si el
    // constructor empezara a exigir vídeo, esta se caería.
    final peticion = PeticionDeFeedback(
      nadadorId: 'u-ana',
      planId: 'p-uno',
      sesionId: 's-cuatro',
      pregunta: '¿Y la salida?',
      pedidaEn: DateTime(2026, 12, 22, 19),
    );

    expect(peticion.video, isNull);
  });
}
