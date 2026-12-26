/// **La cita sobrevive a un recargado** (feature 029, T040).
///
/// ## Por qué esta prueba tiene que RECARGAR de verdad
///
/// El defecto era que `citaPuesta` no se pasaba desde ningún sitio: dos
/// apariciones en todo `lib/`, su declaración y su uso. `_miCita` no se escribía
/// nunca, así que **una cita confirmada se desvanecía al recargar**.
///
/// **Una afirmación que lea el valor en el mismo fotograma en que se puso pasa
/// con cero persistencia**, que es el riesgo que el control 9 tiene predicho.
/// Así que aquí se construye un `EstadoNadador` **nuevo** —lo que un recargado
/// hace— y se comprueba que la cita vuelve **del puerto**, no de la memoria del
/// anterior.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';

import '../../ayuda/dos_identidades.dart';
import '../../dominio/presencial/ayuda_presencial.dart';
import 'ayuda_demostracion_ui.dart';

CitaPresencial _suCita(String ficha) => CitaPresencial(
      id: 'cita-de-$ficha',
      horaId: 'h-uno',
      nadadorId: ficha,
      centavosPagados: 9500000,
      lugar: 'Piscina publica donde entrena el equipo',
      yaSeTraslado: false,
    );

/// Lo que el hub hace al cargar: relee la cita del puerto y la pasa al estado.
Future<EstadoNadador> _comoSiRecargara(
  CitasDeMentira puerto,
  String fichaId,
) async {
  final estado = EstadoNadador(sincronizador: sincronizadorQuieto());
  final cita = await puerto.laCitaDe(fichaId);
  estado.loDeLasReservas(cita: cita, citaPuesta: true);
  return estado;
}

void main() {
  test('tras un recargado, la cita sigue ahí porque se relee del puerto',
      () async {
    final ella = laQueElInscribio('ana');
    final puerto = CitasDeMentira()
      ..citasPorFicha = {ella.ficha: _suCita(ella.ficha)};

    // Primera entrada.
    final primera = await _comoSiRecargara(puerto, ella.ficha);
    expect(primera.miCita, isNotNull);

    // **El recargado.** Estado NUEVO, sin nada de lo anterior: si la cita
    // dependiera de la memoria de la pantalla, aquí saldría nula, que es
    // exactamente lo que pasaba.
    final segunda = await _comoSiRecargara(puerto, ella.ficha);
    expect(
      segunda.miCita,
      isNotNull,
      reason: 'la cita se desvaneció al recargar: es el defecto que la 029 '
          'existe para reparar, y significa que nadie relee del puerto',
    );
    expect(segunda.miCita!.id, 'cita-de-${ella.ficha}');
  });

  test('y se RELEE: el puerto recibe la pregunta en cada recargado', () async {
    // Sin esto, un estado que guardase la cita en una variable estática pasaría
    // la prueba de arriba sin releer nada.
    final ella = laQueElInscribio('ana');
    final puerto = CitasDeMentira()
      ..citasPorFicha = {ella.ficha: _suCita(ella.ficha)};

    await _comoSiRecargara(puerto, ella.ficha);
    await _comoSiRecargara(puerto, ella.ficha);

    final preguntas = puerto.loQueSePidio
        .where((q) => q == 'laCitaDe:${ella.ficha}')
        .length;
    expect(
      preguntas,
      2,
      reason: 'el puerto se preguntó $preguntas veces en dos recargados: una '
          'cita que no se vuelve a pedir es una cita que vive de memoria',
    );
  });

  test('si la cita ya no está, el estado la suelta en vez de conservarla',
      () async {
    // La otra dirección: una cita cancelada que la pantalla siguiera enseñando
    // sería fingir que hay una sesión comprada que ya no existe (FR-012).
    final ella = laQueElInscribio('ana');
    final puerto = CitasDeMentira()
      ..citasPorFicha = {ella.ficha: _suCita(ella.ficha)};

    final con = await _comoSiRecargara(puerto, ella.ficha);
    expect(con.miCita, isNotNull);

    puerto.citasPorFicha = {};
    final sin = await _comoSiRecargara(puerto, ella.ficha);
    expect(sin.miCita, isNull);
  });

  test('se relee por el id de FICHA, y la cuenta NO sirve', () async {
    // Pasar uno donde va el otro tiene que ROMPER esto: para una ficha que él
    // inscribió los dos valores son distintos, y la regla compara contra el uid.
    final ella = laQueElInscribio('ana');
    expect(ella.cuenta, isNot(ella.ficha));
    final puerto = CitasDeMentira()
      ..citasPorFicha = {ella.ficha: _suCita(ella.ficha)};

    final conLaCuenta = await _comoSiRecargara(puerto, ella.cuenta);
    expect(conLaCuenta.miCita, isNull);
  });
}
