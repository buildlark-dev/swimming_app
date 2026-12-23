/// El mes que ella tiene.
///
/// Vive en `mesesDeDemostracion/{nadadorId}`: **el identificador del documento
/// es ella**, y de ahí salen tres cosas sin coste (decisión D2):
///
/// - «un mes y solo uno, por cuenta» es una regla y no un contador: un `create`
///   contra un documento que ya existe falla por definición (FR-033, FR-034);
/// - **al vencer no se escribe nada.** `termina` se guarda al nacer y «venció»
///   es una comparación, así que «solo lectura» es la ausencia de regla de
///   escritura desde el primer segundo y no una bandera que alguien tenga que
///   acordarse de poner (FR-029). Tampoco hace falta trabajo programado;
/// - borrar la cuenta borra esto, porque el documento **es** la cuenta: no
///   queda residuo que sobreviva a la supresión (FR-034a).
library;

import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

// Ni `diasDeUnMesDeDemostracion` ni `diasDeAvisoAntesDeVencer` se declaran ya
// aquí: son límites del nivel gratuito y viven en la fuente única de verdad
// de la 020 (`lib/dominio/suscripcion/niveles.dart`), de donde este archivo
// las importa. Que un archivo importe la duración de su propio mes se lee
// raro, y por eso la constante lleva allí escrita su ambigüedad: es a la vez
// límite de lo que se regala y hecho de cómo se arma un mes. Devolverla aquí
// reabriría la segunda casa que la 020 cerró.

/// El identificador de la sesión número [indice] del mes, contando desde cero.
///
/// **Vive en el dominio y no en el repositorio, y lo decidió una prueba.** El
/// mes recién compuesto tenía sus sesiones sin identificador —los ponía
/// Firestore al guardarlas—, así que entre elegir el mes y volver a leerlo
/// ella podía marcar su sesión de hoy y el registro salía con `sesionId: ''`:
/// apuntando a nada, invisible en su progreso y sin forma de que ella lo
/// supiera. Lo cazó `entrena_como_cualquiera_test.dart`.
///
/// Que el mes sea determinista (FR-015) es lo que hace que esto se pueda
/// decidir aquí: la sesión número siete de esta estructura es siempre la misma
/// sesión.
///
/// Con relleno de ceros **a propósito**: es lo que hace que ordenar por
/// identificador sea ordenar por posición. Sin él, `s-10` iría antes de `s-2`
/// y su segunda semana le llegaría desordenada. Tres dígitos y no dos, porque
/// dos alcanzan justo para las cuarenta de Alto Rendimiento —y cambiar el
/// relleno después cambiaría identificadores ya guardados—.
String idDeSesionDeDemostracion(int indice) =>
    's-${(indice + 1).toString().padLeft(3, '0')}';

class MesDeDemostracion {
  MesDeDemostracion({
    required this.nadadorId,
    required this.estructuraId,
    required this.estructuraVersion,
    required this.confirmadaPor,
    required this.componenteAcentuado,
    required this.empieza,
    required this.plan,
    required this.longitudPiscina,
    required this.versionMetodologia,
    required this.auditoria,
  }) : assert(nadadorId.trim().isNotEmpty),
       assert(estructuraId.trim().isNotEmpty),
       assert(
         confirmadaPor.trim().isNotEmpty,
         'FR-009a: tiene que poder ver de quién es el plan que sigue',
       ),
       assert(estructuraVersion >= 1);

  /// Igual al identificador del documento. Es lo que hace de FR-033 una regla.
  final String nadadorId;

  /// La versión **exacta** que recibió.
  ///
  /// Editar una estructura crea una versión nueva y no toca la anterior
  /// (FR-006), así que esto sigue apuntando a lo que él firmó cuando ella
  /// eligió. Si una edición pudiera alcanzar hacia atrás, su firma estaría
  /// sobre algo que se mueve.
  final String estructuraId;
  final int estructuraVersion;

  /// Su **nombre** (FR-009a).
  final String confirmadaPor;

  /// Lo que ella eligió, en su propio registro.
  final String componenteAcentuado;

  /// El día que eligió. Nada le pregunta una fecha de inicio: sería una
  /// pregunta sin buena respuesta para quien no ha entrenado todavía.
  final DateTime empieza;

  /// El mesociclo compuesto. `origen: automatico`, `estado: publicado`, e
  /// inmutable desde que nace.
  ///
  /// **`OrigenPlan` no se amplió** (decisión D6). Ese campo responde *cómo* se
  /// compuso —con el motor—, y eso es verdad. Que sea una demostración es un
  /// hecho del envoltorio. Es el mismo razonamiento que `Plan.peticionId` ya
  /// dejó escrito para la feature 008.
  final Plan plan;

  /// La suya, copiada al nacer. **El único campo de su perfil del que se espera
  /// que varíe el plan** (FR-015).
  final int longitudPiscina;

  final String versionMetodologia;

  /// La instantánea de auditoría que todo plan lleva (FR-012).
  final Map<String, dynamic> auditoria;

  /// 28 días después de [empieza].
  DateTime get termina =>
      empieza.add(const Duration(days: diasDeUnMesDeDemostracion));

  int get semanas => diasDeUnMesDeDemostracion ~/ 7;

  /// Si ya se acabó. **Derivado, nunca guardado.**
  ///
  /// El último día todavía cuenta: se acaba *después* de `termina`.
  bool haTerminado(DateTime hoy) =>
      _soloElDia(hoy).isAfter(_soloElDia(termina));

  /// Cuántos días le quedan. Nunca negativo: un «quedan -9 días» en una
  /// pantalla es un defecto que se ve.
  int diasQueQuedan(DateTime hoy) {
    final quedan = _soloElDia(termina).difference(_soloElDia(hoy)).inDays;
    return quedan > 0 ? quedan : 0;
  }

  /// Si toca avisarle de que se va a acabar (FR-032).
  ///
  /// **Antes de que acabe, no después.** Una vez vencido lo que toca es la otra
  /// frase —ya se acabó, y esto puedes hacer—, así que esto devuelve falso.
  bool convieneAvisar(DateTime hoy) {
    if (haTerminado(hoy)) return false;
    return diasQueQuedan(hoy) <= diasDeAvisoAntesDeVencer;
  }

  /// Los campos que este tipo declara, por nombre.
  ///
  /// Existe para que una prueba pueda afirmar lo que **no** está aquí. Lo que
  /// no puede aparecer nunca: `terminado` (dos fuentes de verdad sobre lo
  /// mismo), `comunidadId` o cualquier campo de su pertenencia (FR-031), un
  /// modelo de la nadadora (FR-013), y cualquier contador de meses (FR-034).
  static const List<String> camposDeclarados = <String>[
    'nadadorId',
    'estructuraId',
    'estructuraVersion',
    'confirmadaPor',
    'componenteAcentuado',
    'empieza',
    'plan',
    'longitudPiscina',
    'versionMetodologia',
    'auditoria',
  ];

  static DateTime _soloElDia(DateTime d) => DateTime(d.year, d.month, d.day);
}
