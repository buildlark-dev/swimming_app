/// Lo que el servidor escribe, el cliente lo lee. **El contrato que no tenía dueño.**
///
/// ## Lo que pasó, y por qué ninguna prueba lo vio
///
/// Este proyecto guarda los enumerados de dos maneras, y las dos son correctas
/// en su sitio: `planAJson` escribe el **nombre visible** —`'Iniciación'`,
/// `'CI'`, `'Acumulación'`— y la octava operación del servidor escribe la
/// **clave** —`'iniciacion'`, `'combinado'`, `'acumulacion'`—, porque sus
/// tablas están escritas con claves y el cerrojo de deriva las compara contra
/// `Categoria.values.name`.
///
/// El lector del catálogo usaba `porNombre` sobre lo que el servidor escribe
/// con `name`. `'iniciacion'` no es `'iniciación'`, así que **toda estructura
/// confirmada volvía ilegible**: Iniciación, Tecnificación y Alto Rendimiento
/// por el acento y el espacio de la categoría, y las tres que usan ATR además
/// por la fase. El entrenador confirmaba una estructura y la pantalla le decía
/// «Una de las estructuras guardadas no se pudo reconstruir», con el
/// identificador de lo que él acababa de firmar.
///
/// Lo encontró el recorrido en el teléfono, no la suite, y la razón es
/// concreta y vale escribirla:
///
/// - el repositorio de Firestore **no puede correr** bajo `flutter test`, son
///   canales de plataforma, así que sus pruebas leen su código fuente;
/// - el doble de memoria guarda **objetos**, no documentos, así que un viaje
///   de ida y vuelta por JSON nunca ocurría;
/// - y el cerrojo de deriva compara las tablas del servidor con el dominio
///   **sin pasar un solo documento por el lector**.
///
/// Las tres piezas estaban probadas y la costura entre ellas no. Este archivo
/// es esa costura: construye el documento **exactamente como lo escribe
/// `confirmarEstructuraDe`** y lo pasa por el lector de verdad, para las cinco
/// categorías, las tres fases y los seis estilos.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/demostracion/estructura_guardada.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

import '../../dominio/demostracion/ayuda_demostracion.dart';

void main() {
  final servidor = File(
    'firebase/functions/src/demostracion.ts',
  ).readAsStringSync();

  /// El documento tal como lo escribe `confirmarEstructuraDe`, con las claves
  /// que escribe el cliente: `categoria.name`, `estilo.name`, `fase.name`.
  Map<String, dynamic> comoLoEscribeElServidor({
    required Categoria categoria,
    FaseAtr? faseAtr,
    Estilo estilo = Estilo.libre,
    int version = 1,
    bool vigente = true,
    String? versionAnterior,
  }) => <String, dynamic>{
    'categoria': categoria.name,
    'componenteAcentuado': 'Base aerobia',
    'faseAtr': faseAtr?.name,
    'titulo': 'Un mes de fondo',
    'paraQueSirve': 'Para aguantar más sin cansarte tanto al final.',
    'estiloObjetivo': estilo.name,
    'pruebaObjetivo': '200 Libre',
    'diasPorSemana': categoria.sesionesPorSemana,
    'duracionSesionMinutos': duracionQueAlcanza(categoria),
    // El servidor la escribe así: `new Date().toISOString()`.
    'confirmadaPor': 'Sebastián Gallón',
    'confirmadaEn': '2026-12-06T19:11:00.000Z',
    'version': version,
    'vigente': vigente,
    'versionAnterior': versionAnterior,
    'versionMetodologia': '3.6.0',
  };

  /// Lo que hace el repositorio de Firestore con una fecha.
  DateTime? fecha(Object? valor) {
    if (valor is DateTime) return valor;
    if (valor is String) return DateTime.tryParse(valor);
    return null;
  }

  group('EL CONTROL: el documento es el que el servidor escribe', () {
    test('todos sus campos están en `demostracion.ts`', () {
      // Sin esto, el archivo entero probaría un documento inventado que
      // coincide con el lector por construcción.
      final documento = comoLoEscribeElServidor(
        categoria: Categoria.precompetitivo,
        faseAtr: FaseAtr.acumulacion,
      );

      for (final campo in documento.keys) {
        expect(
          servidor,
          contains(campo),
          reason: '«$campo» no aparece en lo que el servidor escribe',
        );
      }
    });

    test('y las claves son las del enumerado, no los nombres visibles', () {
      // Esto es la causa del defecto, dicha con los dos valores en la mano.
      expect(Categoria.iniciacion.name, 'iniciacion');
      expect(Categoria.iniciacion.nombre, 'Iniciación');
      expect(
        Categoria.iniciacion.name,
        isNot(Categoria.iniciacion.nombre.toLowerCase()),
        reason: 'si alguna vez coincidieran, este archivo dejaría de medir',
      );

      // Y el servidor escribe la clave: sus tablas están escritas con ellas.
      expect(servidor, contains('iniciacion:'));
      expect(servidor, isNot(contains('Iniciación')));
    });
  });

  group('las cinco categorías se leen', () {
    for (final categoria in Categoria.values) {
      test(categoria.nombre, () {
        final leida = estructuraDeDemostracionDesdeJson(
          comoLoEscribeElServidor(
            categoria: categoria,
            // Obligatoria donde la categoría la usa, prohibida donde no.
            faseAtr: categoria.usaAtr ? FaseAtr.acumulacion : null,
          ),
          'e-1',
          categoriaPedida: categoria,
          fecha: fecha,
        );

        expect(
          leida,
          isNotNull,
          reason:
              '${categoria.nombre} volvía ilegible: el servidor escribe '
              '«${categoria.name}» y el lector buscaba «${categoria.nombre}»',
        );
        expect(leida!.categoria, categoria);
        expect(leida.diasPorSemana, categoria.sesionesPorSemana);
        expect(leida.confirmadaPor, 'Sebastián Gallón');
        expect(leida.vigente, isTrue);
      });
    }
  });

  group('las tres fases se leen', () {
    for (final fase in FaseAtr.values) {
      test(fase.nombre, () {
        final leida = estructuraDeDemostracionDesdeJson(
          comoLoEscribeElServidor(
            categoria: Categoria.competitivo,
            faseAtr: fase,
            // La realización sí asigna volumen a la velocidad; la acumulación
            // no, y la invariante de la estructura lo prohíbe. Con el acento
            // de siempre, las tres fases son coherentes.
          ),
          'e-1',
          fecha: fecha,
        );

        expect(leida, isNotNull, reason: '«${fase.name}» no se reconoció');
        expect(leida!.faseAtr, fase);
      });
    }

    test('y sin fase, donde no se usa, sigue siendo nula', () {
      final leida = estructuraDeDemostracionDesdeJson(
        comoLoEscribeElServidor(categoria: Categoria.iniciacion),
        'e-1',
        fecha: fecha,
      );

      expect(leida, isNotNull);
      expect(leida!.faseAtr, isNull);
    });
  });

  group('los seis estilos se leen', () {
    for (final estilo in Estilo.values) {
      test(estilo.name, () {
        // `combinado` es el que más duele: su nombre visible es «CI», así que
        // leerlo por nombre no encontraba nada.
        final leida = estructuraDeDemostracionDesdeJson(
          comoLoEscribeElServidor(
            categoria: Categoria.iniciacion,
            estilo: estilo,
          ),
          'e-1',
          fecha: fecha,
        );

        expect(leida, isNotNull, reason: '«${estilo.name}» no se reconoció');
        expect(leida!.estiloObjetivo, estilo);
      });
    }
  });

  group('y lo que de verdad no se puede leer, sigue sin leerse', () {
    test('una categoría que no existe', () {
      expect(
        estructuraDeDemostracionDesdeJson(
          {
            ...comoLoEscribeElServidor(categoria: Categoria.iniciacion),
            'categoria': 'maestros',
          },
          'e-1',
          fecha: fecha,
        ),
        isNull,
      );
    });

    test('una fase donde la categoría no la admite', () {
      // La invariante de la propia estructura, que el servidor también
      // comprueba antes de guardar (S5).
      expect(
        estructuraDeDemostracionDesdeJson(
          comoLoEscribeElServidor(
            categoria: Categoria.iniciacion,
            faseAtr: FaseAtr.acumulacion,
          ),
          'e-1',
          fecha: fecha,
        ),
        isNull,
      );
    });

    test('la de otra categoría cuando se pidió una', () {
      expect(
        estructuraDeDemostracionDesdeJson(
          comoLoEscribeElServidor(
            categoria: Categoria.competitivo,
            faseAtr: FaseAtr.acumulacion,
          ),
          'e-1',
          categoriaPedida: Categoria.iniciacion,
          fecha: fecha,
        ),
        isNull,
      );
    });

    test('y una fecha de firma ilegible', () {
      expect(
        estructuraDeDemostracionDesdeJson(
          {
            ...comoLoEscribeElServidor(categoria: Categoria.iniciacion),
            'confirmadaEn': 'el martes',
          },
          'e-1',
          fecha: fecha,
        ),
        isNull,
      );
    });
  });

  group('y un documento escrito a mano, con nombres visibles, también', () {
    test('se lee igual', () {
      // El respaldo: alguien que escriba una estructura desde la consola de
      // Firebase pondrá «Iniciación» y «Libre», que es lo que se ve en la app.
      final leida = estructuraDeDemostracionDesdeJson(
        {
          ...comoLoEscribeElServidor(categoria: Categoria.iniciacion),
          'categoria': 'Iniciación',
          'estiloObjetivo': 'Libre',
        },
        'e-1',
        fecha: fecha,
      );

      expect(leida, isNotNull);
      expect(leida!.categoria, Categoria.iniciacion);
      expect(leida.estiloObjetivo, Estilo.libre);
    });
  });
}
