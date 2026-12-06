/// El mes de demostración: lo que una desconocida recibe gratis.
///
/// **Dos decisiones gobiernan toda esta carpeta**, y conviene leerlas antes que
/// el código, porque explican por qué las cosas no están donde se esperaría
/// (`research.md` de la feature 013, decisiones D1 y D2):
///
/// 1. **El mes se arma en el dispositivo de ella, no en el servidor.** La
///    metodología no va al servidor —principio II, y `index.ts` lo dice con sus
///    propias palabras—, y además SC-007 exige que a una menor sin autorización
///    del acudiente no le salga ni un campo. Un mes generado en el servidor
///    sería un viaje de ida y vuelta con su categoría dentro, así que el nivel
///    gratuito tendría la puerta cerrada justo para las nadadoras que la puerta
///    de consentimiento existe para proteger.
/// 2. **Un mes de demostración NO vive en `planes`.** La regla de esa colección
///    —`allow create: if esEntrenador()`— es el principio IV compilado: un plan
///    que una nadadora sigue lo firmó su entrenador. Vive en
///    `mesesDeDemostracion/{nadadorId}`, y que el identificador del documento
///    sea ella es lo que convierte «un mes y solo uno, por cuenta» en una
///    regla en lugar de un contador.
///
/// Lo que él firma es **la estructura**, por adelantado y una vez por
/// categoría. La constitución lo permite con sus propias palabras: fijada la
/// estructura, «mesociclos, microciclos y sesiones se derivan por
/// construcción: ahí no queda criterio que delegar». Fijada **de verdad**: por
/// eso editar una estructura crea una versión nueva y no toca la anterior
/// (FR-006). Si una edición pudiera alcanzar hacia atrás, su firma estaría
/// sobre algo que se mueve.
library;

import 'package:natacion_app/dominio/generacion/ritmos.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

/// Una estructura que el entrenador confirmó como ofrecible en una categoría.
///
/// **No es un plan de nadie.** No lleva —y nunca debe llevar— `modeloDeLaPrueba`
/// ni `modeloDelNadador`: son los pasos 2 y 3 de la sección 4, que el principio
/// IV le reserva a él, y una estructura confirmada antes de que ella existiera
/// no puede contener un modelo de ella (FR-013).
///
/// Las invariantes del constructor no son adorno: **cada una copia una
/// condición que `ValidacionPeticion` ya impone**. Confirmar una estructura que
/// el motor va a rechazar sería confirmar algo que no puede generar nada, y el
/// sitio donde él puede corregirlo es al confirmar, no cuando una desconocida
/// elige.
class EstructuraDeDemostracion {
  EstructuraDeDemostracion({
    required this.id,
    required this.categoria,
    required this.componenteAcentuado,
    required this.faseAtr,
    required this.titulo,
    required this.paraQueSirve,
    required this.estiloObjetivo,
    required this.pruebaObjetivo,
    required this.diasPorSemana,
    required this.duracionSesionMinutos,
    required this.confirmadaPor,
    required this.confirmadaEn,
    required this.version,
    required this.vigente,
    this.versionAnterior,
    required this.versionMetodologia,
  }) : assert(
         componenteAcentuado.trim().isNotEmpty,
         'el componente acentuado es el eje que distingue las tres (FR-008), '
         'y el motor lo exige',
       ),
       assert(titulo.trim().isNotEmpty, 'sin título no hay nada que leer'),
       assert(
         paraQueSirve.trim().isNotEmpty,
         'FR-007: tiene que poder saber para qué sirve antes de elegir',
       ),
       assert(
         pruebaObjetivo.trim().isNotEmpty,
         'la trae la estructura porque una desconocida no la tiene, y el motor '
         'rechaza una petición sin ella',
       ),
       assert(
         confirmadaPor.trim().isNotEmpty,
         'FR-009a: su nombre viaja con lo que regala',
       ),
       // La fase ATR: obligatoria exactamente donde la categoría la usa.
       //
       // `ValidacionPeticion` añade un impedimento en los **dos** sentidos, y
       // eso corrige lo que FR-008b decía: no es que una estructura «pueda»
       // llevar fase donde hay fases, es que tiene que llevarla.
       assert(
         (faseAtr == null) != categoria.usaAtr,
         'la fase ATR es obligatoria en las categorías que la usan y está '
         'prohibida en las que no',
       ),
       // Acentuar velocidad en una fase que no le asigna volumen es
       // incoherente, y el motor lo rechaza (`_componente`).
       assert(
         faseAtr == null ||
             !_acentuaVelocidad(componenteAcentuado) ||
             faseAtr.prescritoPara(Zona.velocidad) > 0,
         'la fase no asigna volumen a velocidad, así que acentuarla sería '
         'incoherente (sección 12)',
       ),
       assert(
         diasPorSemana == categoria.sesionesPorSemana,
         'FR-016: la frecuencia es la que publica la metodología de su '
         'categoría, y un nivel gratuito no la reduce en silencio',
       ),
       assert(
         duracionSesionMinutos > 0 &&
             EstimacionDuracion(
               categoria,
             ).cabe(categoria.volumenPorSesion.minimo, duracionSesionMinutos),
         'la duración tiene que alcanzar para el mínimo de la categoría, o el '
         'motor rechazará cada sesión',
       ),
       assert(
         version >= 1,
         'las versiones empiezan en 1',
       ),
       assert(
         (version == 1) == (versionAnterior == null),
         'la versión 1 no tiene anterior, y cualquier otra la necesita para '
         'que el mes ya generado se ate a la versión exacta que recibió',
       );

  /// Identificador del documento. Lo asigna el servidor.
  final String id;

  final Categoria categoria;

  /// **El eje que distingue las tres de una categoría** (FR-008): técnica,
  /// base aerobia, velocidad. Es una entrada que el generador ya acepta, así
  /// que la regla vale en las cinco categorías sin excepción, incluidas las dos
  /// donde las fases ATR están prohibidas.
  final String componenteAcentuado;

  /// Obligatoria donde la categoría usa ATR, prohibida donde no.
  final FaseAtr? faseAtr;

  /// Como se lee en el selector.
  final String titulo;

  /// Escrito para ella: para qué sirve y en qué se diferencia de las otras dos
  /// (FR-007).
  final String paraQueSirve;

  /// **Lo trae la estructura, no su perfil.**
  ///
  /// Una desconocida que acaba de instalar la app tiene `estiloObjetivo` nulo y
  /// `pruebaObjetivo` vacía, y el motor rechaza una petición sin prueba
  /// objetivo. Y si salieran de su perfil, dos nadadoras que eligen la misma
  /// estructura recibirían planes distintos, cuando FR-015 acota esa variación
  /// a la longitud de piscina.
  ///
  /// Un enfoque declarado no es un modelo de ella: es parte de lo que él
  /// confirmó.
  final Estilo estiloObjetivo;

  /// 50, 100, 200, 400, 800, fondo. Ver [estiloObjetivo].
  final String pruebaObjetivo;

  final int diasPorSemana;
  final int duracionSesionMinutos;

  /// Su **nombre**, no un identificador (FR-009a, principio V).
  final String confirmadaPor;

  /// El momento de su firma. Lo pone el servidor (garantía S2): una firma que
  /// el cliente puede escribir no es una firma.
  final DateTime confirmadaEn;

  final int version;

  /// Si ésta es la versión que se ofrece hoy.
  final bool vigente;

  /// La versión que ésta reemplazó. Nula en la 1.
  final String? versionAnterior;

  final String versionMetodologia;

  /// Los campos que este tipo declara, por nombre.
  ///
  /// Existe para que una prueba pueda afirmar lo que **no** está aquí sin
  /// depender de la firma del constructor, que no vería un campo añadido más
  /// tarde con valor por omisión. Lo que no puede aparecer nunca:
  /// `modeloDeLaPrueba` y `modeloDelNadador`.
  static const List<String> camposDeclarados = <String>[
    'id',
    'categoria',
    'componenteAcentuado',
    'faseAtr',
    'titulo',
    'paraQueSirve',
    'estiloObjetivo',
    'pruebaObjetivo',
    'diasPorSemana',
    'duracionSesionMinutos',
    'confirmadaPor',
    'confirmadaEn',
    'version',
    'vigente',
    'versionAnterior',
    'versionMetodologia',
  ];

  static bool _acentuaVelocidad(String componente) {
    final texto = componente.toLowerCase();
    return texto.contains('velocidad') || texto.contains('sprint');
  }
}
