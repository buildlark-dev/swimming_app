/// El catálogo de una categoría: **tres estados, no dos**.
///
/// Un tipo sellado y no una lista, a propósito. El defecto que este proyecto ya
/// pagó cuatro veces —`alVolverLaRed`, `sinContestar`, `molestias_firestore`,
/// la lista pendiente— es siempre el mismo: *una lista que no se pudo leer no
/// es una lista vacía*. Aquí el precio sería decirle a una nadadora que el mes
/// de demostración no está disponible para su categoría cuando la verdad es que
/// no se pudo leer el catálogo (FR-005, SC-008).
///
/// Con un sellado de tres casos, el compilador no deja pintar uno como el otro.
library;

import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

// `estructurasQueHacenFalta` ya no se declara aquí: es un límite del nivel
// gratuito y vive en la fuente única de verdad de la 020
// (`lib/dominio/suscripcion/niveles.dart`), de donde este archivo la importa.
// Declararla aquí otra vez devolvería la segunda casa que la 020 cerró.

sealed class CatalogoDeDemostracion {
  const CatalogoDeDemostracion();

  /// Clasifica las estructuras de **una** categoría.
  ///
  /// Solo cuentan las vigentes: editar una deja la anterior con
  /// `vigente: false` —no se borra, porque un mes ya generado apunta a ella—,
  /// pero retirada no se ofrece.
  factory CatalogoDeDemostracion.desde(
    List<EstructuraDeDemostracion> estructuras,
  ) {
    final vigentes = estructuras.where((e) => e.vigente).toList();

    // **Más de tres no se recorta.** Elegir tres de cuatro sería el software
    // decidiendo qué ofrece él. Que no pase es invariante del servidor, que
    // rechaza la cuarta; si alguna vez se viola, esto lo dice con el número
    // real en lugar de disimularlo.
    if (vigentes.length != estructurasQueHacenFalta) {
      return NoHaySuficientes(vigentes);
    }

    return HayTres(vigentes);
  }

  /// Si con este catálogo se le ofrece el mes.
  ///
  /// Lo único que `NoHaySuficientes` y `NoSePudoLeer` comparten. Todo lo demás
  /// —qué se le dice y qué puede hacer— es distinto, y por eso son dos tipos.
  bool get seOfrece => this is HayTres;
}

/// Exactamente tres vigentes. El único estado en que se ofrece el mes.
class HayTres extends CatalogoDeDemostracion {
  const HayTres(this.estructuras);

  final List<EstructuraDeDemostracion> estructuras;
}

/// Menos de tres, o más. En ninguno de los dos casos se ofrece (FR-003).
///
/// Lleva **cuántas hay** porque un aviso que no puede decir si faltan dos o
/// ninguna no le sirve a él para saber qué le falta por confirmar (FR-004).
class NoHaySuficientes extends CatalogoDeDemostracion {
  const NoHaySuficientes(this.vigentes);

  /// Las que sí hay.
  ///
  /// **Lleva las estructuras y no solo el número**, y la razón salió al montar
  /// su pantalla: con dos confirmadas y solo un «faltan 1», él no puede ver
  /// cuáles son las dos ni editarlas, que es justo lo que tiene que hacer para
  /// llegar a tres. El número sigue estando, derivado de la lista, para que no
  /// haya dos fuentes de verdad sobre lo mismo.
  final List<EstructuraDeDemostracion> vigentes;

  int get cuantasHay => vigentes.length;

  int get cuantasFaltan {
    final faltan = estructurasQueHacenFalta - cuantasHay;
    return faltan > 0 ? faltan : 0;
  }

  /// Si hay más de las que caben, que es un estado que no debería existir.
  bool get sobran => cuantasHay > estructurasQueHacenFalta;
}

/// **No se pudo leer. No es un catálogo vacío** (FR-005).
///
/// Es su propio tipo precisamente para que no se pueda confundir con
/// [NoHaySuficientes]. Lleva el motivo para poder decirle algo cierto a quien
/// esté mirando.
class NoSePudoLeer extends CatalogoDeDemostracion {
  const NoSePudoLeer(this.porque);

  final String porque;
}
