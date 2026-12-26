/// **El orden de las puertas al invitar** (feature 028, T030).
///
/// Dart puro: lo que decide quién puede qué vive en las reglas y en el
/// servidor. Lo que se prueba aquí es **el orden en que se pregunta**, que es
/// lo que hace que los mensajes no mientan.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/comunidad/invitar_a_una_nadadora.dart';

import '../../ayuda/dos_identidades.dart';

void main() {
  final ella = laQueElInscribio('ana');
  const suComunidad = 'e-uno';

  NoSePuedeInvitar? porQue({
    String? fichaId,
    String? comunidadDeLaFicha,
    bool esLaDelEntrenador = false,
    String? correo,
  }) => porQueNoSePuedeInvitar(
    fichaId: fichaId ?? ella.ficha,
    comunidadDeLaFicha: comunidadDeLaFicha,
    comunidadDelEntrenador: suComunidad,
    esLaFichaDelEntrenador: esLaDelEntrenador,
    correo: correo,
  );

  group('cuándo sí se puede', () {
    test('una ficha suya, recién creada, sin comunidad todavía', () {
      expect(porQue(comunidadDeLaFicha: null), isNull);
    });

    test('una ficha que ya lleva SU comunidad', () {
      // Es el caso de la FR-013 reparada: él la crea y ya es suya.
      expect(porQue(comunidadDeLaFicha: suComunidad), isNull);
    });

    test('con un correo que al menos tiene forma de correo', () {
      expect(porQue(correo: 'ana@ejemplo.com'), isNull);
    });
  });

  group('cuándo no, y cada negativa dice qué pasó de verdad', () {
    test('sin ficha: no hay a quién apuntar', () {
      expect(porQue(fichaId: ''), NoSePuedeInvitar.sinFicha);
    });

    test('ya es de otra comunidad: se le dice a ÉL, al invitar', () {
      // FR-012. Que lo descubra ella al aceptar sería mandarle el problema a
      // quien no puede resolverlo.
      expect(
        porQue(comunidadDeLaFicha: 'e-otro'),
        NoSePuedeInvitar.yaEsDeOtraComunidad,
      );
    });

    test(
      'el entrenador no se invita a sí mismo, y la negativa es EXPLÍCITA',
      () {
        // Su cuenta lleva `nadadorId: null` desde la 004, así que no hay ficha
        // que invitar. Un `not-found` casual diría otra cosa.
        expect(
          porQue(esLaDelEntrenador: true),
          NoSePuedeInvitar.esElEntrenador,
        );
      },
    );

    test('un correo que no sirve', () {
      expect(
        porQue(correo: 'ana-arroba-nada'),
        NoSePuedeInvitar.correoQueNoSirve,
      );
    });
  });

  group('el orden importa, y por eso se prueba', () {
    test('sin ficha gana sobre todo lo demás', () {
      // Si hubiera otro orden, a él le dirían «ya es de otra comunidad» de algo
      // que ni siquiera existe.
      expect(
        porQue(
          fichaId: '',
          comunidadDeLaFicha: 'e-otro',
          correo: 'esto-no-sirve',
        ),
        NoSePuedeInvitar.sinFicha,
      );
    });

    test('ya es de otra comunidad gana sobre un correo malo', () {
      // Arreglar el correo no arreglaría nada: el problema es otro.
      expect(
        porQue(comunidadDeLaFicha: 'e-otro', correo: 'esto-no-sirve'),
        NoSePuedeInvitar.yaEsDeOtraComunidad,
      );
    });
  });

  group('qué parece un correo y qué no', () {
    test('los que pasan', () {
      expect(pareceUnCorreo('ana@ejemplo.com'), isTrue);
      expect(pareceUnCorreo('  ana.restrepo@udea.edu.co  '), isTrue);
    });

    test('los que no, cada uno por su razón', () {
      expect(pareceUnCorreo(''), isFalse);
      expect(pareceUnCorreo('ana'), isFalse);
      expect(pareceUnCorreo('@ejemplo.com'), isFalse, reason: 'sin nada antes');
      expect(pareceUnCorreo('ana@ejemplo'), isFalse, reason: 'sin punto');
      expect(
        pareceUnCorreo('ana@@ejemplo.com'),
        isFalse,
        reason: 'dos arrobas',
      );
      expect(
        pareceUnCorreo('ana @ejemplo.com'),
        isFalse,
        reason: 'con espacio',
      );
      expect(pareceUnCorreo('ana@.com'), isFalse);
      expect(pareceUnCorreo('ana@ejemplo.'), isFalse);
    });
  });

  group('lo que falta nunca se colapsa', () {
    test('las dos pueden faltar a la vez', () {
      const las2 = LoQueFalta(laAceptacion: true, elConsentimiento: true);
      expect(las2.faltaAlgo, isTrue);
      expect(las2.laAceptacion, isTrue);
      expect(las2.elConsentimiento, isTrue);
    });

    test('y cuando no falta ninguna, no falta nada', () {
      const ninguna = LoQueFalta(laAceptacion: false, elConsentimiento: false);
      expect(ninguna.faltaAlgo, isFalse);
    });
  });

  group('lo tecleado', () {
    test('un código bien tecleado no falla por la forma', () {
      expect(loQueFallaEnLoTecleado('BCDF-GHJK-MN'), isNull);
    });

    test('lo que no tiene forma de código SÍ es un error de tecleo', () {
      expect(
        loQueFallaEnLoTecleado('hola'),
        ElCanjeNoProspero.noTieneFormaDeCodigo,
      );
    });

    test('y eso es distinto de caducar, que no es culpa de nadie', () {
      // FR-010c: nunca la misma respuesta para las dos.
      expect(loQueFallaEnLoTecleado('hola'), isNot(ElCanjeNoProspero.caduco));
    });
  });

  test('los dos identificadores valen cosas distintas', () {
    // FR-020, otra vez, porque es la línea que sostiene el resto.
    expect(ella.ficha, isNot(ella.cuenta));
  });
}
