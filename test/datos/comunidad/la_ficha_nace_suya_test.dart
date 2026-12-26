/// **La ficha nace suya**, leído en su fuente (feature 028, T014).
///
/// `cloud_firestore` necesita canales de plataforma, así que esto no se ejecuta
/// bajo `flutter test`: lo que corre contra el emulador son las pruebas de
/// reglas, en JavaScript. Es el mismo recurso que
/// `las_fechas_del_servidor_se_normalizan_test.dart`, y el precedente del
/// proyecto para un adaptador.
///
/// Lo que vigila es la otra mitad de la reparación. La regla ya permite que una
/// ficha nazca con su comunidad (`reglas_ficha_propia.test.js` lo ejercita por
/// el camino de un cliente); esto comprueba que **la app de verdad la escribe**,
/// porque una regla que permite algo que nadie hace no arregla nada —y ese es
/// exactamente el defecto que el recorrido del 2026-12-24 encontró dos veces—.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/comunidad/invitacion.dart';

void main() {
  const rutaAdaptador = 'lib/datos/firestore/invitaciones_firestore.dart';
  const rutaLista = 'lib/datos/firestore/mis_nadadores.dart';

  late String fuente;
  late String fuenteLista;

  setUpAll(() {
    fuente = File(rutaAdaptador).readAsStringSync();
    fuenteLista = File(rutaLista).readAsStringSync();
  });

  test('la prueba no pasa por vacía', () {
    expect(fuente.length, greaterThan(1000));
    expect(fuenteLista.length, greaterThan(500));
  });

  test('crear una ficha escribe la comunidad en el mismo acto', () {
    expect(fuente.contains('crearFicha'), isTrue);
    expect(
      fuente.contains("'comunidadId': cuentaDelEntrenador"),
      isTrue,
      reason: 'la ficha tiene que nacer con su comunidad: sin este campo, su '
          'lista no la ve, porque filtra justo por él',
    );
  });

  test('y el campo que escribe es el mismo por el que su lista pregunta', () {
    // El defecto de la 021 apareció cuando dos capas no se pusieron de acuerdo
    // en el nombre de un campo. Aquí se comprueba que coinciden.
    expect(fuente.contains('comunidadId'), isTrue);
    expect(fuenteLista.contains("where('comunidadId'"), isTrue);
  });

  test('la comunidad NO viaja como argumento', () {
    // Poder mandarla sería poder inscribir en el grupo de otro entrenador. La
    // saca de quién es él, y la regla comprueba que sea la suya.
    expect(
      fuente.contains('required String nombre'),
      isTrue,
      reason: 'crearFicha solo recibe el nombre',
    );
    expect(
      fuente.contains('required String comunidadId'),
      isFalse,
      reason: 'la comunidad no puede ser un argumento de crearFicha',
    );
  });

  test('el id que devuelve es de ficha, y el adaptador no lo confunde', () {
    // Una ficha que él crea existe antes que cualquier cuenta, así que su id no
    // puede ser el uid de nadie. El adaptador lo pide a Firestore con `.doc()`
    // sin argumento, que es justo lo que garantiza que no sea un uid.
    expect(fuente.contains("collection('nadadores').doc()"), isTrue);
    expect(fuente.contains('cuentaDelEntrenador'), isTrue);
  });

  test('una invitación solo sigue viva mientras su ventana no ha pasado', () {
    // Se compara con ahora; nunca se mira solo si el campo está. Mismo molde
    // que `Suscripcion.estaActiva(ahora)`.
    final emitida = DateTime(2026, 12, 25);
    final invitacion = Invitacion(
      fichaId: 'ficha-ana',
      origen: OrigenDelIngreso.invitacion,
      estado: EstadoDelIngreso.esperando,
      emitidaEn: emitida,
      caducaEn: emitida.add(const Duration(days: 30)),
    );

    expect(invitacion.sigueViva(emitida.add(const Duration(days: 29))), isTrue);
    expect(invitacion.caducoYa(emitida.add(const Duration(days: 29))), isFalse);

    // El reloj se mueve: no se espera.
    expect(invitacion.sigueViva(emitida.add(const Duration(days: 31))), isFalse);
    expect(invitacion.caducoYa(emitida.add(const Duration(days: 31))), isTrue);
  });

  test('y una ya cerrada no revive aunque su ventana siga abierta', () {
    final emitida = DateTime(2026, 12, 25);
    final retirada = Invitacion(
      fichaId: 'ficha-ana',
      origen: OrigenDelIngreso.invitacion,
      estado: EstadoDelIngreso.retirada,
      emitidaEn: emitida,
      caducaEn: emitida.add(const Duration(days: 30)),
    );

    expect(retirada.sigueViva(emitida.add(const Duration(days: 1))), isFalse);
    expect(retirada.estado.cierraLaInvitacion, isTrue);
  });

  test('origen ausente significa solicitud, así que nada hay que migrar', () {
    expect(
      OrigenDelIngreso.deLoQueHaya(null),
      OrigenDelIngreso.solicitud,
      reason: 'los documentos escritos antes de esta feature no llevan el campo '
          'y no por eso se quedan sin significado',
    );
    expect(
      OrigenDelIngreso.deLoQueHaya('invitacion'),
      OrigenDelIngreso.invitacion,
    );
    expect(
      OrigenDelIngreso.deLoQueHaya('solicitud'),
      OrigenDelIngreso.solicitud,
    );
  });
}
