/// Las operaciones del servidor, vistas desde la app.
///
/// **Este es el único archivo del proyecto que importa `cloud_functions`**, por
/// la misma razón que `sesion_firebase.dart` es el único que importa
/// `firebase_auth`: el dominio habla de perfiles, solicitudes y
/// consentimientos, no de llamadas remotas, y una prueba de frontera vigila
/// que no se cuele más adentro (principio II).
///
/// Hasta la feature 006 el cliente **nunca había llamado a una función**. Las
/// cuatro operaciones de la feature 004 existían en el servidor y se invocaban
/// desde los scripts de administración; la app no las tocaba. Eso dejaba la
/// cadena de consentimiento construida y desenchufada (decisión D10): la
/// puerta cerraba, el formulario existía, y nada los unía.
library;

import 'package:cloud_functions/cloud_functions.dart';
import 'package:natacion_app/datos/firestore/configuracion.dart';
import 'package:natacion_app/dominio/consentimiento/consentimiento.dart';

/// Lo que puede salir mal al llamar al servidor, dicho en español.
///
/// Se traduce aquí a propósito. Un código de error de Firebase en pantalla no
/// le dice nada a un entrenador ni a un acudiente, y lo que tienen que saber es
/// qué hacer.
class FalloDelServidor implements Exception {
  const FalloDelServidor(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Por qué no se pudo pagar, **conservando de cuál de las tres se trata**.
///
/// `FalloDelServidor` aplana todo a un mensaje, y para el resto de la app está
/// bien. Aquí no: que no queden plazas, que el enlace no sirva y que algo se
/// haya roto son tres respuestas distintas, y juntarlas le diría a un acudiente
/// que la app falla cuando la verdad es que el cupo está lleno. El servidor las
/// manda apartadas justo para esto.
enum ClaseDeNegativa { cupoLleno, enlaceInvalido, fallo }

class PagoRechazado implements Exception {
  const PagoRechazado(this.clase, this.mensaje);

  final ClaseDeNegativa clase;
  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Lo que hace falta para abrir el formulario de Wompi, y nada que pueda cobrar.
///
/// **La llave pública se publica a propósito**: no puede cobrar. Es lo que su
/// formulario necesita para tokenizar una tarjeta de su lado. La firma la hace
/// el servidor —su documentación insiste en que nunca se haga en una página— y
/// aquí solo se transporta.
class DatosDelCheckout {
  const DatosDelCheckout({
    required this.url,
    required this.llavePublica,
    required this.centavos,
    required this.moneda,
    required this.referencia,
    required this.firma,
    required this.vence,
    required this.correo,
  });

  final String url;
  final String llavePublica;
  final int centavos;
  final String moneda;
  final String referencia;
  final String firma;
  final String vence;
  final String correo;

  /// Los nombres de los parámetros son los de Wompi, guiones incluidos,
  /// sacados de su documentación y no inventados.
  Map<String, String> get parametros => {
    'public-key': llavePublica,
    'currency': moneda,
    'amount-in-cents': '$centavos',
    'reference': referencia,
    'signature:integrity': firma,
    'expiration-time': vence,
    'customer-data:email': correo,
  };

  Uri get destino => Uri.parse(url).replace(queryParameters: parametros);
}

/// Lo que la app necesita del servidor. En términos del dominio.
///
/// Es una interfaz para que las pruebas puedan montar las pantallas sin
/// servidor, igual que el resto de repositorios del proyecto.
/// Lo que el servidor contesta al guardar un perfil.
class PerfilGuardado {
  const PerfilGuardado({required this.esMenor, required this.nadadorId});

  final bool esMenor;

  /// Quién es, para la matrícula y para el consentimiento.
  ///
  /// Lo crea el alta si no existía: la feature 004 daba por hecho que el
  /// entrenador matricula primero, y en una app abierta la persona llega
  /// antes que la matrícula.
  final String nadadorId;
}

/// El cuerpo que espera `canjear` en el servidor.
///
/// **Los datos del acudiente van anidados en `declaracion`**, no sueltos. Esto
/// es una función con nombre y con prueba porque ya se escribió mal una vez:
/// se mandaron planos, el servidor leyó `declaracion` como indefinida, y un
/// acudiente con el formulario entero relleno veía «Hace falta quién es usted
/// y en qué calidad actúa».
///
/// Los dobles de las pruebas implementan la interfaz, no el cable, así que
/// ninguna de las diez pruebas del camino del acudiente podía verlo. Esta sí.
Map<String, dynamic> cuerpoDeCanje({
  required String token,
  required String nombre,
  required String documento,
  required String calidad,
  required bool esRepresentanteLegal,
  required bool menorFueOido,
  required String versionDelTexto,
}) => {
  'token': token,
  'declaracion': {
    'nombre': nombre,
    'documento': documento,
    'calidad': calidad,
    'esRepresentanteLegal': esRepresentanteLegal,
    'menorFueOido': menorFueOido,
    'versionDelTexto': versionDelTexto,
  },
};

abstract class OperacionesDelServidor {
  /// Guarda el perfil de quien llama.
  ///
  /// **El servidor recalcula la minoría de edad**: el cliente podría mentir, y
  /// la puerta que viene después tiene que trabajar sobre algo que el servidor
  /// comprobó.
  ///
  /// Y devuelve el `nadadorId`, que **puede no haber existido hasta ahora**:
  /// quien se da de alta es un nadador desde ese momento, y antes de guardar
  /// el perfil no había a quién pedirle el consentimiento.
  Future<PerfilGuardado> guardarPerfil({
    required String nombre,
    required DateTime fechaNacimiento,
    String? categoria,
    String? pais,
    required String versionDeTerminos,
  });

  /// Pide el consentimiento de un acudiente a una dirección.
  Future<void> pedirConsentimiento({
    required String nadadorId,
    required String canal,
    Set<Alcance> alcances,
  });

  /// Le pide a una familia el alcance de vídeo, y **solo ese**.
  ///
  /// Lo que ya concedió sigue concedido con su fecha original: la 004 modeló el
  /// alcance por adelantado justo para no tener que volver a preguntarle a cada
  /// familia por todo. El callable acepta una lista de alcances, así que un
  /// solo correo pidiendo los dos **estaba disponible y se rechazó** (D3): a
  /// quien ya concedió datos de entrenamiento se le volvería a pedir lo que ya
  /// dio, y un correo que pide dos cosas recibe una sola respuesta, que no
  /// distingue qué autorizó.
  Future<void> pedirElAlcanceDeVideo({
    required String nadadorId,
    required String canal,
  });

  /// Le manda a una familia el enlace para pagar la suscripción.
  ///
  /// **Solo el entrenador**, y el servidor lo comprueba: esto le pide dinero a
  /// una familia. No lleva nivel ni ciclo a propósito — los elige el acudiente
  /// en la pantalla de niveles, viendo el precio completo. Mandar el enlace ya
  /// decidido sería cobrarle lo que otro eligió por él.
  Future<void> pedirElPago({
    required String nadadorId,
    required String canal,
  });
  /// Abre el pago de **una hora que ella misma sostiene**.
  ///
  /// **Va aparte de `pedirElPago` a propósito, y la razón sostiene el diseño
  /// entero.** Aquella está cerrada al entrenador porque una nadadora
  /// mandándole una factura a su familia no es un camino que deba existir. **Esa
  /// razón no alcanza a una cita**: aquí no le pide dinero a nadie, está pagando
  /// por una hora que ya tiene apartada, y **la retención ES la autorización**.
  ///
  /// Las dos puertas preguntan cosas distintas —«¿eres el entrenador?» frente a
  /// «¿sostienes esta hora y sigue viva?»—, y **una sola función cuya
  /// comprobación de permiso depende de su carga es como nació el defecto
  /// origen-contra-llamante de la 028**.
  ///
  /// **No lleva importe.** La cotización es la de la hora, que el servidor lee
  /// de la solicitud y nunca de la entrada (FR-003). Y la hora no puede venir
  /// del cliente a Firestore: `solicitudesDePago` es `allow create: if false`,
  /// porque quien pudiera escribir ahí se emitiría su propio enlace de pago.
  Future<void> pedirElPagoDeUnaCita({
    required String nadadorId,
    required String horaId,
  });
  /// Usa un pago **ya aprobado** en otra hora, sin cobrar nada más (FR-015b).
  ///
  /// Es la primera de las dos salidas de la carrera. **No abre ningún pago**:
  /// la transacción ya aprobada es lo que paga la hora nueva, y por eso elegir
  /// otro horario no le cuesta a la familia un segundo peso. Exigirle pagar de
  /// nuevo mientras su dinero está en el aire sería cobrarle dos veces por una
  /// sesión.
  ///
  /// El servidor comprueba que esa transacción **es suya y está sin resolver**;
  /// la app no se fía de una referencia que venga del cliente.
  Future<bool> usarElPagoEnOtraHora({
    required String nadadorId,
    required String referencia,
    required String horaId,
  });

  /// Pide la devolución de un pago que se quedó sin hora (FR-015c).
  ///
  /// La segunda salida. **No pregunta a dónde mandar el dinero y no guarda
  /// ningún destino** (D5, FR-015e, FR-017a): la devolución va por la pasarela
  /// al mismo método que pagó, que la transacción ya nombra. La app nunca
  /// sostiene una cuenta bancaria ni un dato de tarjeta.
  ///
  /// Lo que sí lleva es **QUÉ PAGO** se devuelve, que es lo único que él
  /// necesita para encontrarlo en la consola de la pasarela.
  Future<void> pedirLaDevolucion({
    required String nadadorId,
    required String referencia,
  });

  /// **Solo el entrenador**: cierra una petición que ya resolvió a mano.
  ///
  /// La devolución la hace él en la pasarela, fuera de la app (D2). Esto es la
  /// contabilidad de que la cerró, y **mientras no la cierre la petición se le
  /// queda delante** (FR-015c): su marca de resuelta ausente es el mecanismo, y
  /// la SC-005b convierte quedarse sin resolver en fallo.
  Future<void> marcarDevolucionResuelta(String peticionId);

  /// Canjea el enlace que abrió el acudiente y registra su autorización.
  ///
  /// **No hace falta haber entrado**: el acudiente no tiene cuenta, y ese es el
  /// punto de todo el mecanismo.
  Future<void> canjear({
    required String token,
    required String nombre,
    required String documento,
    required String calidad,
    required bool esRepresentanteLegal,
    required bool menorFueOido,
    required String versionDelTexto,
  });

  /// Corrige los datos del perfil de quien llama.
  ///
  /// **No es `guardarPerfil`**, y la diferencia no es de estilo. Esa exige la
  /// versión de los términos y escribe `terminos.aceptadaEn` con la hora del
  /// servidor: usarla para corregir un apellido diría que la persona aceptó
  /// hoy la versión vigente, cuando aceptó otra hace un mes y nadie le ha
  /// mostrado la nueva. Eso es falsificar una constancia legal (decisión D5).
  Future<PerfilCorregido> corregirPerfil({
    required String nombre,
    required DateTime fechaNacimiento,
    String? pais,
  });

  /// Suprime los datos personales de quien llama, y su cuenta.
  ///
  /// **Esto no se puede hacer desde el cliente** y por eso está aquí: las
  /// reglas tienen `registros` en `allow delete: if false`, `nadadores` solo lo
  /// escribe el entrenador y `usuarios` no lo escribe nadie.
  /// `DerechosDelTitular.eliminar` existe desde la feature 004 y contra
  /// Firestore nunca pudo funcionar (decisión D6).
  ///
  /// Lo que **no** borra: el registro de que hubo consentimiento, con su fecha.
  /// Es la prueba de que el tratamiento anterior estuvo amparado.
  Future<DatosSuprimidos> suprimirMisDatos();

  /// Cierra una petición de plan: la firma del entrenador (feature 008).
  ///
  /// **Pasa por el servidor y no por el cliente** porque la fecha de la
  /// respuesta y el archivado son suyos: si el cliente pudiera escribirlos, la
  /// fecha sería una declaración de quien llamó, y un cliente que escribe su
  /// propio estado puede aprobarse su propia petición.
  Future<void> cerrarPeticion({
    required String nadadorId,
    required String decision,
    String? planId,
    String? motivo,
  });

  /// Acepta a alguien en su comunidad (feature 012).
  ///
  /// **Pasa por el servidor porque son dos escrituras y tienen que ocurrir
  /// juntas o ninguna**: la pertenencia en la ficha de ella y la solicitud
  /// cerrada. Media aceptación es una nadadora que no pertenece a nadie y que
  /// ya no tiene solicitud que enseñar (garantía F5). Un cliente no puede
  /// prometer eso: pierde la señal entre las dos y no hay forma de saber
  /// después cuál de las mitades llegó.
  ///
  /// Las reglas lo respaldan: `comunidadId` no lo escribe ningún cliente, y
  /// «aceptada» es una palabra que la copia de ella no puede escribir.
  ///
  /// La comunidad **no viaja**: el servidor la saca del token de quien llama.
  /// Si pudiera mandarse, se podría aceptar a alguien en el grupo de otro.
  Future<void> aceptarIngreso({required String nadadorId});

  /// Dice que no, sin motivo escrito.
  ///
  /// **No se le debe una explicación a quien todavía no es su nadadora**, y un
  /// texto libre viajando hasta una desconocida es un problema sin ninguna
  /// ventaja (FR-011). No le impide volver a pedir, aquí o en otro sitio
  /// (FR-012).
  Future<void> rechazarIngreso({required String nadadorId});


  /// Emite una invitación para una ficha suya (feature 028, US2).
  ///
  /// **Pasa por el servidor porque el código lo genera él, nunca el cliente.**
  /// Un código que el cliente elige es un código que el cliente puede adivinar
  /// para otra persona. Devuelve el código para que él lo lea en voz alta.
  ///
  /// `correo` es opcional **y por defecto no va**: el canal de por defecto es el
  /// código en mano, que no guarda ningún dato de contacto de ella. Cuando va,
  /// la dirección vive solo mientras viva esa invitación y se borra al
  /// aceptarse, retirarse o caducar (FR-009c).
  ///
  /// `nadadorId` es un **id de FICHA**. La comunidad no viaja: la saca el
  /// servidor de su token.
  Future<String> emitirInvitacion({
    required String nadadorId,
    String? correo,
  });

  /// Ella canjea el código que le dieron (feature 028, D2).
  ///
  /// **Autenticado, y a propósito NO la forma pública de `canjear`.** Una
  /// invitación puede preceder a su cuenta, pero canjearla no tiene por qué:
  /// ella se da de alta primero y canjea después, así que ningún punto público
  /// escribe jamás una pertenencia. `canjear` y `pagarSuscripcion` son públicos
  /// porque su actor puede no tener cuenta **y no tenerla nunca** —un acudiente
  /// consintiendo, alguien pagando—; una nadadora invitada va a tener cuenta,
  /// que es justo lo que está aceptando.
  ///
  /// Canjear **ata** su cuenta a la ficha que él creó, así que acaba con
  /// exactamente una y no con dos (FR-019).
  Future<void> canjearInvitacion({required String codigo});

  /// Ella acepta una invitación ya estando dentro de la app.
  ///
  /// La otra mitad del canje: quien ya tiene cuenta y ficha atada no necesita
  /// teclear nada. **Dispara el mismo otorgamiento**, que sigue siendo el único
  /// sitio donde se concede una pertenencia (FR-008a).
  Future<void> aceptarInvitacion();

  /// Él la retira (FR-010).
  ///
  /// La deja en `retirada`, que es un dato, y **borra el código y la
  /// dirección**. Borrarla entera quitaría la constancia de que invitó a
  /// alguien.
  Future<void> retirarInvitacion({required String nadadorId});
  /// La saca de su comunidad (feature 012, FR-025).
  ///
  /// **Pasa por el servidor** porque `comunidadId` no lo escribe ningún
  /// cliente, y porque la comunidad se saca del token de quien llama: poder
  /// mandarla sería poder sacar a alguien del grupo de otro entrenador.
  Future<void> sacarDeLaComunidad({required String nadadorId});

  /// Ella se va de la suya.
  ///
  /// **Simétrica con la de arriba, y a propósito**: pertenecer es algo que a
  /// ella le pasa, y una salida que dependiera de que él la acepte sería una
  /// puerta con cerrojo por fuera (garantía F7). No lleva argumentos: quién es
  /// y de dónde sale los lee el servidor de su propia ficha.
  Future<void> salirDeLaComunidad();

  /// Confirma una estructura del mes de demostración, o una edición de ella
  /// (feature 013).
  ///
  /// **Pasa por el servidor porque lo que se guarda es su firma.** Lo que ella
  /// recibe es lo que él aprobó por adelantado, y eso es lo único que mantiene
  /// intacto el principio IV. Una firma que el cliente pueda escribir no es una
  /// firma, y las reglas no pueden comprobar una firma: de ahí que
  /// `estructurasDeDemostracion` sea `allow create: if false` para todo
  /// cliente, **también el suyo** (garantía R2).
  ///
  /// **Quién firma y cuándo no viajan.** El nombre lo lee el servidor de su
  /// ficha y la hora la pone su reloj (garantía S2). Mandarlos sería poder
  /// poner el nombre de otro en el catálogo.
  ///
  /// [reemplazaA] es el identificador de la versión vigente que se edita. Con
  /// él, la versión nueva nace y la anterior se retira **en una transacción**:
  /// media edición no debe poder existir (garantía S6).
  Future<ConfirmacionGuardada> confirmarEstructura({
    required String categoria,
    required String componenteAcentuado,
    required String? faseAtr,
    required String titulo,
    required String paraQueSirve,
    required String estiloObjetivo,
    required String pruebaObjetivo,
    required int diasPorSemana,
    required int duracionSesionMinutos,
    required String versionMetodologia,
    String? reemplazaA,
  });

  /// Empieza un pago de suscripción (feature 020).
  ///
  /// **Pública en el servidor, como `canjear`**: quien paga no tiene cuenta.
  /// Lo que devuelve es a dónde ir a pagar, nunca nada que pueda cobrar, y no
  /// se le manda ningún dato de tarjeta porque la tarjeta se escribe en el
  /// formulario de ellos (FR-010, FR-011).
  Future<DatosDelCheckout> pagarSuscripcion({
    required String token,
    required String nivel,
    required String ciclo,
  });

  /// Cancela **la suya**. El identificador no viaja: lo lee el servidor del
  /// token, porque mandarlo sería poder cancelar la de otra persona.
  Future<void> cancelarSuscripcion();
}

/// Lo que el servidor contesta al corregir un perfil.
class PerfilCorregido {
  const PerfilCorregido({required this.nombre, required this.esMenor});

  final String nombre;

  /// Recalculado en el servidor: corregir la fecha de nacimiento puede
  /// cambiarlo, y la puerta de consentimiento tiene que trabajar sobre algo
  /// que el servidor computó.
  final bool esMenor;
}

/// Lo que se borró, para poder decírselo a quien lo pidió.
class DatosSuprimidos {
  const DatosSuprimidos({
    required this.registrosEliminados,
    required this.asignacionesRetiradas,
    required this.perfilEliminado,
    required this.cuentaEliminada,
  });

  final int registrosEliminados;
  final int asignacionesRetiradas;
  final bool perfilEliminado;
  final bool cuentaEliminada;
}

/// Lo que el servidor contesta al confirmar una estructura (feature 013).
///
/// **No se llama `EstructuraConfirmada`** a propósito: ese nombre ya es de la
/// estructura del macrociclo que él confirma, y data-model.md dice que los dos
/// tipos no se deben confundir. Una estructura de demostración no es una de
/// esas.
class ConfirmacionGuardada {
  const ConfirmacionGuardada({
    required this.id,
    required this.version,
    required this.reemplaza,
  });

  final String id;

  /// 1 la primera vez; N+1 cuando se edita.
  final int version;

  /// Qué versión quedó retirada, o null si no se editó nada.
  final String? reemplaza;
}

/// El cuerpo que espera `confirmarEstructura` en el servidor.
///
/// Función con nombre, como `cuerpoDeCanje` y `cuerpoDeCorreccion`, y por el
/// mismo fallo: **los dobles implementan la interfaz de Dart, no el cable**.
/// Entre lo que esto manda y lo que el servidor desempaqueta no hay nada que
/// comprobara que los nombres coinciden, hasta que una prueba de contrato lee
/// el fuente del servidor y los compara.
///
/// **Sin `confirmadaPor` ni `confirmadaEn`**: su ausencia es el contrato
/// (garantía S2). El servidor los ignoraría de todas formas, y no tener dónde
/// ponerlos es más firme que acordarse de no ponerlos.
Map<String, dynamic> cuerpoDeConfirmacion({
  required String categoria,
  required String componenteAcentuado,
  required String? faseAtr,
  required String titulo,
  required String paraQueSirve,
  required String estiloObjetivo,
  required String pruebaObjetivo,
  required int diasPorSemana,
  required int duracionSesionMinutos,
  required String versionMetodologia,
  required String? reemplazaA,
}) => <String, dynamic>{
  'categoria': categoria,
  'componenteAcentuado': componenteAcentuado,
  'faseAtr': faseAtr,
  'titulo': titulo,
  'paraQueSirve': paraQueSirve,
  'estiloObjetivo': estiloObjetivo,
  'pruebaObjetivo': pruebaObjetivo,
  'diasPorSemana': diasPorSemana,
  'duracionSesionMinutos': duracionSesionMinutos,
  'versionMetodologia': versionMetodologia,
  'reemplazaA': reemplazaA,
};

/// El cuerpo que espera `corregirPerfil` en el servidor.
///
/// Función con nombre, como `cuerpoDeCanje`, para que la prueba de contrato
/// tenga qué comparar contra el fuente del servidor. **Sin
/// `versionDeTerminos`**: su ausencia es el contrato.
Map<String, dynamic> cuerpoDeCorreccion({
  required String nombre,
  required DateTime fechaNacimiento,
  required String? pais,
}) => <String, dynamic>{
  'nombre': nombre,
  // Solo la fecha, sin hora: lo que se guarda es un día, no un instante.
  'fechaNacimiento': fechaNacimiento.toIso8601String().split('T').first,
  'pais': pais,
};

/// El cuerpo que espera `suprimirMisDatos`.
///
/// **Sin a quién borrar**: el uid y el nadadorId salen del token de quien
/// llama. Y `confirmado` es el segundo paso de la confirmación llegando hasta
/// el servidor, para que una llamada suelta no borre nada.
Map<String, dynamic> cuerpoDeSupresion() => <String, dynamic>{
  'confirmado': true,
};

/// El cuerpo que espera `cerrarPeticion` (feature 008).
///
/// **Plano, sin anidar.** La lección de la feature 006: el cliente mandaba
/// los datos del acudiente planos y el servidor los desempaquetaba anidados,
/// con diez pruebas en verde porque los dobles implementan la interfaz y no el
/// cable.
///
/// Lo que **no** lleva: ni `estado`, ni `respondidaEn`, ni `enviadaEn`. Esos
/// los escribe el servidor, porque un cliente que puede escribir su propio
/// estado puede aprobarse su propia petición (P13).
Map<String, dynamic> cuerpoDeCierre({
  required String nadadorId,
  required String decision,
  String? planId,
  String? motivo,
}) => <String, dynamic>{
  'nadadorId': nadadorId,
  // Exactamente «aprobada» o «rechazada». El servidor rechaza cualquier otra
  // cosa: una petición que se queda abierta para siempre por una palabra mal
  // escrita es peor que un error en voz alta.
  'decision': decision,
  // El marcador `?` omite la entrada cuando es nula, que es justo lo que el
  // servidor espera: una aprobación sin motivo y un rechazo sin plan.
  'planId': ?planId,
  'motivo': ?motivo,
};

class OperacionesFirebase implements OperacionesDelServidor {
  OperacionesFirebase({FirebaseFunctions? funciones})
    : _funciones = funciones ?? FirebaseFunctions.instance;

  final FirebaseFunctions _funciones;

  /// Como `SesionFirebase.porOmision`: deja que `main.dart` no nombre nunca a
  /// `cloud_functions`.
  factory OperacionesFirebase.porOmision({
    bool usarEmuladores = false,
    String? host,
    int puertoEmulador = 5001,
  }) {
    final funciones = FirebaseFunctions.instanceFor(
      app: appDeFirebase(usarEmuladores: usarEmuladores),
    );
    if (usarEmuladores) {
      // El host lo decide `hostEmulador`: en el emulador de Android,
      // `localhost` es el propio teléfono emulado y no la máquina que corre
      // los emuladores.
      funciones.useFunctionsEmulator(host ?? hostEmulador, puertoEmulador);
    }
    return OperacionesFirebase(funciones: funciones);
  }

  @override
  Future<PerfilGuardado> guardarPerfil({
    required String nombre,
    required DateTime fechaNacimiento,
    String? categoria,
    String? pais,
    required String versionDeTerminos,
  }) async {
    final respuesta = await _llamar('guardarPerfil', {
      'nombre': nombre,
      // Solo la fecha, sin hora: lo que se guarda es un día, no un instante.
      'fechaNacimiento': fechaNacimiento.toIso8601String().split('T').first,
      // La clave del enum, no su nombre visible: es lo que el servidor
      // valida y lo que las reglas y el catálogo comparan. Escribir aquí
      // «Alto Rendimiento» daría una categoría que no se puede leer.
      'categoria': categoria,
      'pais': pais,
      'versionDeTerminos': versionDeTerminos,
    });

    return PerfilGuardado(
      // Ante la duda, menor: el error de pedir un consentimiento que no hacía
      // falta se arregla; el de no pedirlo, no.
      esMenor: (respuesta?['esMenor'] as bool?) ?? true,
      nadadorId: (respuesta?['nadadorId'] as String?) ?? '',
    );
  }

  @override
  Future<void> pedirConsentimiento({
    required String nadadorId,
    required String canal,
    Set<Alcance> alcances = const {Alcance.datosDeEntrenamiento},
  }) async {
    await _llamar('emitirSolicitud', {
      'nadadorId': nadadorId,
      'canal': canal,
      'alcances': alcances.map((a) => a.clave).toList(),
    });
  }

  @override
  Future<void> pedirElAlcanceDeVideo({
    required String nadadorId,
    required String canal,
  }) async {
    await _llamar('emitirSolicitud', {
      'nadadorId': nadadorId,
      'canal': canal,
      // **Solo vídeo.** Mandar más de uno aquí sería la decisión que la D3
      // rechazó por escrito.
      'alcances': const ['video'],
    });
  }

  @override
  Future<void> pedirElPago({
    required String nadadorId,
    required String canal,
  }) async {
    await _llamar('emitirSolicitudDePago', {
      'nadadorId': nadadorId,
      'canal': canal,
    });
  }
  @override
  Future<void> pedirElPagoDeUnaCita({
    required String nadadorId,
    required String horaId,
  }) async {
    await _llamar('emitirSolicitudDePagoDeUnaCita', {
      'nadadorId': nadadorId,
      'horaId': horaId,
    });
  }
  @override
  Future<bool> usarElPagoEnOtraHora({
    required String nadadorId,
    required String referencia,
    required String horaId,
  }) async {
    final datos = await _llamar('usarElPagoEnOtraHora', {
      'nadadorId': nadadorId,
      'referencia': referencia,
      'horaId': horaId,
    });
    return (datos?['seUso'] as bool?) ?? false;
  }

  @override
  Future<void> pedirLaDevolucion({
    required String nadadorId,
    required String referencia,
  }) async {
    await _llamar('pedirLaDevolucion', {
      'nadadorId': nadadorId,
      'referencia': referencia,
    });
  }

  @override
  Future<void> marcarDevolucionResuelta(String peticionId) async {
    await _llamar('marcarDevolucionResuelta', {'peticionId': peticionId});
  }

  @override
  Future<DatosDelCheckout> pagarSuscripcion({
    required String token,
    required String nivel,
    required String ciclo,
  }) async {
    // **No pasa por `_llamar`**, y es a propósito: `_llamar` aplana todo a
    // `FalloDelServidor` con un mensaje, y aquí la clase de la negativa es
    // justo lo que no se puede perder. El servidor manda las tres apartadas
    // —cupo lleno, enlace que no sirve, fallo— y esta es la única traducción
    // del proyecto que las conserva.
    try {
      // La misma instancia inyectada que usa `_llamar`, para que el
      // emulador valga también aquí.
      final respuesta = await _funciones
          .httpsCallable('pagarSuscripcion')
          .call<Map<String, dynamic>>({
        'token': token,
        'nivel': nivel,
        'ciclo': ciclo,
      });

      final datos = respuesta.data;
      return DatosDelCheckout(
        url: datos['urlDeCheckout'] as String,
        llavePublica: datos['llavePublica'] as String,
        centavos: datos['centavos'] as int,
        moneda: datos['moneda'] as String,
        referencia: datos['referencia'] as String,
        firma: datos['firma'] as String,
        vence: datos['vence'] as String,
        correo: datos['correo'] as String,
      );
    } on FirebaseFunctionsException catch (e) {
      final mensaje = e.message?.trim().isNotEmpty == true
          ? e.message!
          : 'No se pudo empezar el pago. Inténtelo otra vez en un momento.';
      throw PagoRechazado(switch (e.code) {
        // Los códigos los elige el servidor por esto mismo.
        'resource-exhausted' => ClaseDeNegativa.cupoLleno,
        'permission-denied' => ClaseDeNegativa.enlaceInvalido,
        _ => ClaseDeNegativa.fallo,
      }, mensaje);
    } catch (_) {
      throw const PagoRechazado(
        ClaseDeNegativa.fallo,
        'No se pudo conectar. Revise su internet e inténtelo otra vez.',
      );
    }
  }

  @override
  Future<void> cancelarSuscripcion() async {
    await _llamar('cancelarSuscripcion', const <String, dynamic>{});
  }

  @override
  Future<void> canjear({
    required String token,
    required String nombre,
    required String documento,
    required String calidad,
    required bool esRepresentanteLegal,
    required bool menorFueOido,
    required String versionDelTexto,
  }) async {
    await _llamar(
      'canjear',
      cuerpoDeCanje(
        token: token,
        nombre: nombre,
        documento: documento,
        calidad: calidad,
        esRepresentanteLegal: esRepresentanteLegal,
        menorFueOido: menorFueOido,
        versionDelTexto: versionDelTexto,
      ),
    );
  }

  @override
  Future<PerfilCorregido> corregirPerfil({
    required String nombre,
    required DateTime fechaNacimiento,
    String? pais,
  }) async {
    final respuesta = await _llamar(
      'corregirPerfil',
      cuerpoDeCorreccion(
        nombre: nombre,
        fechaNacimiento: fechaNacimiento,
        pais: pais,
      ),
    );

    return PerfilCorregido(
      nombre: (respuesta?['nombre'] as String?) ?? nombre,
      // Ante la duda, menor: el error de pedir un consentimiento que no hacía
      // falta se arregla; el de no pedirlo, no.
      esMenor: (respuesta?['esMenor'] as bool?) ?? true,
    );
  }

  @override
  Future<DatosSuprimidos> suprimirMisDatos() async {
    final respuesta = await _llamar('suprimirMisDatos', cuerpoDeSupresion());

    return DatosSuprimidos(
      registrosEliminados: (respuesta?['registrosEliminados'] as int?) ?? 0,
      asignacionesRetiradas: (respuesta?['asignacionesRetiradas'] as int?) ?? 0,
      perfilEliminado: (respuesta?['perfilEliminado'] as bool?) ?? false,
      cuentaEliminada: (respuesta?['cuentaEliminada'] as bool?) ?? false,
    );
  }

  @override
  Future<void> cerrarPeticion({
    required String nadadorId,
    required String decision,
    String? planId,
    String? motivo,
  }) async {
    await _llamar(
      'cerrarPeticion',
      cuerpoDeCierre(
        nadadorId: nadadorId,
        decision: decision,
        planId: planId,
        motivo: motivo,
      ),
    );
  }

  @override
  Future<void> aceptarIngreso({required String nadadorId}) async {
    // **Solo va el nadadorId.** La comunidad la saca el servidor del token de
    // quien llama: mandarla sería poder aceptar a alguien en el grupo de otro,
    // que es justo la frontera que esta feature construye.
    await _llamar('aceptarIngreso', {'nadadorId': nadadorId});
  }

  @override
  Future<void> rechazarIngreso({required String nadadorId}) async {
    // Y sin motivo. No hay campo donde quepa, ni aquí ni en el servidor, que
    // es más fuerte que acordarse de no mandarlo.
    await _llamar('rechazarIngreso', {'nadadorId': nadadorId});
  }

  @override
  Future<String> emitirInvitacion({
    required String nadadorId,
    String? correo,
  }) async {
    final salida = await _llamar('emitirInvitacion', {
      'nadadorId': nadadorId,
      if (correo != null && correo.isNotEmpty) 'correo': correo,
    });
    return (salida?['codigo'] ?? '') as String;
  }

  @override
  Future<void> canjearInvitacion({required String codigo}) async {
    await _llamar('canjearInvitacion', {'codigo': codigo});
  }

  @override
  Future<void> aceptarInvitacion() async {
    await _llamar('aceptarInvitacion', <String, Object?>{});
  }

  @override
  Future<void> retirarInvitacion({required String nadadorId}) async {
    await _llamar('retirarInvitacion', {'nadadorId': nadadorId});
  }
  @override
  Future<void> sacarDeLaComunidad({required String nadadorId}) async {
    await _llamar('sacarDeLaComunidad', {'nadadorId': nadadorId});
  }

  @override
  Future<void> salirDeLaComunidad() async {
    // Sin argumentos: quién es y de qué comunidad sale los lee el servidor de
    // `usuarios/{uid}` y de su ficha. Mandarlos permitiría sacar a cualquiera.
    await _llamar('salirDeLaComunidad', const {});
  }

  @override
  Future<ConfirmacionGuardada> confirmarEstructura({
    required String categoria,
    required String componenteAcentuado,
    required String? faseAtr,
    required String titulo,
    required String paraQueSirve,
    required String estiloObjetivo,
    required String pruebaObjetivo,
    required int diasPorSemana,
    required int duracionSesionMinutos,
    required String versionMetodologia,
    String? reemplazaA,
  }) async {
    final respuesta = await _llamar(
      'confirmarEstructura',
      cuerpoDeConfirmacion(
        categoria: categoria,
        componenteAcentuado: componenteAcentuado,
        faseAtr: faseAtr,
        titulo: titulo,
        paraQueSirve: paraQueSirve,
        estiloObjetivo: estiloObjetivo,
        pruebaObjetivo: pruebaObjetivo,
        diasPorSemana: diasPorSemana,
        duracionSesionMinutos: duracionSesionMinutos,
        versionMetodologia: versionMetodologia,
        reemplazaA: reemplazaA,
      ),
    );

    final id = (respuesta?['id'] as String?) ?? '';
    if (id.isEmpty) {
      // **No se inventa un identificador.** Una confirmación sin identificador
      // no se puede editar después, y decir que se guardó sería mentir sobre
      // lo único que importa aquí.
      throw const FalloDelServidor(
        'Se guardó algo pero el servidor no dijo qué. Vuelve a abrir el '
        'catálogo para ver cómo quedó.',
      );
    }
    return ConfirmacionGuardada(
      id: id,
      version: (respuesta?['version'] as num?)?.toInt() ?? 1,
      reemplaza: respuesta?['reemplaza'] as String?,
    );
  }

  Future<Map<String, dynamic>?> _llamar(
    String nombre,
    Map<String, dynamic> datos,
  ) async {
    try {
      final resultado = await _funciones.httpsCallable(nombre).call(datos);
      final devuelto = resultado.data;
      return devuelto is Map ? Map<String, dynamic>.from(devuelto) : null;
    } on FirebaseFunctionsException catch (e) {
      // El servidor ya manda sus mensajes en español y pensados para quien los
      // lee. Si no hubiera, se dice algo útil en lugar de un código.
      throw FalloDelServidor(
        e.message?.trim().isNotEmpty == true
            ? e.message!
            : 'No se pudo completar. Inténtalo otra vez en un momento.',
      );
    } catch (_) {
      // Sin red, sin servidor, o cualquier otra cosa. Lo que importa es que
      // quien lo lee sepa que no es culpa suya.
      throw const FalloDelServidor(
        'No se pudo conectar. Revisa tu internet e inténtalo otra vez.',
      );
    }
  }
}
