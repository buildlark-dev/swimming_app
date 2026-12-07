/// Las tres que se le proponen al entrenador para una categoría.
///
/// **Propuestas, no decisiones.** El principio IV y FR-002 son explícitos: una
/// propuesta que no se puede ver ni corregir no es una propuesta, es una
/// decisión. Así que esto solo rellena el formulario que él ya tenía delante;
/// la firma sigue siendo un acto suyo, estructura por estructura, y editar una
/// confirmada sigue creando una versión nueva (FR-006).
///
/// Es la misma forma que `esqueletoParaMacrociclo` y `faseParaCompetencia` ya
/// usan: el motor propone con lo que la metodología dice, y él corrige.
///
/// ## De dónde salen los tres acentos
///
/// **De la metodología, y no de una lista inventada aquí.** Lo que distingue a
/// las tres de una categoría es el componente acentuado (FR-008), y la app ya
/// sabe qué componentes existen: cada fase ATR publica sus objetivos.
///
/// | fase | objetivos |
/// |---|---|
/// | Acumulación | Técnica, economía de nado, base aeróbica |
/// | Transformación | Umbral, ritmo competitivo, velocidad-resistencia |
/// | Realización | Velocidad, afinación, competencia |
///
/// - **Donde se usa ATR** —Precompetitivo, Competitivo, Alto Rendimiento— la
///   propuesta es **una por fase**, acentuando lo primero que esa fase nombra.
///   Las tres se distinguen entonces por acento *y* por fase, que es la lectura
///   más fuerte de FR-008 y FR-008b. Y queda coherente por construcción: la
///   velocidad solo aparece en Realización, que es la única fase que le asigna
///   volumen (sección 12), así que la invariante que lo prohíbe en Acumulación
///   no se puede violar desde aquí.
/// - **Donde no se usa** —Iniciación y Tecnificación— no hay fase que poner, y
///   los tres acentos son los tres objetivos de Acumulación, que es justo lo
///   que esas dos categorías trabajan.
///
/// ## Lo que él casi siempre va a querer cambiar
///
/// La prueba objetivo y el estilo. Van puestos porque el motor rechaza una
/// petición con la prueba vacía —y porque una desconocida no tiene ninguna de
/// las dos (FR-009b)—, pero son lo primero que depende de a quién quiera
/// atraer. El texto para la nadadora también: está escrito para que se entienda
/// sin saber de natación, y es suyo para reescribirlo.
library;

import 'package:natacion_app/dominio/generacion/ritmos.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

/// Lo que se propone para una estructura, antes de que él la firme.
///
/// **No es una [EstructuraDeDemostracion]** y no puede serlo: a esa le falta
/// todo lo que solo el servidor puede poner —quién firma, cuándo, qué versión—
/// y tenerlo a medias invitaría a construir una sin firma.
class PropuestaDeEstructura {
  const PropuestaDeEstructura({
    required this.categoria,
    required this.componenteAcentuado,
    required this.faseAtr,
    required this.titulo,
    required this.paraQueSirve,
    required this.estiloObjetivo,
    required this.pruebaObjetivo,
    required this.duracionSesionMinutos,
  });

  final Categoria categoria;
  final String componenteAcentuado;

  /// Obligatoria donde la categoría la usa, prohibida donde no (FR-008b).
  final FaseAtr? faseAtr;

  final String titulo;
  final String paraQueSirve;
  final Estilo estiloObjetivo;
  final String pruebaObjetivo;
  final int duracionSesionMinutos;

  /// La de la categoría, siempre: el servidor rechaza cualquier otra (FR-016).
  int get diasPorSemana => categoria.sesionesPorSemana;
}

/// La duración mínima que el motor acepta para esta categoría.
///
/// Lo que dura una sesión del volumen mínimo de la categoría, redondeado hacia
/// arriba a cinco minutos. **Es el suelo, no la recomendación**: con menos, el
/// motor no puede componer una sesión que cumpla el rango, y él puede subirla
/// todo lo que quiera.
int duracionMinimaDe(Categoria categoria) {
  final minutos = EstimacionDuracion(
    categoria,
  ).minutosPara(categoria.volumenPorSesion.minimo);
  return ((minutos + 4) ~/ 5) * 5;
}

/// Las tres propuestas de una categoría, en el orden en que se le ofrecen.
List<PropuestaDeEstructura> tresPropuestasPara(Categoria categoria) {
  final duracion = duracionMinimaDe(categoria);
  final prueba = _pruebaDe(categoria);

  if (!categoria.usaAtr) {
    return [
      for (final acento in _objetivosDe(FaseAtr.acumulacion))
        _propuesta(
          categoria: categoria,
          acento: acento,
          fase: null,
          prueba: prueba,
          duracion: duracion,
        ),
    ];
  }

  return [
    for (final fase in FaseAtr.values)
      _propuesta(
        categoria: categoria,
        acento: _objetivosDe(fase).first,
        fase: fase,
        prueba: prueba,
        duracion: duracion,
      ),
  ];
}

PropuestaDeEstructura _propuesta({
  required Categoria categoria,
  required String acento,
  required FaseAtr? fase,
  required String prueba,
  required int duracion,
}) => PropuestaDeEstructura(
  categoria: categoria,
  componenteAcentuado: acento,
  faseAtr: fase,
  titulo: 'Un mes de ${acento.toLowerCase()}',
  paraQueSirve: _paraQueSirve(acento),
  estiloObjetivo: Estilo.libre,
  pruebaObjetivo: prueba,
  duracionSesionMinutos: duracion,
);

/// Los objetivos que una fase publica, uno por uno y con mayúscula inicial.
List<String> _objetivosDe(FaseAtr fase) => [
  for (final objetivo in fase.objetivos.split(','))
    _conMayusculaInicial(objetivo.trim()),
];

String _conMayusculaInicial(String texto) =>
    texto.isEmpty ? texto : texto[0].toUpperCase() + texto.substring(1);

/// La prueba objetivo que se propone, por categoría.
///
/// **Distancias cortas donde se empieza y más largas donde ya se compite**, que
/// es lo que ordena la progresión de la metodología. Es de lo primero que él va
/// a querer cambiar, y por eso está aquí y no escondido.
String _pruebaDe(Categoria categoria) => switch (categoria) {
  Categoria.iniciacion => '100 Libre',
  Categoria.tecnificacion => '100 Libre',
  Categoria.precompetitivo => '200 Libre',
  Categoria.competitivo => '400 Libre',
  Categoria.altoRendimiento => '400 Libre',
};

/// El texto que lee la nadadora (FR-007).
///
/// **Sin una palabra de jerga.** Quien lo lee acaba de instalar la app y puede
/// no haber entrenado nunca: «umbral» no le dice nada, y «el ritmo que puedes
/// sostener sin fundirte» sí. Lo que tiene que quedarle claro es en qué se
/// diferencia de las otras dos.
String _paraQueSirve(String acento) => switch (acento.toLowerCase()) {
  'técnica' =>
    'Para nadar mejor, no más. El mes trabaja sobre todo cómo te mueves en '
        'el agua: la posición, el agarre y el ritmo de brazada.',
  'economía de nado' =>
    'Para que cada brazada te cueste menos. El mes busca que avances más con '
        'el mismo esfuerzo, en lugar de pedirte más esfuerzo.',
  'base aeróbica' =>
    'Para aguantar más sin cansarte tanto al final. El mes trabaja el fondo: '
        'nado continuo y distancias cómodas que sostienen todo lo demás.',
  'umbral' =>
    'Para sostener un ritmo fuerte más tiempo. El mes trabaja esa frontera en '
        'la que todavía puedes seguir, pero ya cuesta.',
  'velocidad' =>
    'Para nadar rápido de verdad. El mes trabaja tramos cortos y exigentes, '
        'con descansos largos para que cada uno salga a tope.',
  _ =>
    'El mes trabaja sobre todo $acento, y eso es lo que lo diferencia de los '
        'otros dos que se te ofrecen.',
};
