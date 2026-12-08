/// La puerta de consentimiento, leída de Firestore.
///
/// **Tiene que poder responder sin red.** Un nadador a pie de piscina no puede
/// quedarse sin poder enviar porque no se sepa si su acudiente consintió, así
/// que la lectura se apoya en la caché que la feature 003 dejó activada.
///
/// Y ante la duda **retiene**. Si no se puede saber, no sale: con datos de un
/// menor, el error de retener de más se arregla solo cuando vuelva la red, y el
/// de enviar de más no se arregla nunca.
///
/// ## Y antes que nada: **si no necesita acudiente, no hay puerta**
///
/// **Lo encontró el recorrido del quickstart de la 013 (T073).** Esta puerta
/// hacía una sola pregunta —¿hay consentimiento vigente?— y nunca la edad. Una
/// adulta que se da de alta sola no tiene ese documento **y no lo va a tener
/// nunca**, porque no hay acudiente que lo otorgue: su mes de demostración y
/// sus registros se quedaban en el teléfono para siempre, mientras la pantalla
/// le decía que saldrían «cuando haya conexión».
///
/// La Ley 1581 pide consentimiento verificable **del acudiente de un menor**.
/// De un adulto no hay a quién pedírselo, así que exigirlo no protege a nadie:
/// solo impide que use la app. Quien contesta si hace falta es
/// `necesitaAcudiente`, que ya existía en el dominio con su orden de
/// preferencia escrito —fecha, declaración, y menor ante la nada— y que esta
/// puerta no llamaba.
///
/// **La duda sigue reteniendo.** Si no se puede leer su ficha, se trata como
/// menor y se retiene, que es lo que `necesitaAcudiente` ya hace ante la nada.
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:natacion_app/dominio/consentimiento/consentimiento.dart';
import 'package:natacion_app/dominio/consentimiento/constancia.dart';
import 'package:natacion_app/dominio/consentimiento/puerta.dart';
import 'package:natacion_app/dominio/cuentas/edad.dart';

const String coleccionConsentimientos = 'consentimientos';

class PuertaFirestore implements PuertaDeConsentimiento {
  PuertaFirestore(
    this.firestore, {
    this.alcance = Alcance.datosDeEntrenamiento,
    DateTime Function()? reloj,
  }) : _ahora = reloj ?? DateTime.now;

  final DateTime Function() _ahora;

  final FirebaseFirestore firestore;

  /// Qué alcance hace falta para que esto salga. Los registros del nadador van
  /// bajo `datosDeEntrenamiento`; el video, cuando exista, pedirá el suyo.
  final Alcance alcance;

  /// La colección de fichas. La edad vive ahí, no en `usuarios`: es la que
  /// lee todo lo demás del nadador y la que las reglas pueden mirar.
  static const String coleccionNadadores = 'nadadores';

  @override
  Future<bool> puedeSalir(String nadadorId) async {
    if (nadadorId.trim().isEmpty) return false;

    // **Primero la edad.** Sin acudiente al que pedírselo, un consentimiento
    // que no llega nunca no es una puerta: es un muro.
    if (!await _necesitaAcudiente(nadadorId)) return true;

    try {
      final documento = await firestore
          .collection(coleccionConsentimientos)
          .doc(nadadorId)
          .get(const GetOptions(source: Source.cache));

      return _loPermite(documento.data());
    } on FirebaseException {
      // No estaba en caché. Se intenta con el servidor, y si tampoco hay, se
      // retiene: las reglas lo rechazarían igual, y preguntar otra vez más
      // tarde no cuesta nada porque el registro sigue en la bandeja.
      return _preguntarAlServidor(nadadorId);
    }
  }

  /// Si su ficha dice que hace falta el permiso de un acudiente.
  ///
  /// **Ante la duda, sí.** Si la ficha no se puede leer, no hay fecha ni
  /// declaración con la que contestar, y `necesitaAcudiente` devuelve `true`
  /// ante la nada por la razón que lleva escrita: el error de pedir un
  /// consentimiento que no hacía falta se arregla; el de no pedirlo, no.
  ///
  /// Se lee de la caché primero, como el resto de esta puerta, para que una
  /// adulta a pie de piscina no se quede sin poder enviar por no tener red.
  Future<bool> _necesitaAcudiente(String nadadorId) async {
    Map<String, dynamic>? datos;

    try {
      datos =
          (await firestore
                  .collection(coleccionNadadores)
                  .doc(nadadorId)
                  .get(const GetOptions(source: Source.cache)))
              .data();
    } on FirebaseException {
      try {
        datos =
            (await firestore
                    .collection(coleccionNadadores)
                    .doc(nadadorId)
                    .get())
                .data();
      } on FirebaseException {
        return true;
      }
    }

    return necesitaAcudiente(
      nacimiento: DateTime.tryParse(datos?['fechaNacimiento'] as String? ?? ''),
      declaraSerMayorDeEdad: datos?['declaraSerMayorDeEdad'] as bool?,
      referencia: _ahora(),
    );
  }

  Future<bool> _preguntarAlServidor(String nadadorId) async {
    try {
      final documento = await firestore
          .collection(coleccionConsentimientos)
          .doc(nadadorId)
          .get();
      return _loPermite(documento.data());
    } on FirebaseException {
      return false;
    }
  }

  bool _loPermite(Map<String, dynamic>? datos) {
    if (datos == null) return false;
    if (datos['vigente'] != true) return false;

    final alcances = (datos['alcances'] as List<dynamic>? ?? const [])
        .map((a) => Alcance.porClave(a as String?))
        .nonNulls
        .toSet();

    // El alcance se comprueba por separado: conceder datos de entrenamiento
    // no concede video, y al revés tampoco (FR-023).
    return alcances.contains(alcance);
  }
}

/// Lee la constancia para mostrarla en `Ajustes` (feature 007).
///
/// Aparte de [PuertaFirestore] a propósito: esa decide si algo **sale**, y
/// ante la duda retiene. Esta solo cuenta lo que hay, y si no hay nada lo dice.
/// Juntarlas haría que una pantalla informativa compartiera camino con la
/// puerta que protege los datos de un menor.
class ConstanciasFirestore implements LectorDeConstancias {
  const ConstanciasFirestore(this.firestore);

  final FirebaseFirestore firestore;

  @override
  Future<ConstanciaDeConsentimiento?> de(String nadadorId) async {
    if (nadadorId.trim().isEmpty) return null;

    try {
      final documento = await firestore
          .collection(coleccionConsentimientos)
          .doc(nadadorId)
          .get();

      final datos = documento.data();
      if (datos == null) return null;

      return constanciaDesde(datos);
    } on FirebaseException {
      // Sin red ni caché no se sabe. **Se dice que no se sabe** en lugar de
      // decir que no hay consentimiento, que es una afirmación distinta.
      return null;
    }
  }
}

/// Arma la constancia con lo que traiga el documento.
///
/// **Aparte y sin Firestore a propósito**, porque esto es lo que se rompió y
/// lo que hay que poder probar. En el emulador de Android, `Ajustes` de una
/// nadadora se quedaba girando para siempre: el documento tenía la fecha
/// guardada como texto, `as Timestamp?` lanzaba un `TypeError` —que es un
/// `Error` y no una `Exception`, así que ningún `catch` por tipo lo paraba— y
/// la pantalla nunca terminaba de cargar. Con el entrenador no pasaba porque
/// su cuenta no tiene constancia que leer.
///
/// Aquí cada campo se lee por separado y **lo que no se entienda se queda
/// fuera**, no se inventa: una fecha de consentimiento es un dato legal, y
/// entre no tenerla y ponerle una aproximada no hay duda. Lo que no se pierde
/// es el resto de la constancia.
ConstanciaDeConsentimiento constanciaDesde(Map<String, dynamic> datos) =>
    ConstanciaDeConsentimiento(
      vigente: datos['vigente'] == true,
      alcances:
          (datos['alcances'] is List ? datos['alcances'] as List : const [])
              .map((a) => Alcance.porClave(a is String ? a : null))
              .nonNulls
              .toSet(),
      versionDelTexto: datos['versionDelTexto'] is String
          ? datos['versionDelTexto'] as String
          : null,
      otorgadoEn: _fecha(datos['otorgadoEn']),
      revocadoEn: _fecha(datos['revocadoEn']),
    );

/// Una fecha, venga como venga. Si no se entiende, no hay fecha.
///
/// El servidor escribe marcas de tiempo; una herramienta o una versión vieja
/// pueden haber dejado texto. Ninguna de las dos formas debería costar una
/// pantalla.
DateTime? _fecha(Object? valor) => switch (valor) {
  final Timestamp marca => marca.toDate(),
  final DateTime fecha => fecha,
  final String texto => DateTime.tryParse(texto),
  _ => null,
};
