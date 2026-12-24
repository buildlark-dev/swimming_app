/// **La fuente única de verdad.** Todo precio, toda cuota y todo cupo se
/// declara aquí y en ningún otro sitio (principio VI de la constitución).
///
/// La constitución lo exige y esta feature es la que lo cumple, pero nace con
/// una deuda que no es suya: los límites del nivel gratuito **ya existían**,
/// puestos por la 013, repartidos entre `catalogo_de_demostracion.dart` y
/// `mes_de_demostracion.dart`. Una fuente única que no los absorbiera sería
/// mentira desde el primer commit —habría dos sitios donde vive «cuánto da el
/// nivel gratuito»—, que es exactamente el defecto que este proyecto ya ha
/// pagado varias veces: un hecho con dos casas. Así que se **mudan** aquí y
/// los archivos de la 013 los importan; no se reexportan desde allí, porque
/// un índice que apunta a tres declaraciones sigue siendo tres verdades.
///
/// **Cambiar una cifra tiene que costar una línea.** El entrenador bajó el
/// cupo de 100 a 50 el mismo día que lo fijó, al ver la aritmética; el
/// próximo cambio no puede obligar a tocar una pantalla, una regla ni una
/// prueba.
library;

/// Cuál de los tres niveles.
enum ClaveDeNivel {
  gratis,
  basico,
  premium;

  /// Lo que va en las claves de los controles (`precio-basico`).
  String get enLaClave => name;
}

/// Mensual o anual. **Es lo que se cobra, no lo que se mide.**
///
/// Un plan anual se cobra una vez al año y entrega **un vídeo al mes**, no
/// doce de golpe (decisión del entrenador del 2026-12-23). Por eso el ciclo
/// de cobro y la cuota viven en campos distintos y nada los mezcla.
enum CicloDeCobro { mensual, anual }

/// Lo que un nivel da. El gratuito es uno de estos, así que «qué da un nivel»
/// tiene una sola forma y no dos.
class Nivel {
  const Nivel({
    required this.clave,
    required this.nombre,
    required this.precioAlMes,
    required this.precioAlAno,
    required this.videosAlMes,
    required this.encuentrosAlMes,
    this.plazas,
  });

  final ClaveDeNivel clave;

  /// En español, que es el vocabulario visible.
  final String nombre;

  /// En pesos colombianos, entero. Cero en el nivel gratuito.
  final int precioAlMes;

  /// En pesos colombianos, entero. Cero en el nivel gratuito.
  final int precioAlAno;

  /// Cuántos vídeos al mes incluye. **No se acumulan** (FR-006).
  final int videosAlMes;

  /// Cuántos encuentros virtuales al mes. **Es la costura con la 021**, que
  /// construye el calendario; aquí solo vive cuántos da el nivel.
  final int encuentrosAlMes;

  /// Cuántas plazas tiene, o nulo si no tiene cupo.
  ///
  /// Un nivel cuya entrega consume horas del entrenador tiene cupo, y el cupo
  /// **tiene que ser real**: uno inventado es escasez inventada, que la
  /// constitución prohíbe.
  final int? plazas;

  /// Si tiene cupo. Más legible que comparar con nulo en cada sitio.
  bool get tieneCupo => plazas != null;

  /// Lo que cuesta en el ciclo pedido.
  int precioEn(CicloDeCobro ciclo) =>
      ciclo == CicloDeCobro.mensual ? precioAlMes : precioAlAno;
}

/// Los tres niveles. **El único sitio donde estas cifras están escritas.**
const Map<ClaveDeNivel, Nivel> niveles = {
  ClaveDeNivel.gratis: Nivel(
    clave: ClaveDeNivel.gratis,
    nombre: 'Gratis',
    precioAlMes: 0,
    precioAlAno: 0,
    videosAlMes: 0,
    encuentrosAlMes: 0,
  ),
  ClaveDeNivel.basico: Nivel(
    clave: ClaveDeNivel.basico,
    nombre: 'Básico',
    precioAlMes: 39900,
    precioAlAno: 399000,
    videosAlMes: 1,
    encuentrosAlMes: 0,
  ),
  ClaveDeNivel.premium: Nivel(
    clave: ClaveDeNivel.premium,
    nombre: 'Premium',
    precioAlMes: 129900,
    precioAlAno: 1299000,
    videosAlMes: 3,
    encuentrosAlMes: 1,
    // **El cincuenta vive aquí y en ningún otro sitio.** Ninguna pantalla,
    // regla, conteo ni fixture puede llevarlo escrito; un cerrojo lee `lib/`
    // y falla si aparece. Bajarlo frena ventas nuevas y **nunca** echa a
    // nadie ya suscrito (FR-015).
    plazas: 50,
  ),
};

/// Cuántas estructuras vigentes hace falta para ofrecer el mes de
/// demostración.
///
/// Tres, por decisión del entrenador: ofrece tres o no ofrece (FR-003 de la
/// 013). Un selector con dos opciones no es el producto que él aprobó.
///
/// **Vivía en `catalogo_de_demostracion.dart` y se mudó aquí** porque es un
/// límite del nivel gratuito, y la constitución exige que todos salgan de un
/// solo sitio. El catálogo la importa.
const int estructurasQueHacenFalta = 3;

/// Cuántos días dura un mes de demostración.
///
/// Cuatro microciclos. La metodología cuenta en microciclos y un mes del
/// calendario no se divide en ellos, así que un «mes» aquí son 28 días
/// (FR-017 de la 013).
///
/// **Esta constante es ambigua y se deja anotado aquí a propósito.** Es las
/// dos cosas a la vez: un límite del nivel gratuito —cuánto dura lo que se
/// regala— y un hecho de cómo se arma un mes —en cuántos microciclos se
/// reparte—. Se mudó aquí por lo primero. Dentro de seis meses alguien va a
/// leer `mes_de_demostracion.dart`, ver que importa su propia duración de
/// otro archivo y querer devolverla «a su sitio»: eso reabriría la segunda
/// casa que esta feature cerró. Si de verdad hiciera falta separarlas, serían
/// **dos** constantes con dos razones distintas, no una devuelta.
const int diasDeUnMesDeDemostracion = 28;

/// Con cuántos días de antelación se le avisa de que se va a acabar.
///
/// Vivía en `mes_de_demostracion.dart` y se mudó aquí por la misma razón.
const int diasDeAvisoAntesDeVencer = 7;

/// Cuánto dura un encuentro virtual, en minutos (021).
///
/// **No es un campo de la plaza, y eso es deliberado.** La aritmética del cupo
/// de la 020 descansa en la media hora: cincuenta plazas son cincuenta
/// encuentros mas ciento cincuenta videos, unas 37 horas al mes. Si cada plaza
/// llevara su propia duración, dos plazas podrian estar en desacuerdo y el cupo
/// quedaría invalidado sin que nada lo dijera.
const int minutosDeUnEncuentro = 30;

/// Con cuánta antelación puede soltar una plaza sin gastar su encuentro (021).
///
/// **El entrenador eligió doce sobre las veinticuatro recomendadas** el
/// 2026-12-24, y aceptó el coste por escrito: una plaza liberada de noche
/// difícilmente la reocupa nadie, así que la media hora se pierde para él
/// aunque no se le cobre a ella.
///
/// Se eligió este plazo, y no un árbitro, porque **él no tiene que juzgar nunca
/// de quién fue una ausencia** (principio IV). El reloj decide.
///
/// Vive aquí y no en un widget por lo mismo que los precios: cambiarlo tiene
/// que costar una línea y no una búsqueda.
const int horasParaSoltarSinGastar = 12;

/// Un precio escrito como se lee en Colombia: `$39.900`.
///
/// Vive en el dominio y no en un widget porque **ninguna pantalla puede
/// llevar un precio escrito a mano**, ni siquiera a medias: una pantalla que
/// formatea «39» y pega «.900» tendría media cifra literal.
String pesos(int valor) {
  final digitos = valor.toString();
  final partes = <String>[];
  var fin = digitos.length;
  while (fin > 0) {
    final comienzo = fin - 3 > 0 ? fin - 3 : 0;
    partes.insert(0, digitos.substring(comienzo, fin));
    fin = comienzo;
  }
  return '\$${partes.join('.')}';
}
