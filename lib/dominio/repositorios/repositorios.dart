/// Interfaces que el dominio declara y la capa de datos implementa.
///
/// Contrato: `specs/001-editor-planes-auditoria/contracts/almacenamiento.md`.
///
/// **Ninguna firma menciona tipos de Firestore.** Los errores se expresan como
/// resultados del dominio, no como excepciones de la librería de datos.
library;

import 'package:natacion_app/dominio/comunidad/comunidad.dart';
import 'package:natacion_app/dominio/comunidad/solicitud_de_ingreso.dart';
import 'package:natacion_app/dominio/analisis/peticion_de_feedback.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/demostracion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/entidades/asignacion.dart';
import 'package:natacion_app/dominio/entidades/envio_pendiente.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/macrociclo/macrociclo.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/peticiones/peticion.dart';
import 'package:natacion_app/dominio/notacion/glosario.dart';

/// Fallo al acceder a los datos, expresado en términos del dominio.
class FalloDeDatos implements Exception {
  const FalloDeDatos(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Por qué no se borra este plan, en una frase.
///
/// **Función suelta y no un método**, porque las dos implementaciones
/// `implements` esta interfaz y en Dart eso no hereda cuerpos: un método con
/// cuerpo aquí obligaría a copiar la frase en las dos, y dos copias de una
/// explicación son dos explicaciones que pueden empezar a decir cosas
/// distintas.
/// ## Por qué ya no hay dos ramas (T053 de la 023)
///
/// Tenía una segunda: «un plan firmado o entregado no se borra». Desde su
/// hallazgo 5 sí se borra, así que esa frase dejó de negar nada y pasó a ser un
/// aviso que sobrevivió a su verdad. Una de esas es una mentira que cuenta la
/// app, y es peor que el silencio: manda al entrenador a buscar un permiso que
/// ya tiene.
///
/// Queda el único motivo que de verdad impide borrar: que el plan sea un bloque
/// de un macrociclo que lo señala.
String noSeBorra(Plan plan) =>
    'Este plan es un bloque de un macrociclo: se quita desde su macrociclo, '
    'no desde aquí.';

abstract class RepositorioPlanes {
  Future<Plan?> obtener(String id);

  Future<List<Plan>> listar({Categoria? categoria, EstadoPlan? estado});

  /// Guarda un borrador. Devuelve el identificador asignado.
  Future<String> guardarBorrador(Plan plan);

  /// Guarda un plan ya aprobado, con su instantánea de auditoría.
  Future<void> guardarAprobado(Plan plan, Map<String, dynamic> auditoria);

  /// Mueve un plan firmado a publicado. **Firmar no es entregar.**
  ///
  /// Es su propio método y no un `guardarAprobado` con el estado cambiado,
  /// porque **entregar solo puede tocar el estado**. Lo firmado es inmutable
  /// (FR-025) y la regla de Firestore acepta la entrega únicamente cuando el
  /// diff afecta a `estado` y a nada más.
  ///
  /// Se entregaba con `guardarAprobado`, que reescribe el documento entero
  /// —incluida la instantánea de auditoría— y por tanto cambia más de un
  /// campo. La regla lo rechazaba y entregar fallaba con «The caller does not
  /// have permission to execute the specified operation». Lo encontró el
  /// recorrido C8 de la feature 009; afecta igual a la entrega de la 007.
  Future<void> publicar(String id);

  /// Crea una versión nueva en borrador desde un plan aprobado (FR-025).
  Future<Plan> crearVersionDesde(String idAprobado);

  /// Borra un plan, **con sus sesiones**.
  ///
  /// Solo si `Plan.sePuedeBorrar`: un borrador que no sea mesociclo de un
  /// macrociclo. Quien llama no decide eso —lo decide el plan— y aquí se
  /// vuelve a comprobar contra lo guardado: la pantalla no ofrece lo que esto
  /// va a rechazar, y esto no se fía de la pantalla.
  ///
  /// Las sesiones van antes que el documento. Firestore no borra en cascada, y
  /// un plan borrado con su subcolección viva deja documentos sin padre que
  /// nadie lee y nada cuenta.
  Future<void> borrar(String id);

  /// Exporta el plan completo en un formato legible sin la app (FR-031).
  Future<Map<String, dynamic>> exportar(String id);
}

/// Los macrociclos: el nivel de encima del plan (feature 009).
///
/// **No hay `RepositorioMesociclos`.** Un mesociclo es un `Plan`, así que lo
/// guarda y lo versiona `RepositorioPlanes`, con el ciclo de vida y el linaje
/// que ya tiene probados desde la feature 001 (decisión D1).
///
/// Lo que el nadador puede hacer aquí es **leer el suyo**. Un macrociclo es
/// trabajo del entrenador y nada de él es del nadador para cambiarlo, así que
/// esta interfaz no ofrece ninguna escritura que un dispositivo de nadador
/// pueda llamar, y las reglas lo comprueban aparte.
///
/// Contrato: `specs/009-plan-progression/contracts/macrociclo_y_progresion.md`.
abstract class RepositorioMacrociclos {
  Future<Macrociclo?> obtener(String id);

  /// Los que ya se le **entregaron** a un nadador, del más reciente al más
  /// antiguo.
  ///
  /// **Entregados, no todos.** Es lo único que un nadador puede leer, y la
  /// regla de Firestore lo exige como parte de la consulta: una que no diga
  /// «entregado» no se puede demostrar contra la regla y el servidor la
  /// rechaza entera. Si algún día el entrenador necesita ver los borradores
  /// de un nadador, eso es otra pregunta y lleva otro método: dejar que esta
  /// los devuelva volvería a romper la pantalla de la nadadora.
  Future<List<Macrociclo>> deNadador(String nadadorId);

  /// Qué macrociclo tiene cada nadador: `nadadorId` -> `macrocicloId`.
  ///
  /// **Una sola consulta**, como `nadadoresConRegistros` de la feature 008 y
  /// por lo mismo: la lista de nadadores la pinta el entrenador, y preguntar
  /// ficha por ficha serían N lecturas para dibujar una pantalla.
  ///
  /// Es del entrenador: la regla le deja leer los macrociclos de su
  /// comunidad, y a un nadador solo el suyo y entregado.
  ///
  /// Si un nadador tuviera más de uno, gana **el de la competencia más
  /// próxima**, que es con el que está trabajando.
  ///
  /// **Y se queda, aunque desde la 017 solo deba haber uno vivo** (FR-018).
  /// Pedir otro ofrece reemplazar el que haya, así que en teoría este
  /// desempate no se usa nunca más. En la práctica hay datos de antes de esa
  /// regla, y pueden tener varios: borrarlo haría que leerlos se rompiera o
  /// eligiera al azar. Una regla nueva no cambia lo que ya está escrito.
  ///
  /// **Esta es además la lectura que ve borradores**, y por eso FR-018 no
  /// necesitó método nuevo: no filtra por estado, a propósito, porque el
  /// entrenador tiene que poder volver a uno que firmó y no entregó. La otra,
  /// `deNadador`, sí filtra y no debe dejar de hacerlo.
  Future<Map<String, String>> macrocicloPorNadador();

  /// Guarda un borrador. Devuelve el identificador asignado.
  Future<String> guardarBorrador(Macrociclo macrociclo);

  /// Guarda un macrociclo ya firmado, con su instantánea de auditoría.
  ///
  /// La instantánea viaja aquí por la misma razón que en los planes: la
  /// auditoría de la sección 16 es parte de lo que se firmó, no un informe
  /// aparte que se pueda perder.
  Future<void> guardarAprobado(
    Macrociclo macrociclo,
    Map<String, dynamic> auditoria,
  );

  /// Mueve el macrociclo a publicado. **Firmar no es entregar.**
  Future<void> publicar(String id);

  /// Apunta el macrociclo entregado a las versiones nuevas de sus mesociclos y
  /// deja el aviso para el nadador (M31, M32).
  ///
  /// Es **una escritura** por reajuste, por muchos mesociclos que haya movido:
  /// de ahí que el nadador se entere una vez. Y es la única escritura que se
  /// permite sobre un macrociclo entregado, porque el reajuste es un acto del
  /// entrenador sobre lo que ya entregó: no cambia lo que firmó, cambia a qué
  /// versión apunta.
  Future<void> anunciarElReajuste(
    String id, {
    required List<String> mesociclos,
    required ReajusteAnunciado aviso,
  });

  /// Exporta el macrociclo completo en un formato legible sin la app.
  Future<Map<String, dynamic>> exportar(String id);
}

abstract class RepositorioSesiones {
  Future<List<Sesion>> obtenerDePlan(String planId);

  Future<String> guardar(String planId, Sesion sesion);

  Future<void> eliminar(String planId, String sesionId);
}

abstract class RepositorioNadadores {
  Future<Nadador?> obtener(String id);

  Future<List<Nadador>> listar();

  Future<String> guardar(Nadador nadador);

  Future<void> eliminar(String id);

  Future<Map<String, dynamic>> exportar(String id);
}

abstract class RepositorioBiblioteca {
  Future<Biblioteca> cargar();
}

/// Los términos que **él** ha aclarado (feature 025).
///
/// **La casa ya existía y no tenía puerta.** `TerminoGlosario` y
/// `Glosario(incorporados:)` están en
/// `lib/dominio/notacion/glosario.dart` desde la feature 002, con su
/// búsqueda normalizada y su `incorporar()` ya escritos. Lo que no existía
/// era nadie que los guardara ni los leyera: buscar `incorporados` en todo
/// `lib/` y `test/` fuera de ese archivo no devolvía nada. Es el defecto
/// recurrente de este proyecto en su forma más callada —una casa a la que
/// nadie escribe— y esto es la puerta, no una casa nueva.
///
/// **Local, no en memoria.** Lo que él aclare tiene que seguir ahí al
/// cerrar la pantalla, y ella lee al borde de la piscina sin señal
/// (FR-007). La firma de la 023 parecía guardada y no lo estaba.
abstract class RepositorioGlosario {
  /// Todo lo aclarado, para construir un [Glosario] con ello.
  Future<List<TerminoGlosario>> listar();

  /// Guarda una aclaración suya. **Nunca una que componga la app**: el
  /// principio IV reserva la metodología para él.
  Future<void> guardar(TerminoGlosario termino);
}

/// A quién se le entregó cada plan (feature 004).
///
/// Las asignaciones viven aparte del plan a propósito: un plan aprobado es
/// inmutable, y las reglas de acceso comprueban el consentimiento de **un**
/// nadador por escritura. Ver `lib/dominio/entidades/asignacion.dart`.
abstract class RepositorioAsignaciones {
  Future<List<Asignacion>> listar();

  Future<List<Asignacion>> deNadador(String nadadorId);

  Future<List<Asignacion>> dePlan(String planId);

  /// Entrega el plan a un nadador.
  ///
  /// El servidor comprueba su consentimiento. Si no lo tiene, esto falla, y
  /// falla a propósito: es la puerta de publicación (FR-013).
  Future<void> asignar(Asignacion asignacion);

  /// Retira un plan a un nadador.
  ///
  /// **No borra sus registros**: lo que el nadador ya envió es suyo.
  Future<void> retirar(String planId, String nadadorId);
}

/// Los registros que el nadador escribe sobre sus sesiones (feature 003).
///
/// `guardar` escribe **primero en local** y encola el envío después. Ese orden
/// es la feature: si escribiera primero en el servidor, un nadador sin red
/// perdería lo escrito, que es justo lo que FR-019 prohíbe.
abstract class RepositorioRegistros {
  Future<RegistroDeSesion?> obtener(String registroId);

  Future<List<RegistroDeSesion>> obtenerDePlan(String nadadorId, String planId);

  /// Guarda en el dispositivo. **No consulta la red y no puede fallar por su
  /// causa** (garantía G1 del contrato de sincronización).
  Future<void> guardar(RegistroDeSesion registro);

  /// Exporta los registros de un nadador en formato legible (FR-024).
  Future<Map<String, dynamic>> exportar(String nadadorId);

  /// Borra todos los registros de un nadador (FR-024, principio V).
  Future<void> eliminarDe(String nadadorId);

  /// Qué planes ha respondido cada nadador. **Una consulta, no una por
  /// nadador.**
  ///
  /// Entra en la feature 007 para que el resumen del entrenador pueda contar
  /// los planes «en uso» —publicados, asignados, y con algún registro de su
  /// nadador— sin preguntar nadador por nadador (decisión D10).
  ///
  /// **Devolvía solo quiénes, y por eso el conteo mentía** (feature 027).
  /// Contestar una sesión del mes de demostración sella el registro con el
  /// identificador de plan de la nadadora —el del mes es el suyo, así que el
  /// del plan también—, y como aquí se tiraba el plan, un plan que el
  /// entrenador entregó se contaba «en uso» por un mes que él no escribió. El
  /// dominio no puede filtrar por algo que esta consulta descartó, así que se
  /// arregla aquí y no más abajo.
  ///
  /// **Y no cuesta una lectura más.** La consulta ya trae el documento entero
  /// y ya le saca `nadadorId`; `planId` está en ese mismo documento. Sigue
  /// siendo una consulta por lote de 30, y volver a preguntar nadador por
  /// nadador sería la regresión de D10.
  ///
  /// Invariante: quien tiene registros aparece con **al menos un** plan. Quien
  /// no tiene ninguno **no aparece** —ausente, nunca mapeado a un conjunto
  /// vacío—.
  Future<Map<String, Set<String>>> nadadoresConRegistros();
}

/// Lo que un nadador le pide a su entrenador que mire (feature 010, US4).
///
/// **El nadador escribe su pregunta; el entrenador solo escribe «la vi».** No
/// hay un `guardar` general para los dos: hay `guardar`, que es lo que hace
/// un dispositivo de nadador, y `marcarVista`, que es la única escritura del
/// entrenador. Es la misma reparticion que los registros desde la feature
/// 004: lo que el nadador dice es suyo.
///
/// `guardar` escribe **primero en el dispositivo** y encola el envío después,
/// como los registros (garantía G1). Si escribiera primero en el servidor, un
/// nadador al borde de la piscina sin señal no podría preguntar, que es justo
/// el momento en que querría hacerlo.
///
/// Contrato: `specs/010-analysis-and-feedback/contracts/lectura_y_peticion.md`.
abstract class RepositorioPeticionesDeFeedback {
  /// Las de un nadador. Vacía si no ha pedido nada.
  Future<List<PeticionDeFeedback>> deNadador(String nadadorId);

  /// Las de un plan concreto, que es como las lee el entrenador.
  ///
  /// **Filtra por los dos**, nadador y plan, y el segundo filtro no es
  /// redundante: una consulta de Firestore se demuestra por sus filtros, y
  /// esa es la lección que la feature 009 pagó dos veces —siete reglas en
  /// verde sobre una colección y ninguna sobre la consulta que la app hace de
  /// verdad.
  Future<List<PeticionDeFeedback>> deNadadorEnPlan(
    String nadadorId,
    String planId,
  );

  /// Guarda la petición. **No consulta la red y no puede fallar por su causa.**
  Future<void> guardar(PeticionDeFeedback peticion);

  /// El entrenador la marca vista. **Su única escritura aquí**: el servidor
  /// rechaza cualquier cosa más ancha, así que un cliente que lo intentara
  /// sería rechazado en lugar de permitido en silencio.
  Future<void> marcarVista(String peticionId, DateTime cuando);
}

/// La bandeja de salida: lo que sostiene la promesa de que nada se pierde.
///
/// Contrato completo en
/// `specs/003-consumo-del-nadador/contracts/sincronizacion.md`.
abstract class BandejaDeSalida {
  Future<void> encolar(String registroId);

  Future<List<EnvioPendiente>> pendientes();

  Future<EnvioPendiente?> estadoDe(String registroId);

  Future<void> actualizar(EnvioPendiente envio);
}

/// Si hay red, para saber cuándo reintentar.
///
/// Es una interfaz del dominio para que la bandeja no conozca el mecanismo de
/// detección (principio II).
abstract class EstadoDeRed {
  Future<bool> hayConexion();

  /// Emite cada vez que la conectividad cambia.
  Stream<bool> get cambios;
}

/// Envía un registro a su destino. Lo implementa la capa de datos.
abstract class EnvioDeRegistros {
  /// Devuelve la hora del servidor al aceptar el registro.
  ///
  /// Lanza si no se pudo enviar: la bandeja lo traduce a un reintento.
  Future<DateTime> enviar(RegistroDeSesion registro);
}

/// No se pudo entrar, con un mensaje que se le puede enseñar a alguien.
///
/// Es del dominio y no del proveedor a propósito: la pantalla de acceso no
/// tiene por qué saber qué códigos de error devuelve Firebase.
class FalloDeAcceso implements Exception {
  const FalloDeAcceso(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Quién está usando la app (feature 004).
///
/// El dominio no sabe que existe Firebase: habla de [Cuenta] y de `Rol`. La
/// implementación vive en `lib/datos/auth/sesion_firebase.dart`, que es el
/// único archivo del proyecto que puede importar `firebase_auth`, y la prueba
/// de frontera lo vigila.
///
/// Contrato: `specs/004-cuentas-y-consentimiento/contracts/cuentas_y_roles.md`.
abstract class Identidad {
  /// En qué punto está la identidad: sin sesión, con cuenta lista, o con
  /// sesión pero sin rol asignado todavía.
  Future<EstadoDeCuenta> actual();

  /// Entra con una cuenta que ya existe.
  ///
  /// Lanza [FalloDeAcceso] con un mensaje que se le puede enseñar a alguien.
  Future<void> entrar({required String correo, required String clave});

  /// Crea una cuenta. **Nace siempre como nadador** (garantía A2): el rol de
  /// entrenador no se concede por registrarse.
  Future<void> crearCuenta({required String correo, required String clave});

  /// Emite cada vez que la sesión cambia: entra, sale o caduca.
  Stream<EstadoDeCuenta> get cambios;

  /// Cierra la sesión y **no deja en el dispositivo datos del nadador
  /// anterior** (garantía A7): ni la caché de lectura ni lo guardado en local.
  ///
  /// No es una cortesía. El grupo son hermanos que comparten teléfono.
  Future<void> cerrarSesion();

  /// Pide por correo el cambio de contraseña de quien está dentro.
  ///
  /// **Por correo y no en una pantalla** (decisión D9, garantía H30). Un
  /// formulario que pide la contraseña nueva sin comprobar quién la escribe
  /// deja que cualquiera con el teléfono desbloqueado se quede con la cuenta, y
  /// el teléfono lo comparten hermanos. El correo ya está verificado desde el
  /// alta.
  Future<void> pedirCambioDeClave();
}

/// Las peticiones de plan de los nadadores (feature 008).
///
/// **El nadador solo manda; el estado lo escribe el servidor.** Por eso aquí
/// no hay un `guardar` general: hay `enviar`, que es lo único que un
/// dispositivo de nadador puede hacer, y `cerrar`, que pasa por el servidor.
/// Un cliente que pudiera escribir su propio estado podría aprobarse su propia
/// petición.
///
/// Contrato: `specs/008-swimmer-request/contracts/peticion_de_plan.md`.
abstract class RepositorioPeticiones {
  /// La petición abierta de este nadador, si tiene una. Nula si no.
  Future<PeticionDePlan?> miPeticion(String nadadorId);

  /// Lo que le llegó al entrenador. Lectura: la cola no se escribe mirándola.
  Future<List<PeticionDePlan>> cola();

  /// Manda una petición nueva. Falla si ya hay una abierta de ese nadador, y
  /// **lo comprueban las reglas**, no esta implementación.
  Future<void> enviar({
    required String nadadorId,
    required RespuestasDePeticion respuestas,
  });

  /// El entrenador la abre: pasa a `enRevision`. Lo mueve él y nadie más.
  Future<void> marcarEnRevision(String nadadorId);
}

/// Las comunidades: el letrero que una nadadora ve antes de pertenecer a nada.
///
/// Contrato: `specs/012-coach-swimmer-link/contracts/la-frontera.md`.
abstract class RepositorioComunidades {
  /// La de este entrenador, si ya la nombró. Nula si todavía no.
  Future<Comunidad?> deEntrenador(String entrenadorId);

  /// Una por su identificador, para cuando solo se tiene ese.
  Future<Comunidad?> obtener(String comunidadId);

  /// Las que se le pueden ofrecer a quien está creando su cuenta.
  ///
  /// **Vacía es una respuesta**, y la pantalla la dice en vez de ofrecer una
  /// lista en blanco (FR-006).
  Future<List<Comunidad>> lasQueSePuedenOfrecer();

  /// La crea o le cambia el nombre. Solo su entrenador.
  Future<void> guardar(Comunidad comunidad);
}

/// Las solicitudes de ingreso.
///
/// **Resolverlas no está aquí.** Aceptar escribe además la pertenencia, y las
/// dos cosas tienen que pasar juntas o ninguna, así que eso es un acto del
/// servidor y no de un cliente en un teléfono (research D4).
abstract class RepositorioSolicitudes {
  /// La de esta nadadora, si tiene alguna sin resolver. Nula si no.
  Future<SolicitudDeIngreso?> laMia(String nadadorId);

  /// Las que esperan en esta comunidad. **Consulta filtrada por comunidad**:
  /// una consulta se demuestra por sus filtros, no documento a documento.
  Future<List<SolicitudDeIngreso>> lasQueEsperanEn(String comunidadId);

  /// Pide entrar. Si ya había una esperando en otro sitio, aquella se retira:
  /// una nadadora tiene como mucho una esperando (FR-008).
  Future<void> pedir(SolicitudDeIngreso solicitud);

  /// Ella se arrepiente, antes de que contesten.
  Future<void> retirar(String nadadorId, String comunidadId);
}

/// **El servidor no contestó, y no se sabe qué pasó.**
///
/// No es un fallo y no se le puede decir como si lo fuera. Una escritura
/// puede estar en la cola del SDK y llegar más tarde, así que lo único cierto
/// es que no se sabe: ni se afirma que se guardó ni que no (FR-024). Es la
/// tercera respuesta que las features 003 y 011 ya tuvieron que inventar.
class SinRespuestaDelServidor implements Exception {
  const SinRespuestaDelServidor(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Ya tiene su mes de demostración, y es uno y solo uno (FR-033).
///
/// **Lleva con qué explicárselo.** Una negativa que no se puede explicar acaba
/// siendo un botón gris, y FR-021 pide que la negativa diga por qué.
///
/// La regla de Firestore hace cumplir lo mismo por su cuenta —el identificador
/// del documento es ella, así que un `create` contra uno que ya existe falla
/// por definición—. El trabajo de esto es explicarlo, no ser el guardia.
class YaTieneSuMes implements Exception {
  const YaTieneSuMes({required this.estructuraId, required this.empezo});

  /// Cuál eligió, para poder llevarla a él en lugar de solo negarse.
  final String estructuraId;
  final DateTime empezo;

  @override
  String toString() =>
      'ya eligió su mes de demostración el '
      '${empezo.day}/${empezo.month}/${empezo.year}';
}

/// El mes de demostración: el catálogo que él confirmó y el mes que ella tiene.
///
/// **Generar no está aquí.** El mes se compone en el dispositivo de ella, con
/// `armarElMes`, que es una función pura del dominio: la metodología no va al
/// servidor (principio II) y SC-007 exige que a una menor sin autorización no
/// le salga ni un campo (decisión D1).
///
/// Contrato: `specs/013-demo-month/contracts/la-demostracion.md`.
abstract class RepositorioDemostracion {
  /// El catálogo vigente de una categoría. **Tres estados, no dos.**
  ///
  /// NUNCA devuelve una lista vacía para decir «no se pudo leer» (garantía D2,
  /// FR-005). Es el defecto que este proyecto ya pagó cuatro veces.
  Future<CatalogoDeDemostracion> catalogoDe(Categoria categoria);

  /// El mes de esta nadadora, si lo tiene.
  ///
  /// **`null` significa que no lo tiene, nunca «no se pudo averiguar»**: ante
  /// un fallo de lectura **lanza** (garantía D4). Devolver `null` ahí le
  /// ofrecería un segundo mes a quien ya tiene uno, que es la misma confusión
  /// con otro disfraz.
  Future<MesDeDemostracion?> elMioDe(String nadadorId);

  /// Guarda el mes recién armado. Es la única escritura, y ocurre una vez.
  ///
  /// Si ya existe uno, lanza [YaTieneSuMes] y **no escribe nada** (garantía
  /// D5).
  Future<void> guardarElMes(MesDeDemostracion mes);
}
