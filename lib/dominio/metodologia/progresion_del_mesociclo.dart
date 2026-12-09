/// Cómo progresan las semanas de un mesociclo. **Una regla por fase.**
///
/// ## De dónde sale, porque no sale de la literatura
///
/// La metodología escrita no dice esto en ninguna parte: tiene los envolventes
/// por fase (sección 12), el reparto técnico 50/30/20, la regla del taper
/// (sección 250) y las duraciones de bloque de Issurin, y ahí se acaba.
///
/// La regla se leyó del `Macrociclo - Precompetitivo Agosto.xlsx` del
/// entrenador, donde llevaba catorce semanas aplicada sin estar escrita como
/// regla, se le enseñó, y él la dictó el 2026-12-07. Es el principio I
/// funcionando: su metodología es la norma, y lo que solo estaba practicado
/// quedó escrito.
///
/// | Fase | Volumen | Techo |
/// |---|---|---|
/// | Acumulación | sube, con una semana que recorta | sube |
/// | Transformación | se mantiene | se mantiene |
/// | Realización | baja (el taper) | se mantiene |
///
/// Acumular, sostener, afinar. **No son tres ajustes de una curva**: son tres
/// reglas, que es lo que los tres nombres han querido decir siempre.
///
/// ## Lo que parece un fallo y no lo es
///
/// **La semana que recorta en Acumulación es la más dura del mesociclo, no la
/// más blanda.** Baja un 5% de volumen y es la única que llega a A3. Sus
/// cuatro semanas de agosto: 1900 · 2000 · 2100 · 2000, con A1-A2, A2, A2 y
/// A2 más un toque de A3 en una sola sesión de la cuarta.
///
/// Quien lea «la semana que recorta» y la ablande estará deshaciendo la regla.
/// Se recorta el trabajo acumulativo **para poder meter un estímulo más
/// intenso** sin sumarlo encima del anterior.
///
/// ## Una celda que no cuadra, y está anotada a propósito
///
/// Su regla para Transformación es que el volumen se mantiene. Su propia
/// Transformación corre 2100 · 2200 · 2200 · **2000** · 2200. Se construye la
/// regla que dictó —la dictó después de mirar ese macrociclo— y la discrepancia
/// queda escrita para que quien lea los dos no piense que uno está mal.
library;

import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

/// Cómo se mueve el volumen a lo largo del mesociclo.
enum ComoSeMueveElVolumen { sube, seMantiene, baja }

/// La regla de una fase.
class ProgresionDelMesociclo {
  const ProgresionDelMesociclo({
    required this.fase,
    required this.volumen,
    required this.elTechoSube,
    required this.escalon,
    this.cadaCuantasBaja,
    this.admiteBajarDelRango = false,
  });

  final FaseAtr fase;
  final ComoSeMueveElVolumen volumen;

  /// Si la banda más dura que la semana admite sube a lo largo del mesociclo.
  final bool elTechoSube;

  /// Porcentaje **de la semana anterior**, no del rango. Que sea compuesto es
  /// lo que hace que 1900 · 2000 · 2100 salgan como sus números salen.
  final int escalon;

  /// Cada cuántas semanas recorta. **Es un periodo, no una posición**: por eso
  /// un mesociclo de cinco semanas vuelve a subir en la quinta en lugar de
  /// tratar la caída como «la última». Nulo donde no hay semana que recorte.
  final int? cadaCuantasBaja;

  /// Si el volumen puede bajar del rango de la categoría. Solo el taper, y la
  /// sección 250 lo dice con esas palabras.
  final bool admiteBajarDelRango;

  /// El factor que multiplica al volumen base en [semana], contando desde 1.
  double factorDeVolumen(int semana) {
    if (volumen == ComoSeMueveElVolumen.seMantiene) return 1;

    final paso = escalon / 100;

    if (volumen == ComoSeMueveElVolumen.baja) {
      // El taper: cada semana por debajo de la anterior, sin recortes ni
      // rebotes. La primera semana de la fase ya parte del nivel de trabajo.
      return _potencia(1 - paso, semana - 1);
    }

    // Sube con una semana que recorta cada `cadaCuantasBaja`.
    final ciclo = cadaCuantasBaja ?? semana;
    var factor = 1.0;
    for (var s = 2; s <= semana; s++) {
      factor *= (s % ciclo == 0) ? (1 - paso) : (1 + paso);
    }
    return factor;
  }

  static double _potencia(double base, int veces) {
    var resultado = 1.0;
    for (var i = 0; i < veces; i++) {
      resultado *= base;
    }
    return resultado;
  }
}

/// La progresión de una fase. **Total sobre el enum**: una fase sin la suya no
/// compila, y eso es deliberado. Un respaldo en tiempo de ejecución le daría a
/// la fase olvidada la regla de Acumulación sin que nadie se enterara.
ProgresionDelMesociclo progresionDe(FaseAtr fase) => switch (fase) {
  FaseAtr.acumulacion => const ProgresionDelMesociclo(
    fase: FaseAtr.acumulacion,
    volumen: ComoSeMueveElVolumen.sube,
    elTechoSube: true,
    escalon: 5,
    cadaCuantasBaja: 4,
  ),
  FaseAtr.transformacion => const ProgresionDelMesociclo(
    fase: FaseAtr.transformacion,
    volumen: ComoSeMueveElVolumen.seMantiene,
    elTechoSube: false,
    escalon: 5,
  ),
  FaseAtr.realizacion => const ProgresionDelMesociclo(
    fase: FaseAtr.realizacion,
    volumen: ComoSeMueveElVolumen.baja,
    elTechoSube: false,
    escalon: 5,
    admiteBajarDelRango: true,
  ),
};
