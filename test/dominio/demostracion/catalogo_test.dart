/// Tres estados, no dos.
///
/// **El defecto que este proyecto ya pagó cuatro veces** —`alVolverLaRed`,
/// `sinContestar`, `molestias_firestore`, la lista pendiente— tiene siempre la
/// misma forma: *algo que no se pudo leer se enseña como algo que está vacío*.
/// Aquí costaría que a una nadadora se le dijera «el mes de demostración no
/// está disponible para tu categoría» cuando la verdad es que no se pudo leer
/// el catálogo, y entonces no volvería.
///
/// Por eso el catálogo es un tipo sellado con tres casos y no una lista: el
/// compilador no deja pintar uno como el otro (FR-005, SC-008).
///
/// Y por eso `NoHaySuficientes` lleva **cuántas hay**: un aviso que no puede
/// decir si faltan dos o ninguna no sirve para que él sepa qué le falta.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/demostracion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

void main() {
  EstructuraDeDemostracion estructura(
    String id, {
    String componenteAcentuado = 'Base aerobia',
    Categoria categoria = Categoria.precompetitivo,
  }) => EstructuraDeDemostracion(
    id: id,
    categoria: categoria,
    componenteAcentuado: componenteAcentuado,
    faseAtr: categoria.usaAtr ? FaseAtr.acumulacion : null,
    titulo: 'Título $id',
    paraQueSirve: 'Para algo, $id.',
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '200 Libre',
    diasPorSemana: categoria.sesionesPorSemana,
    duracionSesionMinutos: 240,
    confirmadaPor: 'Sebastián Gallón',
    confirmadaEn: DateTime(2026, 12, 6),
    version: 1,
    vigente: true,
    versionMetodologia: '3.6.0',
  );

  List<EstructuraDeDemostracion> tres() => [
    estructura('e-1', componenteAcentuado: 'Técnica'),
    estructura('e-2', componenteAcentuado: 'Base aerobia'),
    estructura('e-3', componenteAcentuado: 'Ritmo'),
  ];

  group('los tres estados', () {
    test('tres vigentes dan HayTres', () {
      final catalogo = CatalogoDeDemostracion.desde(tres());

      expect(catalogo, isA<HayTres>());
      expect((catalogo as HayTres).estructuras, hasLength(3));
    });

    test('dos dan NoHaySuficientes, y dicen que son dos', () {
      final catalogo = CatalogoDeDemostracion.desde([
        estructura('e-1', componenteAcentuado: 'Técnica'),
        estructura('e-2', componenteAcentuado: 'Base aerobia'),
      ]);

      expect(catalogo, isA<NoHaySuficientes>());
      expect((catalogo as NoHaySuficientes).cuantasHay, 2);
    });

    test('ninguna da NoHaySuficientes con cero', () {
      final catalogo = CatalogoDeDemostracion.desde(const []);

      expect(catalogo, isA<NoHaySuficientes>());
      expect((catalogo as NoHaySuficientes).cuantasHay, 0);
    });

    test('un fallo de lectura da NoSePudoLeer', () {
      const catalogo = NoSePudoLeer('el servidor no contestó');

      expect(catalogo.porque, 'el servidor no contestó');
    });
  });

  group('no se puede confundir lo que no se leyó con lo que está vacío', () {
    test('NoSePudoLeer y NoHaySuficientes son tipos distintos', () {
      // **Esto es la feature, no un detalle.** Si los dos fueran «lista
      // vacía», la pantalla no tendría con qué distinguirlos.
      const noSeLeyo = NoSePudoLeer('se cayó la red');
      final noHay = CatalogoDeDemostracion.desde(const []);

      expect(noSeLeyo, isNot(isA<NoHaySuficientes>()));
      expect(noHay, isNot(isA<NoSePudoLeer>()));
    });

    test('ninguno de los dos ofrece nada', () {
      // Lo único que comparten: con ninguno de los dos se ofrece el mes.
      const noSeLeyo = NoSePudoLeer('se cayó la red');
      final noHay = CatalogoDeDemostracion.desde(const []);

      expect(noSeLeyo.seOfrece, isFalse);
      expect(noHay.seOfrece, isFalse);
    });

    test('y HayTres sí ofrece', () {
      // **El control.** Sin esto, `seOfrece` podría devolver siempre falso y
      // las dos pruebas de arriba pasarían igual.
      expect(CatalogoDeDemostracion.desde(tres()).seOfrece, isTrue);
    });
  });

  group('más de tres no se recorta en silencio', () {
    test('cuatro vigentes dan NoHaySuficientes con cuatro', () {
      // Elegir tres de cuatro sería el software decidiendo qué ofrece él.
      // La invariante real la hace cumplir el servidor, que rechaza la cuarta;
      // si alguna vez se viola, esto lo dice en lugar de disimularlo.
      final catalogo = CatalogoDeDemostracion.desde([
        ...tres(),
        estructura('e-4', componenteAcentuado: 'Fuerza'),
      ]);

      expect(catalogo, isA<NoHaySuficientes>());
      expect((catalogo as NoHaySuficientes).cuantasHay, 4);
      expect(catalogo.seOfrece, isFalse);
    });
  });

  group('lo que no está vigente no cuenta', () {
    test('tres, una de ellas retirada, no son tres', () {
      // Editar una estructura deja la anterior con `vigente: false` y no la
      // borra, porque un mes ya generado apunta a ella. Pero retirada no se
      // ofrece.
      final retirada = EstructuraDeDemostracion(
        id: 'e-vieja',
        categoria: Categoria.precompetitivo,
        componenteAcentuado: 'Ritmo',
        faseAtr: FaseAtr.acumulacion,
        titulo: 'La vieja',
        paraQueSirve: 'Ya no se ofrece.',
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: '200 Libre',
        diasPorSemana: 3,
        duracionSesionMinutos: 240,
        confirmadaPor: 'Sebastián Gallón',
        confirmadaEn: DateTime(2026, 11, 1),
        version: 1,
        vigente: false,
        versionMetodologia: '3.6.0',
      );

      final catalogo = CatalogoDeDemostracion.desde([
        estructura('e-1', componenteAcentuado: 'Técnica'),
        estructura('e-2', componenteAcentuado: 'Base aerobia'),
        retirada,
      ]);

      expect(catalogo, isA<NoHaySuficientes>());
      expect((catalogo as NoHaySuficientes).cuantasHay, 2);
    });
  });
}
