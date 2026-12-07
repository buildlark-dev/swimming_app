/// Al reabrir, su mes de prueba trae consigo lo que ya anotó.
///
/// **Lo encontró el recorrido de la PWA (hallazgo 11), y se reprodujo.** Una
/// nadadora con mes de prueba marcó su sesión: la pantalla decía «La de hoy,
/// hecha · 1 de 12 · Al día del 7/12 a las 10:16». Al cerrar la pestaña y
/// volver a abrirla decía «Hoy te toca entrenar · **0 de 12** · todavía no has
/// anotado nada». El registro estaba en el servidor —«Al día» no mentía—; lo
/// que fallaba era leerlo.
///
/// El arranque pedía los registros **del plan del entrenador** y de ninguno
/// más. Quien no tiene entrenador abría siempre con la lista vacía.
///
/// Es la cuarta vez que la feature 013 da esta misma forma: añadió un segundo
/// origen de plan —el mes de prueba— y un camino que solo conocía el primero se
/// quedó atrás. `Ajustes` le decía que no tenía plan, nadie le escribía la
/// categoría, la puerta solo miraba el consentimiento, y el arranque solo
/// miraba al entrenador.
///
/// Lo que esto fija es la parte que se puede fijar sin red: **recibir
/// registros leídos no pisa lo que ella acaba de hacer**. Llegan después de que
/// la pantalla esté viva, así que lo de memoria puede ser más nuevo.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';
import 'package:natacion_app/dominio/sincronizacion/despertador.dart';
import 'package:natacion_app/dominio/sincronizacion/bandeja_salida.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';

import '../../dominio/sincronizacion/dobles_de_sincronizacion.dart';
import 'ayuda_demostracion_ui.dart';

void main() {
  final hoy = DateTime(2026, 12, 7);

  RegistroDeSesion registro({
    required String sesionId,
    required bool realizada,
    int? rpePercibido,
  }) => RegistroDeSesion(
    nadadorId: 'n-ana',
    planId: 'n-ana',
    sesionId: sesionId,
    versionDePlan: '3.6.0',
    realizada: realizada,
    rpePercibido: rpePercibido,
    registradoEn: hoy,
  );

  Sincronizador quieto() => Sincronizador(
    registros: RegistrosDeMentiraLocales(),
    bandeja: BandejaDeMentira(),
    red: RedDeMentira(),
    transporte: TransporteMudo(),
    despertador: const DespertadorQuieto(),
  );

  EstadoNadador recienAbierta() =>
      EstadoNadador(sincronizador: quieto())..abrirComo(ella);

  group('lo que el servidor tenía aparece', () {
    test('una lista vacía se llena con lo leído', () {
      // **La prueba por la que existe este archivo.** Esto es exactamente el
      // estado con el que abría: sin un solo registro.
      final estado = recienAbierta();
      expect(estado.registros, isEmpty);

      estado.anadirRegistrosLeidos([
        registro(sesionId: 's-001', realizada: true, rpePercibido: 4),
      ]);

      expect(estado.registros, hasLength(1));
      expect(estado.registros.single.realizada, isTrue);
      expect(estado.registros.single.rpePercibido, 4);
    });

    test('y avisa, para que la pantalla se entere', () {
      // Sin esto el dato estaría y el contador seguiría diciendo cero hasta
      // que algo más repintara.
      final estado = recienAbierta();
      var avisos = 0;
      estado.addListener(() => avisos++);

      estado.anadirRegistrosLeidos([
        registro(sesionId: 's-001', realizada: true),
      ]);

      expect(avisos, greaterThan(0));
    });
  });

  group('y no pisa lo que ella acaba de hacer', () {
    test('lo de memoria gana sobre lo leído de la misma sesión', () {
      // Llega después de que la pantalla esté viva: si ella marcó mientras la
      // consulta volaba, lo del servidor es lo viejo. Sustituirlo le borraría
      // delante lo que acaba de anotar.
      final estado = recienAbierta()
        ..anadirRegistrosLeidos([
          registro(sesionId: 's-001', realizada: true, rpePercibido: 9),
        ]);

      final suyo = estado.registros.single;

      estado.anadirRegistrosLeidos([
        registro(sesionId: 's-001', realizada: false, rpePercibido: 1),
      ]);

      expect(estado.registros, hasLength(1), reason: 'no se duplica');
      expect(estado.registros.single.rpePercibido, suyo.rpePercibido);
      expect(estado.registros.single.realizada, isTrue);
    });

    test('CONTROL: y una sesión distinta sí se añade', () {
      // Sin esto, «lo de memoria gana» se podría haber conseguido ignorando
      // todo lo leído, que es el defecto de partida otra vez.
      final estado = recienAbierta()
        ..anadirRegistrosLeidos([registro(sesionId: 's-001', realizada: true)]);

      estado.anadirRegistrosLeidos([
        registro(sesionId: 's-002', realizada: true),
      ]);

      expect(estado.registros, hasLength(2));
    });

    test('CONTROL: una lista vacía no toca nada ni avisa', () {
      // Quien no tiene nada que traer no debe repintar la pantalla de la
      // nadadora en cada apertura.
      final estado = recienAbierta()
        ..anadirRegistrosLeidos([registro(sesionId: 's-001', realizada: true)]);

      var avisos = 0;
      estado.addListener(() => avisos++);

      estado.anadirRegistrosLeidos(const []);

      expect(estado.registros, hasLength(1));
      expect(avisos, 0);
    });
  });
}
