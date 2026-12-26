/// Estado de lo que el nadador ve y escribe.
///
/// Mantiene el perfil activo, su plan publicado, sus registros y si queda algo
/// por enviar. **Todo lo que lee sale del almacenamiento local o de la caché**:
/// consultar el plan, la sesión del día y el progreso nunca espera a la red
/// (FR-005).
library;

import 'dart:async';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/dominio/encuentro/encuentro.dart';
import 'package:natacion_app/dominio/encuentro/reservar_un_encuentro.dart';

import 'package:flutter/foundation.dart';
import 'package:natacion_app/dominio/comunidad/membresia.dart';
import 'package:natacion_app/dominio/consentimiento/puerta.dart';
import 'package:natacion_app/ui/nadador/resultado_de_pedir_el_alcance.dart';
import 'package:natacion_app/dominio/video/guardar_un_video.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/demostracion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/que_toca_hoy.dart';
import 'package:natacion_app/ui/nadador/resultado_de_elegir.dart';
import 'package:natacion_app/dominio/calculo/progreso_nadador.dart';
import 'package:natacion_app/dominio/calculo/sesion_del_dia.dart';
import 'package:natacion_app/datos/peticiones/peticiones_de_las_dos_partes.dart';
import 'package:natacion_app/dominio/analisis/peticion_de_feedback.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/lectura/lectura.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';
import 'package:natacion_app/dominio/macrociclo/puede_marcarse.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/dominio/sincronizacion/bandeja_salida.dart';

class EstadoNadador extends ChangeNotifier {
  EstadoNadador({
    required this.sincronizador,
    DateTime Function()? reloj,
    this.peticiones,
    this.demostracion,
    this.biblioteca,
    this.versionMetodologia,
    this.puerta,
    this.puertaDeVideo,
    this.mandarUnVideo,
    List<PlazaDeEncuentro> plazasDeEncuentro = const [],
    PlazaDeEncuentro? miEncuentro,
    ResultadoDeReservar? porQueNoPuedeReservar,
    this.alReservarElEncuentro,
    List<HoraAbierta> horasAbiertas = const [],
    CitaPresencial? miCita,
    this.alPedirLaHora,
    this.alTrasladarLaCita,
    this.alEscogerOtroHorario,
    this.alPedirLaDevolucion,

    this.alSoltarLaPlaza,
    this.recuperarElVideoPerdido,
    this.pedirAlcance,
    // **`prefer_initializing_formals` se suprime con su razón.** El lint pide
    // `this._plazasDeEncuentro`, que convertiría el parámetro en `_plazas…:` y
    // obligaría a escribir el nombre privado en cada sitio que construye este
    // estado. El nombre público es el contrato; que el campo sea privado y
    // mutable es asunto de aquí dentro, y lo es para que lo que el HUB lee
    // después pueda entrar.
    // ignore_for_file: prefer_initializing_formals
  }) : _plazasDeEncuentro = plazasDeEncuentro,
       _miEncuentro = miEncuentro,
       _porQueNoPuedeReservar = porQueNoPuedeReservar,
       _horasAbiertas = horasAbiertas,
       _miCita = miCita,
       _ahora = reloj ?? DateTime.now;

  final Sincronizador sincronizador;
  final DateTime Function() _ahora;

  /// Hoy, como lo ve este estado. Las pantallas lo necesitan para saber si una
  /// sesión ya pasó, y tomarlo de `DateTime.now()` dentro de un widget es lo
  /// que dejó cuatro pruebas del HUB poniéndose rojas solas en la feature 007.
  DateTime get ahora => _ahora();

  /// Las peticiones de feedback que ella puede mandar (feature 010, US4).
  ///
  /// **Nulo sin servidor**: no hay a quién pedirle nada ni dónde guardarlo, y
  /// la pantalla calla en lugar de ofrecer un botón que no puede terminar lo
  /// que empieza (H12).
  final RepositorioPeticionesDeFeedback? peticiones;

  Nadador? _nadador;
  Plan? _plan;
  List<RegistroDeSesion> _registros = const [];
  bool _hayPendientes = false;
  DateTime? _ultimaSincronizacion;

  Nadador? get nadador => _nadador;

  /// Cuál de sus planes manda hoy. **La única decisión, y vive en un sitio.**
  ///
  /// Decisión D8 y FR-036. Ella puede tener las dos cosas —su mes de prueba y
  /// el plan que su entrenador publicó al aceptarla— y la respuesta tiene que
  /// ser idéntica en cada lectura. Lo es porque `quePlanToca` es una función
  /// pura **y porque se llama desde aquí y de ningún otro sitio**: las cuatro
  /// pantallas que pueden mostrar una sesión leen este estado, así que ninguna
  /// puede olvidarse de preguntar.
  ///
  /// Esto reemplazó un `_plan ?? _miMes?.plan`, que daba la respuesta correcta
  /// en los dos casos fáciles y la equivocada en el que importa: con un plan
  /// suyo que ya terminó y un mes de prueba corriendo, le enseñaba el plan
  /// terminado.
  QueToca get queLeTocaHoy =>
      quePlanToca(delEntrenador: _plan, demostracion: _miMes, hoy: _ahora());

  /// El plan que hay que mirar: el que [queLeTocaHoy] decida.
  ///
  /// Aquí es donde la feature 013 se vuelve verdad para ella. Sin esto, elegir
  /// su mes no cambiaría ni una pantalla: las cuatro que le dicen que no tiene
  /// plan miran esto, y su mes estaría guardado y no se vería.
  Plan? get plan => queLeTocaHoy.plan;

  /// Si lo que entrena ahora mismo es su mes de prueba (FR-003).
  ///
  /// **Sale de la respuesta de la regla, no del mes.** Preguntarle a `_miMes`
  /// si existe daría «sí» también cuando manda el plan de su entrenador —el
  /// mes se conserva en los cuatro casos del sealed, por FR-035—, que es
  /// justo el caso donde la marca estaría mintiendo. Lo que decide es cuál de
  /// los cuatro contestó `quePlanToca`, y preguntarlo en otro sitio sería la
  /// segunda regla que este proyecto ya pagó en la feature 009.
  bool get loQueEntrenaEsElMesDePrueba => switch (queLeTocaHoy) {
    ElDeDemostracion() || ElDeDemostracionVencido() => true,
    ElDelEntrenador() || Nada() => false,
  };

  /// Si lo que está mirando es un mes de prueba ya vencido.
  ///
  /// Su propio caso y no «no hay plan»: aquí hay un plan y hay lo que ella
  /// anotó, y FR-030 dice que lo siga viendo.
  bool get suMesYaVencio => queLeTocaHoy is ElDeDemostracionVencido;
  List<RegistroDeSesion> get registros => List.unmodifiable(_registros);

  /// Si queda algo por enviar, para pintar el aviso.
  bool get hayPendientes => _hayPendientes;

  bool? _loSuyoPuedeSalir;

  /// Si lo que ella anota puede salir del teléfono.
  ///
  /// **Nulo es «todavía no se sabe»**, y entonces no se afirma nada: ni que
  /// está esperando a su acudiente ni que no. Es la misma regla que `dondeEsta`
  /// y por la misma razón.
  bool? get loSuyoPuedeSalir => _loSuyoPuedeSalir;

  /// Si lo que tiene pendiente está esperando a su acudiente y no a la red.
  ///
  /// Lo que decide **qué se le dice**: con la puerta cerrada, «queda algo tuyo
  /// por enviar» es cierto y es inútil, porque no hay nada que ella pueda
  /// hacer con esa frase.
  bool get esperaASuAcudiente => _loSuyoPuedeSalir == false;

  /// Vuelve a preguntarle a la puerta. Barato: responde desde la caché.
  Future<void> mirarSiLoSuyoPuedeSalir() async {
    final guardia = puerta;
    final ella = _nadador;
    if (guardia == null || ella == null) return;

    try {
      _loSuyoPuedeSalir = await guardia.puedeSalir(ella.id ?? '');
    } on Object {
      // Ante la duda no se afirma nada: nulo es «no se sabe».
      _loSuyoPuedeSalir = null;
    }
    notifyListeners();
  }

  /// Cuándo se sincronizó por última vez.
  ///
  /// Sale de la decisión D1 y la especificación no lo pedía: la lectura sin
  /// conexión solo cubre lo ya descargado, así que el nadador tiene derecho a
  /// saber si lo que está leyendo está al día.
  DateTime? get ultimaSincronizacion => _ultimaSincronizacion;

  /// Lo que le toca hoy. Nunca una pantalla vacía (FR-002).
  QueTocaHoy get hoy {
    final actual = plan;
    if (actual == null) return const SinSesionesPorDelante();
    return queTocaHoy(actual, _ahora());
  }

  /// La siguiente sesión después de hoy, si queda alguna.
  ///
  /// **Hallazgo 8 del recorrido de la PWA.** Marcar la sesión de hoy dejaba la
  /// pantalla igual, con el mismo formulario y el mismo botón de marcar: nada
  /// decía que ya estaba hecho ni cuándo es la próxima. Esto es lo que la
  /// pantalla necesita para pasar página, y la fecha sale de la sesión.
  Sesion? get laQueViene {
    final actual = plan;
    if (actual == null) return null;
    return laSesionQueViene(actual, _ahora());
  }

  /// En qué estado está la lectura de su plan.
  ///
  /// **«Todavía no sé» no es «no hay».** Esto era un `ProgresoDelNadador?`, y
  /// el nulo significaba las dos cosas a la vez: que nadie había preguntado
  /// todavía y que no había nada. La pantalla elegía el significado más
  /// contundente de los dos y le decía a la nadadora, durante los veinte
  /// segundos que su plan tarda en cargar sin conexión, que no tiene plan
  /// asignado. Lo encontró el recorrido de la feature 010 y lo arregla la 011
  /// (decisión D4).
  Lectura<ProgresoDelNadador> get progreso {
    if (_noSePudo != null) return NoSePudo(_noSePudo!);
    if (!_yaSePregunto) return const Cargando();

    final actual = plan;
    if (actual == null) return const NoHay();
    return Hay(ProgresoDelNadador(plan: actual, registros: _registros));
  }

  /// Dónde está ella respecto de pertenecer a algo (feature 012, FR-020).
  ///
  /// **Al lado de `progreso`, y no dentro.** Son dos preguntas independientes
  /// —«¿tengo plan?» y «¿pertenezco a algo?»— y la pantalla necesita las dos
  /// para no decirle algo falso: mandar a esperar un plan a quien todavía no
  /// tiene entrenador es exactamente el defecto que la feature 011 arregló
  /// para «todavía no sé» contra «no hay», con otro disfraz (research D6).
  ///
  /// Nula mientras nadie lo haya averiguado. Sin servidor se queda así, y la
  /// pantalla no dice nada de pertenencias, que es lo correcto: en modo local
  /// no hay comunidades.
  DondeEsta? get dondeEsta => _dondeEsta.value;

  /// Lo mismo, para quien tenga que repintarse solo cuando esto cambie.
  ///
  /// **A6 de la 023, su hallazgo 4.** Ajustes abre «Con quién entrenas» como
  /// una página propia, empujada al `Navigator`: se construye una vez, con el
  /// valor de ese momento, y **nada la vuelve a construir**. Así que pedía
  /// entrar, el HUB se enteraba de que pasaba a esperar, y esa página seguía
  /// diciéndole que no está con ningún entrenador, con el botón de pedir
  /// todavía encendido.
  ///
  /// Es un valor y no una copia: `dondeEsta` lee de aquí, así que no hay dos
  /// sitios donde el mismo hecho pueda discrepar.
  ValueListenable<DondeEsta?> get dondeEstaEnVivo => _dondeEsta;

  /// Cuándo dejó de pertenecer, si le pasó (FR-026). Sale de su propia ficha:
  /// lo escribe el servidor al terminar la pertenencia.
  DateTime? get pertenenciaTerminadaEn => _nadador?.pertenenciaTerminadaEn;
  final ValueNotifier<DondeEsta?> _dondeEsta = ValueNotifier<DondeEsta?>(null);

  /// Lo que se averiguó sobre su pertenencia.
  ///
  /// **FR-022: el aviso se va solo.** Quien lea esto después de que la
  /// acepten recibe `Pertenece`, la pantalla se repinta y ella no tiene que
  /// tocar nada para que el cartel desaparezca.
  void anotarDondeEsta(DondeEsta donde) {
    _dondeEsta.value = donde;
    notifyListeners();
  }

  /// Si alguien ya intentó abrirle su plan. Antes de eso no se sabe nada.
  bool _yaSePregunto = false;

  /// Por qué no se pudo leer, si no se pudo.
  String? _noSePudo;

  /// La lectura falló. Ni hay ni deja de haber: no se sabe.
  ///
  /// El motivo es **para la pantalla**, que lo redacta. Al nadador no se le
  /// enseña tal cual: ni un error de red, ni un código, ni un contador de
  /// intentos (FR-008).
  void noSePudoAbrir(String motivo) {
    _noSePudo = motivo;
    _yaSePregunto = true;
    notifyListeners();
  }

  /// El registro de una sesión, si el nadador ya respondió.
  RegistroDeSesion? registroDe(String? sesionId) {
    if (sesionId == null) return null;
    for (final registro in _registros) {
      if (registro.sesionId == sesionId) return registro;
    }
    return null;
  }

  void abrirComo(
    Nadador nadador, {
    Plan? plan,
    List<RegistroDeSesion>? registros,
  }) {
    _nadador = nadador;
    _plan = plan;
    _registros = registros ?? const [];
    // Ya se preguntó: a partir de aquí, un plan nulo significa «no hay», y no
    // «todavía no lo sé» (feature 011, D4).
    _yaSePregunto = true;
    _noSePudo = null;
    // **Las de quien estaba antes no se quedan.** El grupo son hermanos que
    // comparten teléfono, y una pregunta de ella colgando del perfil de él
    // sería lo mismo que la garantía A7 prohíbe al cerrar sesión.
    _peticiones = const [];
    notifyListeners();

    // Y se leen las suyas, sin bloquear la pintura: la pantalla sale con lo
    // que hay y se despierta cuando lleguen.
    recargarPeticiones();

    // **Y la bandeja empieza a mirarse sola** (feature 011, D6).
    //
    // Desde aquí y no desde un widget: un despertar dentro de un `initState`
    // muere y renace con cada reconstrucción y con cada cambio de pestaña.
    // Vive lo que vive el recorrido de la nadadora, que es lo que el HUB crea
    // y lo que el HUB desecha.
    unawaited(sincronizador.empezar());
  }

  @override
  void dispose() {
    // **Un despertar que sobreviva al cierre de sesión** seguiría moviendo la
    // cola de una nadadora bajo la cuenta de su hermano, que es exactamente
    // el escenario C7 de la feature 004 — todavía sin caminar, y no es cosa
    // de empeorarlo mientras nadie lo mira.
    sincronizador.parar();
    _dondeEsta.dispose();
    super.dispose();
  }

  /// Guarda la respuesta del nadador.
  ///
  /// **No consulta la red** (garantía G1): escribe en el dispositivo y encola.
  /// Después intenta enviar, y si no hay señal el registro queda pendiente y el
  /// aviso aparece. Escribir no puede fallar por falta de conexión.
  /// Devuelve si se pudo, y cuando no, **por qué**, para que la pantalla lo
  /// diga en lugar de quedarse quieta.
  Future<SePuedeMarcar> responder({
    required Sesion sesion,
    required bool realizada,
    int? rpePercibido,
    String observaciones = '',
    ReporteDeMolestia? molestia,

    /// De qué plan es esta sesión, cuando no es el que está abierto.
    ///
    /// Hace falta desde la feature 009: un macrociclo tiene varios mesociclos,
    /// y el nadador marca sesiones de cualquiera de ellos desde la misma
    /// pantalla. Sin esto, el registro se guardaría con el `planId` del plan
    /// abierto y apuntaría al mesociclo equivocado — **y nada fallaría**: el
    /// registro existe, la pantalla lo pinta, y la adherencia de dos
    /// mesociclos sale mal.
    Plan? deEstePlan,
  }) async {
    final nadadorActual = _nadador;
    final planActual = deEstePlan ?? plan;
    if (nadadorActual == null || planActual == null) return const Si();

    // **El cerrojo va aquí, donde se construye el registro** (M24, SC-006).
    //
    // «Por cualquier vía» significa esto: no que la pantalla esconda el botón,
    // sino que el registro de una sesión futura **no llegue a existir**. Un
    // cerrojo que viviera solo en un widget sería un cerrojo en una puerta de
    // tres, y la feature 009 añade dos vías nuevas a esta misma sesión.
    //
    // Se comprueba para cualquier respuesta y no solo para «la hice»: decir
    // «no la hice» de la sesión de mañana también es hablar de un día que no
    // ha pasado.
    final puede = puedeMarcarse(sesion: sesion, hoy: _ahora());
    if (!puede.si) return puede;

    final registro = RegistroDeSesion(
      nadadorId: nadadorActual.id ?? '',
      planId: planActual.id ?? '',
      sesionId: sesion.id ?? '',
      versionDePlan: planActual.versionMetodologia ?? '',
      realizada: realizada,
      registradoEn: _ahora(),
      rpePercibido: rpePercibido,
      observaciones: observaciones,
      molestia: molestia,
    );

    await sincronizador.guardar(registro);
    _recordar(registro);

    // **Intento inmediato, y no se espera** (garantía G1).
    //
    // La línea de arriba ya dejó el registro a salvo: escrito en el
    // dispositivo y encolado. Lo que viene después es intentar que salga, y
    // eso depende de la red, así que no puede estar entre ella y la respuesta
    // de la pantalla.
    //
    // Esperarlo fue un defecto de verdad, y el recorrido en el Pixel 7 lo
    // encontró en su peor forma: con el avión puesto, el SDK de Firestore
    // acepta la escritura en su cola y no completa el Future, sin lanzar
    // nada. «Marcar como realizada» se quedaba girando **para siempre**, con
    // la anotación ya guardada y sin manera de que ella lo supiera. El envío
    // está acotado desde entonces, pero ni a ese plazo hay que esperar.
    //
    // `sincronizar` avisa por su cuenta con `notifyListeners`, que es como la
    // pantalla se entera de que la bandeja se vació.
    //
    // **Y el aviso se enciende aquí**, no al volver del intento. Está
    // pendiente desde este instante —`guardar` encoló— y es justo lo que
    // FR-017 le promete decirle: «Guardado el progreso, se enviará cuando
    // tengas acceso a internet». Dejarlo para después del intento era atar la
    // frase a la red otra vez, por la puerta de atrás.
    _hayPendientes = await sincronizador.hayPendientes();
    notifyListeners();

    unawaited(sincronizar());
    return const Si();
  }

  /// Intenta vaciar la bandeja y actualiza el aviso.
  Future<void> sincronizar() async {
    final resultado = await sincronizador.sincronizar();
    _hayPendientes = await sincronizador.hayPendientes();

    if (resultado.enviados.isNotEmpty) {
      _ultimaSincronizacion = _ahora();
    }

    // Y lo que preguntó sin señal (feature 010).
    //
    // Va aquí y no en la bandeja de salida porque la bandeja habla de
    // registros: su `encolar` recibe un `registroId` y su transporte envía un
    // `RegistroDeSesion`. Generalizarla para que lleve dos clases de cosas
    // habría puesto en juego las garantías de la feature 003 por una
    // necesidad que `PeticionesDeLasDosPartes` cubre con una lista de
    // pendientes propia.
    //
    // **Y solo lo pendiente.** Reenviar una petición que el entrenador ya vio
    // le borraría el `vistaEn`, porque la copia del teléfono no lo lleva.
    await _subirLoQuePreguntoSinSenal();

    // Y el mes de prueba, si la última vez no se pudo mirar.
    await _volverAMirarElMesSiHizoFalta();

    // Y si la puerta ya se abrió: el acudiente pudo autorizar entre medias, y
    // entonces lo que le decimos cambia.
    await mirarSiLoSuyoPuedeSalir();

    notifyListeners();
  }

  Future<void> _subirLoQuePreguntoSinSenal() async {
    final repo = peticiones;
    final nadadorActual = _nadador;
    if (repo is! PeticionesDeLasDosPartes || nadadorActual == null) return;

    await repo.reenviarPendientes(nadadorActual.id ?? '');
    await recargarPeticiones();
  }

  // --- Pedir feedback (feature 010, US4) ---------------------------------

  List<PeticionDeFeedback> _peticiones = const [];

  /// Lo que pidió que su entrenador mirara.
  List<PeticionDeFeedback> get peticionesDeFeedback =>
      List.unmodifiable(_peticiones);

  /// Si se puede pedir feedback. Falso sin servidor.
  bool get puedePedirFeedback => peticiones != null;

  /// Su petición sobre una sesión, si preguntó algo.
  PeticionDeFeedback? peticionDe(String? sesionId) {
    if (sesionId == null) return null;
    for (final peticion in _peticiones) {
      if (peticion.sesionId == sesionId) return peticion;
    }
    return null;
  }

  /// Vuelve a leer sus peticiones, que es lo único que el entrenador toca.
  Future<void> recargarPeticiones() async {
    final repo = peticiones;
    final nadadorActual = _nadador;
    if (repo == null || nadadorActual == null) return;

    try {
      final plan = _plan?.id;
      // Por plan cuando lo hay, que es como su regla puede demostrar la
      // consulta: filtrando por nadador **y** por plan. Una consulta por plan
      // a secas la rechaza el servidor entera.
      _peticiones = plan == null
          ? await repo.deNadador(nadadorActual.id ?? '')
          : await repo.deNadadorEnPlan(nadadorActual.id ?? '', plan);
    } on Object {
      // Que no se puedan leer no borra lo que ya se leyó.
      return;
    }

    notifyListeners();
  }

  /// Pide feedback sobre una sesión que ya nadó.
  ///
  /// **No consulta la red** (garantía G1): el repositorio escribe en el
  /// dispositivo y después intenta subirlo. Si no hay señal, la petición queda
  /// pendiente y sube al sincronizar.
  ///
  /// El cerrojo del día va **aquí, donde se construye la petición**, y es el
  /// mismo `puedeMarcarse` de la feature 009 (M24): preguntar «¿cómo me
  /// salió?» de una sesión que no ha ocurrido no es una operación que falle,
  /// es una frase sin sentido. Un cerrojo que viviera solo en el widget sería
  /// un cerrojo en una puerta de tres.
  Future<SePudoPedir> pedirFeedback({
    required Sesion sesion,
    required String pregunta,
    Plan? deEstePlan,
  }) async {
    final repo = peticiones;
    final nadadorActual = _nadador;
    final planActual = deEstePlan ?? plan;
    if (repo == null || nadadorActual == null || planActual == null) {
      return const NoHayDondeGuardarla();
    }

    if (!puedeMarcarse(sesion: sesion, hoy: _ahora()).si) {
      return const EsaSesionNoHaPasado();
    }

    // Una pregunta en blanco no llega al repositorio: el constructor la
    // rechazaría con una excepción, y esto la convierte en una respuesta que
    // la pantalla puede leer en voz alta.
    if (pregunta.trim().isEmpty) return const SinPregunta();

    final peticion = PeticionDeFeedback(
      nadadorId: nadadorActual.id ?? '',
      planId: planActual.id ?? '',
      sesionId: sesion.id ?? '',
      pregunta: pregunta,
      pedidaEn: _ahora(),
    );

    await repo.guardar(peticion);

    _peticiones = [..._peticiones.where((p) => p.id != peticion.id), peticion];
    notifyListeners();

    return const SePidio();
  }

  // --- El mes de demostración (feature 013, US2) --------------------------
  //
  // **Vive aquí y no en un estado aparte**, y la razón es la misma por la que
  // `SinPlanTodavia` existe: la oferta tiene que aparecer en las tres
  // pantallas que hoy le dicen que no se ha unido a ningún entrenador, y las
  // tres leen este estado. Un segundo `ChangeNotifier` habría que proveerlo
  // en los tres sitios, y el día que se olvidara uno sería la cuarta pantalla
  // de la feature 012 otra vez.

  /// El catálogo y su mes. **Nulo sin servidor**, y entonces no se le ofrece
  /// nada: lo que se guarda en el catálogo es la firma del entrenador, y sin
  /// servidor no hay firma que leer.
  final RepositorioDemostracion? demostracion;

  /// Hace falta para componer el mes: `armarElMes` es del dominio y pide la
  /// biblioteca de ejercicios, igual que el generador del entrenador.
  final Biblioteca? biblioteca;

  /// La versión de la metodología con la que se compone, que el plan guarda.
  final String? versionMetodologia;

  /// Si lo suyo puede salir del dispositivo (feature 004). **Nula sin
  /// servidor**, y entonces no hay nada que preguntar.
  ///
  /// Está aquí por lo que encontró el recorrido en el Pixel 7: a una menor sin
  /// autorización de su acudiente, la app le decía «queda algo tuyo por
  /// enviar» **para siempre**, sin decirle nunca que no iba a salir hasta que
  /// su acudiente autorizara. Lo que ella leía era un problema de conexión que
  /// podría arreglar sola; lo que pasaba era otra cosa y la arregla otra
  /// persona. Es el defecto que este proyecto lleva cerrando desde la feature
  /// 003 —decir una causa por otra— aplicado al caso de la 004.
  final PuertaDeConsentimiento? puerta;

  /// La puerta del **otro** alcance (feature 019).
  ///
  /// Es otra instancia de lo mismo, no otra clase: `PuertaFirestore` ya nace
  /// parametrizada por alcance y su propio comentario decía «el video, cuando
  /// exista, pedirá el suyo». Este es ese día.
  ///
  /// **Separada de [puerta] a propósito, y eso es el FR-023 de la 004**:
  /// conceder datos de entrenamiento no concede vídeo. Una sola puerta para
  /// las dos cosas sería exactamente el atajo que esa feature se prohibió, y
  /// el día que alguien la reutilizara, una familia que autorizó anotar
  /// sesiones habría autorizado grabar a su hija sin que nadie se lo
  /// preguntara.
  ///
  /// **Nula sin servidor**, como la otra, y entonces no se afirma nada.
  final PuertaDeConsentimiento? puertaDeVideo;

  /// Con qué manda ella un vídeo (feature 019b).
  ///
  /// **Nulo significa que la pantalla no lo ofrece.** Un control apagado
  /// como señuelo está prohibido desde la 007 (H12), y aquí sería peor:
  /// invitaría a elegir un archivo que no se va a poder subir.
  final Future<ResultadoDeGuardar?> Function()? mandarUnVideo;

  /// Lo que el HUB lee del servidor **después** de construir este estado.
  ///
  /// **Estos seis NO pueden ser finales, y la razón está medida.** El HUB
  /// construye este objeto una sola vez —es un `late final`— y arranca las
  /// lecturas de plazas y de horas en su `initState`, que terminan despues.
  /// Con campos finales, lo que llegaba no entraba nunca: el recorrido del
  /// 2026-12-24 vio en la consola `horas recibidas = 2` mientras la pantalla
  /// decia «Todavia no hay horas abiertas». El lado del entrenador no lo sufria
  /// porque su contexto se construye dentro de `build`, asi que el mismo dato
  /// llegaba a el y no a ella: **el abria una hora, la veia, y la familia no.**
  ///
  /// Ponerlos al día va por `loDeLasReservas`, que avisa. No se expone un
  /// asignador por campo para que nadie actualice uno y se deje otro: el aviso
  /// de reserva y la lista que lo justifica se leen juntos.
  List<PlazaDeEncuentro> get plazasDeEncuentro => _plazasDeEncuentro;
  List<PlazaDeEncuentro> _plazasDeEncuentro;

  /// La que ya sostiene, si sostiene alguna.
  PlazaDeEncuentro? get miEncuentro => _miEncuentro;
  PlazaDeEncuentro? _miEncuentro;

  /// Por que no puede reservar, o nulo si puede.
  ResultadoDeReservar? get porQueNoPuedeReservar => _porQueNoPuedeReservar;
  ResultadoDeReservar? _porQueNoPuedeReservar;

  /// Como reserva. Nulo deja la pantalla fuera.
  final void Function(String plazaId)? alReservarElEncuentro;

  /// Las horas abiertas para una sesión presencial (022).
  List<HoraAbierta> get horasAbiertas => _horasAbiertas;
  List<HoraAbierta> _horasAbiertas;

  /// El id de **su cuenta**, que es lo que las reglas comparan y lo que queda
  /// escrito cuando aparta o reserva algo. La pantalla lo necesita para no
  /// decirle que otra familia tomó lo que apartó ella.
  String? get miCuentaId => _miCuentaId;
  String? _miCuentaId;

  /// Su cita, si ya la pagó.
  CitaPresencial? get miCita => _miCita;
  CitaPresencial? _miCita;
  /// **La hora cuyo pago va en camino** (029, FR-016).
  ///
  /// El estado «en camino» vive en la SOLICITUD DE PAGO y nunca en la cita: una
  /// cita que no se ha confirmado **no debe existir** (FR-012), así que no hay
  /// ningún campo de estado que ponerle. Esto es lo que el hub leyó de la
  /// solicitud, traído a la pantalla.
  ///
  /// **Y es la MISMA fuente que leen las dos superficies** (FR-011): el
  /// calendario y el aviso donde ella entra. Un recorrido de fuente cuenta los
  /// lectores y falla si aparece un segundo, porque dos capas poniéndose de
  /// acuerdo a mano es de donde salió el defecto real de la 021.
  String? get horaConPagoEnCamino => _horaConPagoEnCamino;
  String? _horaConPagoEnCamino;

  /// **La hora que se perdió mientras su dinero estaba en el aire** (FR-015).
  ///
  /// **Nunca se colapsa con [horaQueOtraPersonaTomo]**, y la diferencia importa
  /// a una familia: esta dice que **pagó y perdió la hora**, y la otra que **no
  /// ha pagado nada** y escoja otra. Confundirlas le dice que perdió dinero
  /// cuando no, o que no cuando sí — la misma clase de error que el par
  /// hora-ya-reservada / hora-pasada de la 022, que mentía en las dos
  /// direcciones.
  String? get horaQueSePerdio => _horaQueSePerdio;
  String? _horaQueSePerdio;

  /// **La hora que otra persona tomó antes de que ella pagara** (FR-014b).
  ///
  /// Se le niega **antes** del formulario, que es lo único que permite
  /// prometerle que no se le cobra.
  String? get horaQueOtraPersonaTomo => _horaQueOtraPersonaTomo;
  String? _horaQueOtraPersonaTomo;

  /// La referencia del pago que se quedó sin hora, para pedir su devolución.
  ///
  /// **Qué pago, y ningún destino** (FR-015c, FR-015e): la devolución va al
  /// mismo método que pagó, por la pasarela, y la app no sostiene ninguna
  /// cuenta.
  String? get referenciaSinHora => _referenciaSinHora;
  String? _referenciaSinHora;
  /// **Ya pidió la devolución, y se le dice qué pasa ahora** (FR-015d).
  ///
  /// La D2 metió a una persona en este camino a propósito: **no hay devolución
  /// automática**. Así que la app lo dice en voz alta, porque callarlo dejaría a
  /// una familia esperando algo que no va a llegar solo.
  bool get devolucionPedida => _devolucionPedida;
  bool _devolucionPedida = false;

  /// **No se pudo leer**, que no es lo mismo que «no hay» (022).
  ///
  /// Una lectura fallida se le enseñaba a la familia como la afirmación de que
  /// el entrenador no ha abierto ninguna hora. Son estados distintos y ahora se
  /// distinguen: es la misma forma del enlace de consentimiento que se arregló
  /// esta semana, donde un fallo era indistinguible de un enlace caducado.
  bool get noSePudoLeerLasHoras => _noSePudoLeerLasHoras;
  bool _noSePudoLeerLasHoras = false;

  /// Pone al día lo que el HUB acaba de leer, y avisa.
  ///
  /// Cada argumento omitido deja su campo como estaba, para que quien lee solo
  /// las horas no borre la plaza que ella sostiene.
  void loDeLasReservas({
    List<PlazaDeEncuentro>? plazas,
    PlazaDeEncuentro? encuentro,
    bool encuentroPuesto = false,
    ResultadoDeReservar? porQueNo,
    bool porQueNoPuesto = false,
    List<HoraAbierta>? horas,
    CitaPresencial? cita,
    bool citaPuesta = false,
    String? horaConPagoEnCamino,
    bool pagoEnCaminoPuesto = false,
    String? horaQueSePerdio,
    bool horaPerdidaPuesta = false,
    String? horaQueOtraPersonaTomo,
    bool espacioTomadoPuesto = false,
    String? referenciaSinHora,
    bool? devolucionPedida,
    bool? noSePudoLeerLasHoras,
    String? miCuentaId,
  }) {
    if (plazas != null) _plazasDeEncuentro = plazas;
    if (encuentroPuesto) _miEncuentro = encuentro;
    if (porQueNoPuesto) _porQueNoPuedeReservar = porQueNo;
    if (horas != null) _horasAbiertas = horas;
    if (citaPuesta) _miCita = cita;
    if (pagoEnCaminoPuesto) _horaConPagoEnCamino = horaConPagoEnCamino;
    if (horaPerdidaPuesta) _horaQueSePerdio = horaQueSePerdio;
    if (espacioTomadoPuesto) _horaQueOtraPersonaTomo = horaQueOtraPersonaTomo;
    if (referenciaSinHora != null) _referenciaSinHora = referenciaSinHora;
    if (devolucionPedida != null) _devolucionPedida = devolucionPedida;
    if (miCuentaId != null) _miCuentaId = miCuentaId;
    if (noSePudoLeerLasHoras != null) {
      _noSePudoLeerLasHoras = noSePudoLeerLasHoras;
    }
    notifyListeners();
  }

  /// Pedir una hora. El segundo argumento es la dirección, **solo si pide que
  /// sea en su casa**, y vive únicamente durante esta reserva.
  final void Function(HoraAbierta hora, String? direccion)? alPedirLaHora;

  /// Trasladar la cita. **Una sola vez** (I23).
  final void Function(CitaPresencial cita)? alTrasladarLaCita;
  /// Las dos salidas de la carrera (029, FR-015a, FR-015b).
  ///
  /// **Se ofrecen juntas y ninguna viene preseleccionada**: elegir por ella qué
  /// hacer con su dinero no es una comodidad, es decidir en su lugar.
  final void Function(String horaId)? alEscogerOtroHorario;

  /// **Pedir la devolución, sin que la app pregunte a dónde** (D5, FR-015e).
  ///
  /// La devolución va por la pasarela al mismo método que pagó, que la
  /// transacción ya nombra. La app **nunca** pide ni guarda un destino de pago.
  final void Function()? alPedirLaDevolucion;


  /// Como suelta la plaza que sostiene.
  final void Function(String plazaId)? alSoltarLaPlaza;

  /// Con qué se recoge un vídeo que Android se llevó por delante (019b).
  ///
  /// **Sin esto el vídeo se pierde sin un solo error**: el resultado queda
  /// guardado y solo aparece si alguien pregunta. Nadie preguntaba.
  final Future<ResultadoDeGuardar?> Function()? recuperarElVideoPerdido;

  /// Cómo se le pide a su familia el alcance que falta (feature 019, US1).
  ///
  /// **Nulo sin servidor**: sin a quién pedírselo no se le enseña un botón que
  /// no puede terminar lo que empieza (H12), igual que con [peticiones].
  final Future<void> Function({required String nadadorId, required String canal})?
  pedirAlcance;

  bool? _puedeGrabar;

  /// Si su familia autorizó grabar vídeo.
  ///
  /// **Nulo es «todavía no se sabe»** y entonces no se afirma nada: ni que
  /// puede ni que no. Misma regla que [loSuyoPuedeSalir] y por lo mismo —decir
  /// «tu familia no lo autorizó» cuando en realidad no se ha podido preguntar
  /// es acusar a alguien de algo que no hizo—.
  bool? get puedeGrabar => _puedeGrabar;

  /// Le pregunta a la puerta del vídeo. Barato: contesta desde la caché.
  Future<void> mirarSiPuedeGrabar() async {
    final guardia = puertaDeVideo;
    final ella = _nadador;
    if (guardia == null || ella == null) return;

    _puedeGrabar = await guardia.puedeSalir(ella.id ?? '');
    notifyListeners();
  }

  bool _pidiendoElAlcance = false;

  /// Si hay una petición del alcance en vuelo, para que la pantalla no ofrezca
  /// mandar dos correos al mismo acudiente.
  bool get pidiendoElAlcance => _pidiendoElAlcance;

  /// Pide a su acudiente el alcance de vídeo. **Solo ese.**
  ///
  /// No reemite el de datos de entrenamiento ni lo toca: lo que ya concedió
  /// sigue concedido, con su fecha original. Eso es lo que compró la feature
  /// 004 al modelar el alcance por adelantado —la forma del dato ya estaba
  /// lista—, y es distinto de lo que el roadmap afirmaba, que era que no haría
  /// falta volver a preguntar. Sí hace falta: nadie lo pidió nunca.
  Future<ResultadoDePedirElAlcance> pedirElAlcanceDeVideo(String canal) async {
    final pedir = pedirAlcance;
    final ella = _nadador;
    if (pedir == null || ella == null) return const NoSeLePudoPedir();
    if (canal.trim().isEmpty) return const SinCanalAQuienPedir();
    if (_pidiendoElAlcance) return const YaSeEstaPidiendo();

    _pidiendoElAlcance = true;
    notifyListeners();
    try {
      await pedir(nadadorId: ella.id ?? '', canal: canal.trim());
      return const SePidioElAlcance();
    } on Object {
      return const NoSeLePudoPedir();
    } finally {
      _pidiendoElAlcance = false;
      notifyListeners();
    }
  }

  MesDeDemostracion? _miMes;
  CatalogoDeDemostracion? _catalogo;
  int _laPiscina = piscinaPorOmision;
  final Set<int> _susDias = <int>{};
  String? _noSeSupoDelMes;
  ResultadoDeElegir? _ultimoIntento;
  bool _eligiendo = false;

  /// Su mes, si ya eligió.
  MesDeDemostracion? get miMes => _miMes;

  /// El catálogo de su categoría, o **nulo mientras nadie lo haya mirado**.
  ///
  /// Nulo es «todavía no se sabe» y nunca «no hay»: los tres estados del
  /// catálogo son los tres casos del sellado, «no se pudo leer» incluido. Lo
  /// que falta aquí no es un cuarto estado, es el antes.
  CatalogoDeDemostracion? get catalogoDelMes => _catalogo;

  /// Por qué no se pudo averiguar si tiene mes, si no se pudo.
  ///
  /// **No es «no tiene»** (garantía D4). Sobre esta duda no se le ofrece
  /// elegir: ofrecerle un mes nuevo a quien ya tiene uno acabaría en una
  /// negativa del servidor después de haberla hecho elegir.
  String? get noSeSupoDelMes => _noSeSupoDelMes;

  /// Cómo acabó su última elección, para que la pantalla lo pueda contar.
  ResultadoDeElegir? get ultimoIntentoDeElegir => _ultimoIntento;

  /// Si hay una elección en vuelo. El doble toque no manda dos.
  bool get eligiendo => _eligiendo;

  /// La piscina en la que entrena, para el mes de prueba.
  ///
  /// **Vive aquí y no en la pantalla**, y la razón la encontró la revisión: el
  /// HUB mantiene los cinco destinos vivos en un `IndexedStack`, así que las
  /// tres pantallas que ofrecen el mes están montadas a la vez. Con la
  /// longitud en el estado del widget había **tres**, y marcar «50 metros» en
  /// una y elegir en otra componía su mes a 25 sin decir nada. Es el único
  /// campo de su perfil que puede variar el plan (FR-015), y el mes es
  /// inmutable y uno por cuenta: no hay segunda oportunidad.
  int get laPiscina => _laPiscina;

  void elegirLaPiscina(int metros) {
    if (metros == _laPiscina) return;
    _laPiscina = metros;
    notifyListeners();
  }

  /// Los días de la semana en que entrena, 1 = lunes. En orden de calendario.
  ///
  /// **Empieza vacío a propósito.** El recorrido de la PWA encontró que el mes
  /// de prueba fechaba las sesiones en días consecutivos desde el día en que
  /// ella elegía, sin preguntarle nunca qué días entrena (hallazgo 10). Una
  /// propuesta marcada de antemano —lo que hace la pantalla de solicitud con
  /// {lunes, miércoles}— arreglaría las fechas y no el fallo: seguiría siendo
  /// la app decidiendo, con la posibilidad de que ella no lo note.
  ///
  /// Vive aquí por lo mismo que [laPiscina]: el HUB mantiene los destinos
  /// vivos en un `IndexedStack` y hay tres pantallas montadas a la vez.
  /// **Cuántos tiene que marcar no se decide aquí**, y no es un olvido: lo
  /// dice la estructura que él firmó, que lleva las sesiones por semana de la
  /// categoría por invariante. La pantalla lo saca de la estructura que ella
  /// está mirando, que es la fuente, y `armarElMes` se niega si no cuadran.
  List<int> get susDias => List.unmodifiable(_susDias.toList()..sort());

  void marcarDia(int dia, {required bool entrena}) {
    if (entrena ? _susDias.add(dia) : _susDias.remove(dia)) notifyListeners();
  }

  /// Si se le puede ofrecer un mes de demostración, por lo que hay montado.
  ///
  /// Dice solo eso. **Si le toca o no es otra pregunta** —depende de si
  /// pertenece a algo y de si ya eligió— y la contesta la pantalla.
  bool get sePuedeOfrecerElMes => demostracion != null && biblioteca != null;

  /// Mira si ya tiene mes y, si no, qué se le puede ofrecer.
  ///
  /// **En ese orden, y el orden importa.** Leer el catálogo primero y su mes
  /// después dejaría una ventana en la que la pantalla le ofrece tres
  /// estructuras a quien ya eligió una.
  Future<void> mirarElMesDeDemostracion() async {
    final repo = demostracion;
    final ella = _nadador;
    final categoria = ella?.categoria;
    if (repo == null || ella == null || categoria == null) return;

    _ultimoIntento = null;

    try {
      // Con plazo: `elMioDe` lanza ante un fallo, pero sin red el SDK de
      // Firestore no lanza —deja el Future abierto—, y entonces la pantalla se
      // queda en «buscando» para siempre. Es la misma pantalla girando con
      // otro nombre (FR-024).
      // **El plazo lo pone el repositorio**, que es donde vive la fontanería
      // en este proyecto (`DemostracionConPlazo`). Aquí solo se distingue
      // «no se pudo» de «no tiene», que es la decisión de pantalla.
      _miMes = await repo.elMioDe(ella.id ?? '');
      _noSeSupoDelMes = null;
    } on Object catch (e) {
      // **No se sabe, y no se dice que no tenga.**
      _noSeSupoDelMes = '$e';
      notifyListeners();
      return;
    }

    if (_miMes == null) {
      try {
        _catalogo = await repo.catalogoDe(categoria);
      } on Object catch (e) {
        // El repositorio ya devuelve `NoSePudoLeer` en lugar de lanzar, plazo
        // incluido; esto es el respaldo. Y se traduce al mismo caso del
        // sellado: no se pudo leer, que no es que no haya (FR-005).
        _catalogo = NoSePudoLeer('$e');
      }
    }

    notifyListeners();
  }

  /// Los registros que ya tenía del plan que manda hoy.
  ///
  /// **Lo encontró el recorrido de la PWA (hallazgo 11).** El arranque pedía
  /// los registros del plan del entrenador y nada más, así que una nadadora
  /// con mes de prueba y sin entrenador abría siempre con la lista vacía: su
  /// sesión marcada estaba en el servidor —«Al día del 7/12»— y la pantalla
  /// decía «0 de 12» y «todavía no has anotado nada».
  ///
  /// Es la misma forma del defecto que la 013 ya tuvo tres veces: la feature
  /// añadió un segundo origen de plan y el camino de arranque solo conocía el
  /// primero. Por eso esto pregunta por `queLeTocaHoy.plan` —la única función
  /// que decide qué plan manda— y no por `_plan`.
  ///
  /// **No borra lo que ya hay.** Llega después de `abrirComo` y de que ella
  /// haya podido marcar algo, así que se mezcla por `id`: lo de memoria gana,
  /// porque puede ser más nuevo que lo que el servidor contestó.
  void anadirRegistrosLeidos(List<RegistroDeSesion> leidos) {
    if (leidos.isEmpty) return;

    final porId = <String, RegistroDeSesion>{
      for (final registro in leidos) registro.id: registro,
      for (final registro in _registros) registro.id: registro,
    };

    _registros = porId.values.toList();
    notifyListeners();
  }

  /// Ella elige una, y pasa a ser suya.
  ///
  /// El mes **se compone en su dispositivo** (decisión D1): `armarElMes` es
  /// una función pura del dominio, la metodología no va al servidor
  /// (principio II), y así una menor sin autorización de su acudiente puede
  /// entrenar sin que un solo campo suyo salga del teléfono (SC-007).
  Future<ResultadoDeElegir> elegirElMes(
    EstructuraDeDemostracion estructura, {

    /// La piscina en la que entrena. **El único dato suyo que entra** y el
    /// único que puede hacer que dos meses de la misma estructura no sean
    /// iguales (FR-015).
    ///
    /// Nulo toma [laPiscina], que es lo que ella marcó. Se puede pasar a mano
    /// para las pruebas, y nada más: la pantalla no tiene una copia que pueda
    /// discrepar de la del estado.
    int? longitudPiscina,

    /// Los días en que entrena. Nulo toma [susDias], que es lo que ella marcó;
    /// se puede pasar a mano para las pruebas y nada más.
    List<int>? diasQueEntrena,
  }) async {
    final repo = demostracion;
    final biblio = biblioteca;
    final ella = _nadador;
    if (repo == null || biblio == null || ella == null) {
      return _anotar(const NoLlego('Aquí no hay dónde guardar tu mes.'));
    }
    if (_eligiendo) return _anotar(const NoSeSupoSiLlego());

    _eligiendo = true;
    _ultimoIntento = null;
    notifyListeners();

    // **Un solo golpe de reloj.** Leerlo tres veces para armar una fecha deja
    // que los componentes vengan de instantes distintos: a las 23:59:59.9 del
    // 30 de noviembre el año y el mes salen de antes de medianoche y el día de
    // después, y la fecha resultante cae un mes atrás. Las veintiocho sesiones
    // quedarían fechadas en el pasado y los dos cerrojos del día las
    // aceptarían todas de golpe. Lo encontró la revisión.
    final ahora = _ahora();

    try {
      final armado = armarElMes(
        estructura: estructura,
        nadadorId: ella.id ?? '',
        longitudPiscina: longitudPiscina ?? _laPiscina,
        // Los días que ella marcó. `armarElMes` se niega si no son los que su
        // categoría pide, y esa negativa llega a la pantalla como
        // `NoSePudoComponer`: la pantalla no deja llegar hasta aquí sin
        // marcarlos, y el dominio no se fía de que la pantalla lo haga.
        diasQueEntrena: diasQueEntrena ?? susDias,
        // Hoy, a día entero: la fecha de una sesión se compara por día en todo
        // el proyecto, y una hora aquí pondría su primera sesión «todavía por
        // llegar» para quien elige por la mañana.
        empieza: DateTime(ahora.year, ahora.month, ahora.day),
        biblioteca: biblio,
        versionMetodologia: versionMetodologia ?? estructura.versionMetodologia,
      );

      switch (armado) {
        case NoSePudoArmar(impedimentos: final cuales):
          return _anotar(NoSePudoComponer(cuales));

        case MesArmado(mes: final mes):
          try {
            await repo.guardarElMes(mes);
          } on YaTieneSuMes catch (e) {
            // Se vuelve a mirar, para poder llevarla al que ya tiene en lugar
            // de solo negarse (FR-021).
            _eligiendo = false;
            await mirarElMesDeDemostracion();
            return _anotar(
              YaHabiasElegido(cualTiene: e.estructuraId, cuando: e.empezo),
            );
          } on SinRespuestaDelServidor catch (_) {
            // **Ni suyo ni fallido: no se supo.** El SDK puede tener la
            // escritura en su cola y entregarla más tarde, así que `_miMes` no
            // se toca y lo que se le ofrece es volver a mirar (FR-024).
            return _anotar(const NoSeSupoSiLlego());
          } on Object catch (e) {
            return _anotar(NoLlego('$e'));
          }

          _miMes = mes;
          return _anotar(YaEsTuyo(mes));
      }
    } finally {
      _eligiendo = false;
      notifyListeners();
    }
  }

  /// Vuelve a mirar el mes **solo si la vez anterior no se pudo**.
  ///
  /// **Aquí vive el reintento que el contrato de la feature 003 exige que sea
  /// de la app y no de ella**, y lo puso la revisión. El primer intento quedó
  /// en el `initState` de la pantalla, y el HUB mantiene los destinos vivos en
  /// un `IndexedStack`: ese `initState` corre una vez por sesión y nunca más,
  /// así que una lectura fallida la dejaba encerrada en «no pudimos mirar»
  /// hasta que matara la app.
  ///
  /// Ahora el primer intento lo hace `hub.dart` al abrir su perfil y este es
  /// el reintento. **Y solo reintenta lo que falló**: con un mes ya leído, o
  /// con un catálogo que contestó —aunque contestara que no hay tres—, no se
  /// vuelve a preguntar. Un catálogo incompleto que se complete se ve al
  /// siguiente abrir, que es cuando `hub.dart` lo mira de nuevo.
  Future<void> _volverAMirarElMesSiHizoFalta() async {
    if (demostracion == null || _nadador == null) return;
    if (_miMes != null) return;

    final fallo =
        _noSeSupoDelMes != null ||
        _catalogo == null ||
        _catalogo is NoSePudoLeer;
    if (!fallo) return;

    await mirarElMesDeDemostracion();
  }

  ResultadoDeElegir _anotar(ResultadoDeElegir cual) {
    _ultimoIntento = cual;
    return cual;
  }

  void _recordar(RegistroDeSesion registro) {
    final restantes = _registros
        .where((r) => r.sesionId != registro.sesionId)
        .toList();
    _registros = [...restantes, registro];
  }
}
