/// Qué tiene que sumar **esta semana**.
///
/// **Es la unidad que faltaba, y su ausencia es la feature entera.** Hasta la
/// 014 el motor conocía dos: el reparto de la fase y la sesión. Aplicaba el
/// primero dentro de la segunda —`Presupuesto.zonasDeSesion` lo decía por
/// escrito: «para poder repartir cada sesión con la misma distribución»— y de
/// ahí salían las dos cosas que el entrenador encontró en la PWA: todas las
/// sesiones de la semana idénticas, y una sesión de «técnica a muy baja
/// intensidad» con series a Máx.
///
/// El reparto de una fase es del **mesociclo**. Una semana recibe un objetivo
/// según dónde cae dentro de él; una sesión recibe un papel dentro de su
/// semana. Tres unidades donde había una.
///
/// Pura y total: ni reloj, ni azar, ni red. Mismo objetivo para los mismos
/// argumentos, siempre.
library;

import 'package:natacion_app/dominio/generacion/reparto.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/metodologia/progresion_del_mesociclo.dart';

/// Lo que sale de fijar el objetivo de una semana.
sealed class ResultadoDelObjetivo {
  const ResultadoDelObjetivo();
}

class ObjetivoListo extends ResultadoDelObjetivo {
  const ObjetivoListo(this.objetivo);

  final ObjetivoDelMicrociclo objetivo;
}

class NoSePudoFijarElObjetivo extends ResultadoDelObjetivo {
  const NoSePudoFijarElObjetivo(this.impedimento);

  final Impedimento impedimento;
}

/// El objetivo de una semana: cuánto volumen y hasta qué banda.
class ObjetivoDelMicrociclo {
  const ObjetivoDelMicrociclo({
    required this.semana,
    required this.deCuantas,
    required this.volumenPorSesion,
    required this.porcentajesPorZona,
    required this.techo,
  });

  /// Posición en su mesociclo, contando desde 1. **Uno de uno** cuando el
  /// microciclo va suelto: no pertenece a ningún mesociclo, así que es él solo.
  final int semana;
  final int deCuantas;

  final int volumenPorSesion;

  /// El reparto por zonas que esta semana persigue. **Una banda que la fase
  /// nombra puede valer cero aquí**: las semanas de Acumulación del entrenador
  /// no tienen ni un metro de AT ni de Máx, y el envolvente de la fase nombra
  /// las dos.
  final Map<Zona, int> porcentajesPorZona;

  /// La banda más dura que esta semana puede contener.
  final Zona techo;

  bool get vaSuelto => deCuantas == 1 && semana == 1;
}

/// Fija el objetivo de una semana.
///
/// Sin posición —[semana] y [deCuantas] nulos— el objetivo es el reparto de la
/// fase a secas y el volumen el punto medio del rango de la categoría, que es
/// exactamente lo que el motor hacía antes de esta feature. Es lo que compone
/// el editor y cualquier plan suelto, y no cambia.
ResultadoDelObjetivo objetivoDelMicrociclo({
  required Categoria categoria,
  required FaseAtr? fase,
  required int longitudPiscina,
  int? semana,
  int? deCuantas,
}) {
  final cual = semana ?? 1;
  final total = deCuantas ?? 1;

  if (cual < 1 || cual > total) {
    return NoSePudoFijarElObjetivo(
      Impedimento(
        tipo: TipoImpedimento.datoFaltante,
        campo: 'semanaDelMesociclo',
        explicacion:
            'La semana $cual no existe en un mesociclo de $total: la posición '
            'tiene que ir de 1 a $total.',
      ),
    );
  }

  // Sin fase ATR todo el volumen es A1: las categorías que no usan ATR
  // trabajan en aeróbico técnico, y eso no progresa de una semana a otra.
  final reparto =
      fase?.distribucion ??
      <Zona, int>{
        for (final zona in ordenDeZonas) zona: zona == Zona.a1 ? 100 : 0,
      };

  // **Sin posición declarada no hay progresión que aplicar**, y no es un
  // atajo: un microciclo suelto no pertenece a ningún mesociclo, así que no
  // hay «semana 1 de» nada. Aplicarle la progresión le pondría el techo de
  // una primera semana a un plan que el editor compone entero, y cambiaría la
  // mitad de la app que esta feature no toca.
  final vaSuelto = semana == null || deCuantas == null;
  final progresion = (fase == null || vaSuelto) ? null : progresionDe(fase);

  final volumen = _volumenDeLaSemana(
    categoria: categoria,
    longitudPiscina: longitudPiscina,
    progresion: progresion,
    semana: cual,
    deCuantas: total,
  );

  if (volumen == null) {
    return NoSePudoFijarElObjetivo(
      Impedimento(
        tipo: TipoImpedimento.duracionInsuficiente,
        campo: 'semanaDelMesociclo',
        explicacion:
            'El escalón de la semana $cual saca el volumen del rango de '
            '${categoria.nombre} (${categoria.volumenPorSesion.minimo}-'
            '${categoria.volumenPorSesion.maximo} m por sesión). El motor no '
            'recorta: una semana recortada deja de ser la que la regla pidió.',
      ),
    );
  }

  final techo = _techoDeLaSemana(
    reparto: reparto,
    progresion: progresion,
    semana: cual,
  );

  return ObjetivoListo(
    ObjetivoDelMicrociclo(
      semana: cual,
      deCuantas: total,
      volumenPorSesion: volumen,
      porcentajesPorZona: _bajoElTecho(reparto, techo),
      techo: techo,
    ),
  );
}

/// El volumen por sesión de esta semana, o nulo si la rampa no cabe.
///
/// Sin progresión —microciclo suelto, o categoría sin ATR— es el punto medio
/// del rango, cuantizado a la piscina: lo de siempre.
///
/// **La rampa se encaja en el rango antes de recorrerla**, y eso lo encontró
/// la prueba: arrancando en el punto medio, la subida compuesta se salía por
/// arriba en 10 de 132 combinaciones, y Alto Rendimiento se quedaba sin poder
/// componer una Acumulación de tres semanas. Negarse ahí no habría sido
/// prudencia: habría sido el motor incapaz de hacer su trabajo.
///
/// Encajarla es además lo que él hace. Su Acumulación de Precompetitivo va
/// 1900 · 2000 · 2100 · 2000 sobre un rango de 1800-2200: **empieza por debajo
/// del punto medio** y sube hasta cerca del techo. No recorre la rampa desde
/// el centro; la coloca para que quepa entera.
int? _volumenDeLaSemana({
  required Categoria categoria,
  required int longitudPiscina,
  required ProgresionDelMesociclo? progresion,
  required int semana,
  required int deCuantas,
}) {
  final rango = categoria.volumenPorSesion;
  final medio = ((rango.minimo + rango.maximo) / 2).round();
  final centro = _dentroDelRango(
    cuantizar(medio, longitudPiscina),
    rango,
    longitudPiscina,
  );

  if (progresion == null) return centro;

  // Los factores de todas las semanas del mesociclo, para saber dónde están
  // el pico y el valle antes de elegir dónde apoyar la rampa.
  final factores = [
    for (var s = 1; s <= deCuantas; s++) progresion.factorDeVolumen(s),
  ];
  final pico = factores.reduce((a, b) => a > b ? a : b);
  final valle = factores.reduce((a, b) => a < b ? a : b);

  // La base: el centro, bajada lo justo para que el pico no se salga. Hacia
  // abajo y a la unidad de la piscina, porque redondear hacia arriba volvería
  // a sacar el pico del rango por un metro.
  final cabeElPico = (rango.maximo / pico).floor();
  final base = cuantizarHaciaAbajo(
    centro < cabeElPico ? centro : cabeElPico,
    longitudPiscina,
  );

  final deEstaSemana = cuantizar(
    (base * progresion.factorDeVolumen(semana)).round(),
    longitudPiscina,
  );

  // **El taper puede bajar del rango, y nada más puede.** La sección 250 de la
  // metodología lo dice con esas palabras para la fase de Realización: el
  // descenso es deliberado y progresivo. Fuera de ahí, salirse es un
  // impedimento y no un recorte.
  if (progresion.admiteBajarDelRango) {
    return deEstaSemana < longitudPiscina ? null : deEstaSemana;
  }

  // Si ni bajando la base cabe el valle, la rampa no cabe en el rango de esta
  // categoría. Se dice, en lugar de recortarla.
  if ((base * valle).round() < rango.minimo) return null;

  if (deEstaSemana < rango.minimo || deEstaSemana > rango.maximo) return null;
  return deEstaSemana;
}

/// Cuantiza hacia abajo: el múltiplo de [unidad] que no pasa de [metros].
int cuantizarHaciaAbajo(int metros, int unidad) => (metros ~/ unidad) * unidad;

/// Hasta qué banda llega esta semana.
///
/// **El techo sube con las semanas en Acumulación y se queda quieto en las
/// otras dos**, que es lo que el entrenador dictó el 2026-12-07 mirando su
/// propio macrociclo: sus cuatro semanas de Acumulación van A1-A2, A2, A2 y
/// A2 con un toque de A3 en una sola sesión.
///
/// Sube **una banda por ciclo cumplido**, no una por semana: con cuatro
/// semanas hay un ciclo y el techo llega a A3. Por eso una Acumulación corta
/// no alcanza Máx, y por eso la suma del mesociclo puede quedarse por debajo
/// del mínimo que el envolvente publicado pide en Z3. Eso **no es un fallo de
/// este motor**: es la práctica del entrenador, y `CriterioIntensidadesFase`
/// —que es `justificable` y no suspende— lo informa para que él lo justifique,
/// que es el mecanismo que el proyecto ya tiene para cuando su práctica se
/// aparta de la literatura de élite.
Zona _techoDeLaSemana({
  required Map<Zona, int> reparto,
  required ProgresionDelMesociclo? progresion,
  required int semana,
}) {
  final declaradas = [
    for (final zona in ordenDeZonas)
      if ((reparto[zona] ?? 0) > 0) zona,
  ];
  if (declaradas.isEmpty) return Zona.a1;

  final masDura = declaradas.last;

  // Sin progresión, o con un techo que no se mueve, la semana llega hasta
  // donde la fase declara.
  if (progresion == null || !progresion.elTechoSube) return masDura;

  // El techo arranca en la segunda banda declarada y sube **en la semana que
  // recorta**, no en la siguiente. Es lo que hace que su cuarta semana sea la
  // única que llega a A3, que es exactamente lo que su macrociclo hace: se
  // recorta el volumen para poder meter el estímulo más intenso sin sumarlo
  // encima del anterior.
  final ciclo = progresion.cadaCuantasBaja ?? declaradas.length;
  final subidas = semana ~/ ciclo;
  final indice = (1 + subidas).clamp(0, declaradas.length - 1);

  return declaradas[indice];
}

/// El reparto con las bandas por encima del techo a cero, y lo suyo repartido
/// hacia abajo en proporción.
Map<Zona, int> _bajoElTecho(Map<Zona, int> reparto, Zona techo) {
  final hasta = ordenDeZonas.indexOf(techo);
  final permitidas = [
    for (var i = 0; i <= hasta; i++)
      if ((reparto[ordenDeZonas[i]] ?? 0) > 0) ordenDeZonas[i],
  ];

  if (permitidas.isEmpty) {
    return {for (final zona in ordenDeZonas) zona: zona == Zona.a1 ? 100 : 0};
  }

  final base = {for (final zona in permitidas) zona: reparto[zona] ?? 0};
  final suma = base.values.fold(0, (a, b) => a + b);
  if (suma == 0) {
    return {for (final zona in ordenDeZonas) zona: zona == Zona.a1 ? 100 : 0};
  }

  // Por resto mayor sobre 100, para que sume exactamente 100 y el desempate
  // sea el de la sección 9 y no el orden de un mapa.
  final repartido = repartirPorRestoMayor(
    unidades: 100,
    porcentajes: {for (final zona in permitidas) zona.name: base[zona] ?? 0},
    orden: permitidas.map((z) => z.name).toList(),
  );

  return {for (final zona in ordenDeZonas) zona: repartido[zona.name] ?? 0};
}

int _dentroDelRango(int metros, RangoVolumen rango, int unidad) {
  if (metros < rango.minimo) return metros + unidad;
  if (metros > rango.maximo) return metros - unidad;
  return metros;
}
