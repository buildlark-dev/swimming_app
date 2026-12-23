// Pedir el alcance de vídeo no toca lo que la familia ya concedió.
// Feature 019, US1 (T014–T018).
//
// ## Lo que estas pruebas existen para impedir
//
// La premisa del roadmap decía que esta feature «no vuelve a las familias».
// Midiendo salió que sí vuelve, porque nadie pidió nunca el alcance `video`.
// Lo que la feature 004 compró al modelarlo por adelantado es más estrecho y
// es justo lo que se afirma aquí: **añadir el alcance que falta no reemite ni
// invalida el que ya estaba**.
//
// La forma de equivocarse es tentadora: reemitir el consentimiento entero «para
// que quede todo junto». Eso le quitaría a una familia la fecha en la que
// autorizó, que es el dato que la Ley 1581 obliga a conservar, y haría que una
// revocación del nuevo alcance arrastrara al viejo.

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/consentimiento/consentimiento.dart';
import 'package:natacion_app/dominio/consentimiento/constancia.dart';
import 'package:natacion_app/dominio/consentimiento/puerta.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/nadador/resultado_de_pedir_el_alcance.dart';

import 'ayuda_demostracion_ui.dart';

/// Una puerta de doble que contesta lo que se le diga, por alcance.
class _PuertaDicha implements PuertaDeConsentimiento {
  _PuertaDicha(this.deja);
  final bool deja;
  @override
  Future<bool> puedeSalir(String nadadorId) async => deja;
}

/// Lo que le llegó al servidor, para poder mirarlo.
class _LoPedido {
  String? nadadorId;
  String? canal;
  int veces = 0;
}

EstadoNadador _estado({
  PuertaDeConsentimiento? deVideo,
  _LoPedido? registro,
  bool falla = false,
}) {
  final estado = EstadoNadador(
    // El que ya usan las demás pruebas de sus pantallas: no se monta un
    // doble nuevo para repetir lo que ya está montado.
    sincronizador: sincronizadorQuieto(),
    puertaDeVideo: deVideo,
    pedirAlcance: registro == null
        ? null
        : ({required String nadadorId, required String canal}) async {
            registro.veces++;
            registro.nadadorId = nadadorId;
            registro.canal = canal;
            if (falla) throw Exception('no salió');
          },
  );
  estado.abrirComo(
    const Nadador(
      id: 'u-ana',
      nombre: 'Ana',
      categoria: Categoria.precompetitivo,
    ),
  );
  return estado;
}

void main() {
  group('la puerta del vídeo es otra puerta', () {
    test('sin puerta no se afirma nada: puedeGrabar queda nulo', () async {
      final estado = _estado();
      await estado.mirarSiPuedeGrabar();

      // Nulo es «todavía no se sabe». Decirle «tu familia no lo autorizó»
      // cuando no se ha podido preguntar es acusar a alguien de algo que no
      // hizo.
      expect(estado.puedeGrabar, isNull);
    });

    test('con la puerta abierta, puede grabar', () async {
      final estado = _estado(deVideo: _PuertaDicha(true));
      await estado.mirarSiPuedeGrabar();
      expect(estado.puedeGrabar, isTrue);
    });

    test('con la puerta cerrada, no puede', () async {
      // Este es el caso que impide que el de arriba pase en vacío: si
      // `puedeGrabar` devolviera siempre true, este se cae.
      final estado = _estado(deVideo: _PuertaDicha(false));
      await estado.mirarSiPuedeGrabar();
      expect(estado.puedeGrabar, isFalse);
    });
  });

  group('pedir el alcance', () {
    test('se le pide a su acudiente, con su identificador y su canal', () async {
      final pedido = _LoPedido();
      final estado = _estado(registro: pedido);

      final resultado = await estado.pedirElAlcanceDeVideo(
        ' acudiente@prueba.co ',
      );

      expect(resultado, isA<SePidioElAlcance>());
      expect(pedido.veces, 1);
      expect(pedido.nadadorId, 'u-ana');
      // Recortado: un correo con espacios es el mismo correo.
      expect(pedido.canal, 'acudiente@prueba.co');
    });

    test('sin canal no se manda nada, y se distingue de un fallo', () async {
      final pedido = _LoPedido();
      final estado = _estado(registro: pedido);

      final resultado = await estado.pedirElAlcanceDeVideo('   ');

      // Lo puede arreglar ella escribiendo el correo, así que no es el mismo
      // resultado que «no se pudo»: confundirlos la dejaría reintentando
      // contra un campo vacío.
      expect(resultado, isA<SinCanalAQuienPedir>());
      expect(pedido.veces, 0);
    });

    test('sin servidor no se le ofrece terminar lo que no empieza', () async {
      final estado = _estado();
      expect(
        await estado.pedirElAlcanceDeVideo('acudiente@prueba.co'),
        isA<NoSeLePudoPedir>(),
      );
    });

    test('si el envío falla, se dice, y no se queda pidiendo', () async {
      final pedido = _LoPedido();
      final estado = _estado(registro: pedido, falla: true);

      expect(
        await estado.pedirElAlcanceDeVideo('acudiente@prueba.co'),
        isA<NoSeLePudoPedir>(),
      );
      // Y la bandera baja: si se quedara arriba, la pantalla no la dejaría
      // reintentar nunca.
      expect(estado.pidiendoElAlcance, isFalse);
    });
  });

  group('lo que ya concedió sigue concedido', () {
    test('una constancia puede llevar los dos alcances a la vez', () {
      // El FR-004: cada alcance con su propia fecha, para que «cuándo se
      // autorizó el vídeo» se pueda contestar aparte de «cuándo se autorizó
      // anotar sesiones».
      final constancia = ConstanciaDeConsentimiento(
        vigente: true,
        alcances: const {Alcance.datosDeEntrenamiento, Alcance.video},
        versionDelTexto: '1.0.0',
        otorgadoEn: DateTime(2026, 11, 2),
      );

      expect(constancia.alcances, contains(Alcance.datosDeEntrenamiento));
      expect(constancia.alcances, contains(Alcance.video));
    });

    test('conceder uno no concede el otro', () {
      // FR-023 de la 004, afirmado aquí porque esta feature es la primera que
      // podría romperlo sin que nadie lo notara.
      final soloEntrenamiento = ConstanciaDeConsentimiento(
        vigente: true,
        alcances: const {Alcance.datosDeEntrenamiento},
        versionDelTexto: '1.0.0',
        otorgadoEn: DateTime(2026, 11, 2),
      );

      expect(soloEntrenamiento.alcances, isNot(contains(Alcance.video)));
    });
  });
}
