/// **El noveno miembro del puerto: el primero que LEE** (feature 029, T033).
///
/// Los otros ocho escriben. Hasta esta feature nadie leía la cita de una
/// nadadora —`confirmarLaCita` la devolvía al confirmarla y nadie la volvía a
/// pedir—, así que **una cita confirmada se desvanecía al recargar**.
///
/// ## Por qué la identidad ordena estas pruebas
///
/// `laCitaDe` toma el **id de FICHA**, que para quien se dio de alta sola **ES
/// su uid de cuenta** y para una ficha que creó el entrenador **NO lo es**. La
/// regla de Firestore lo compara contra `request.auth.uid`, así que confundir
/// los dos no es un detalle de nombres: es la diferencia entre leer su cita y
/// no leer ninguna.
///
/// Por eso estas pruebas usan **valores visiblemente distintos** y
/// **pasar uno donde va el otro tiene que ROMPERLAS**. 4175 pruebas Dart y 410
/// de reglas estuvieron verdes sobre dos features muertas exactamente por usar
/// un solo valor. Se reutiliza `test/ayuda/dos_identidades.dart` de la 028 en
/// vez de montar otro doble.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';

import '../../ayuda/dos_identidades.dart';
import 'ayuda_presencial.dart';

CitaPresencial _unaCita(String ficha) => CitaPresencial(
      id: 'cita-de-$ficha',
      horaId: 'h-uno',
      nadadorId: ficha,
      centavosPagados: 9500000,
      lugar: 'Piscina publica donde entrena el equipo',
      yaSeTraslado: false,
    );

void main() {
  test('devuelve la cita de la ficha que se le pide', () async {
    final ella = laQueElInscribio('ana');
    final puerto = CitasDeMentira()
      ..citasPorFicha = {ella.ficha: _unaCita(ella.ficha)};

    final cita = await puerto.laCitaDe(ella.ficha);

    expect(cita, isNotNull);
    expect(cita!.nadadorId, ella.ficha);
  });

  test('NO devuelve nada si se le pasa el uid de la cuenta donde va la ficha',
      () async {
    // **Esta es la prueba que rompe si alguien confunde los dos.** Para una
    // ficha que él inscribió, la cuenta y la ficha valen cosas distintas, y una
    // capa que pase la cuenta donde va la ficha lee vacío. Con un solo valor
    // esto pasaría sin medir nada.
    final ella = laQueElInscribio('ana');
    expect(ella.cuenta, isNot(ella.ficha));

    final puerto = CitasDeMentira()
      ..citasPorFicha = {ella.ficha: _unaCita(ella.ficha)};

    expect(await puerto.laCitaDe(ella.cuenta), isNull);
  });

  test('para quien se dio de alta sola, la cuenta Y la ficha valen igual',
      () async {
    // Y la otra cara: aquí los dos coinciden, así que una prueba escrita solo
    // sobre este caso **no distingue nada**. Está para que se vea que el
    // acierto de arriba no es casualidad de la fixture.
    final ella = laQueSeDioDeAltaSola('camila');
    expect(ella.cuenta, ella.ficha);

    final puerto = CitasDeMentira()
      ..citasPorFicha = {ella.ficha: _unaCita(ella.ficha)};

    expect(await puerto.laCitaDe(ella.cuenta), isNotNull);
  });

  test('sin cita devuelve nada, y no inventa una', () async {
    final puerto = CitasDeMentira();
    expect(await puerto.laCitaDe(fichaDe('nadie')), isNull);
  });

  test('anota a quién se le pidió, para que se pueda afirmar la llamada',
      () async {
    final ella = laQueElInscribio('ana');
    final puerto = CitasDeMentira();
    await puerto.laCitaDe(ella.ficha);
    expect(puerto.loQueSePidio, contains('laCitaDe:${ella.ficha}'));
  });
}
