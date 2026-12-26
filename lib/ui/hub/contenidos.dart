/// De contenido a pantalla. **El único sitio donde se decide eso.**
///
/// El reparto —qué contenido le toca a cada rol en cada destino— vive en el
/// dominio y se comprueba sin pintar nada. Aquí solo se empareja cada contenido
/// con la pantalla que lo muestra, y cada destino con su icono, que es lo único
/// de esto que es de Flutter.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/presencial/peticion_de_devolucion.dart';
import 'package:natacion_app/datos/local/almacen_local.dart';
import 'package:natacion_app/datos/perfil/repositorio_perfil.dart';
import 'package:natacion_app/datos/preferencias/apariencia.dart';
import 'package:natacion_app/datos/servidor/operaciones.dart';
import 'package:natacion_app/datos/suscripcion/suscripcion_en_firestore.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/biblioteca/indice_terminos.dart';
import 'package:natacion_app/dominio/comunidad/membresia.dart';
import 'package:natacion_app/dominio/consentimiento/constancia.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/datos_personales/derechos_del_titular.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/dominio/encuentro/encuentro.dart';
import 'package:natacion_app/dominio/entidades/asignacion.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/hub/destino.dart';
import 'package:natacion_app/dominio/hub/resumen_del_entrenador.dart';
import 'package:natacion_app/dominio/peticiones/molestias_enlazadas.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/dominio/video/los_videos_de.dart';
import 'package:natacion_app/ui/ajustes/pantalla_ajustes.dart';
import 'package:natacion_app/ui/analisis/pantalla_analisis.dart';
import 'package:natacion_app/ui/componentes/aviso.dart';
import 'package:natacion_app/ui/componentes/barra_desplazable.dart';
import 'package:natacion_app/ui/componentes/estado_vacio.dart';
import 'package:natacion_app/ui/editor/estado_editor.dart';
import 'package:natacion_app/ui/editor/pantalla_editor.dart';
import 'package:natacion_app/ui/generacion/catalogo_de_demostracion.dart';
import 'package:natacion_app/ui/generacion/pantalla_peticion.dart';
import 'package:natacion_app/ui/hub/cola_del_entrenador.dart';
import 'package:natacion_app/ui/hub/home_del_entrenador.dart';
import 'package:natacion_app/ui/hub/home_del_nadador.dart';
import 'package:natacion_app/dominio/comunidad/invitacion.dart';
import 'package:natacion_app/ui/hub/planes_del_entrenador.dart';
import 'package:natacion_app/ui/hub/todavia_no.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/nadador/mi_macrociclo.dart';
import 'package:natacion_app/ui/nadador/pantalla_mi_progreso.dart';
import 'package:natacion_app/ui/nadador/pantalla_sesion_del_dia.dart';
import 'package:natacion_app/ui/nadador/resultado_de_pedir_el_alcance.dart';
import 'package:natacion_app/ui/peticion/peticion_del_nadador.dart';
import 'package:natacion_app/ui/suscripcion/pedir_el_pago.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:provider/provider.dart';

/// Lo que las pantallas del HUB necesitan para montarse.
///
/// Va junto en un objeto porque son muchas cosas y pasarlas una por una por
/// cada función intermedia convierte cualquier cambio en una cascada.
class ContextoDelHub {
  const ContextoDelHub({
    required this.biblioteca,
    required this.indiceTerminos,
    required this.versionMetodologia,
    required this.nadadores,
    required this.peticiones,
    required this.almacen,
    this.subPestanaDeGenerar,
    this.ingresosEsperando,
    this.noSePudieronLeerLosIngresos,
    this.alVerLasSolicitudes,
    this.estaRetenida,
    this.alReintentarLoRetenido,
    this.repositorioPlanes,
    this.molestias,
    this.alCerrarPeticion,
    this.solicitudes,
    this.demostracion,
    this.alConfirmarEstructura,
    this.miComunidad,
    this.alResolverIngreso,
    this.alSacarDeLaComunidad,
    this.alPedirElPago,
    this.alPedirElAlcanceDeVideo,
    this.losVideosDe,
    this.alMarcarElVideoVisto,
    this.alSalirDeLaComunidad,
    this.dondeEsta,
    this.nombreDeMiComunidad,
    this.alRetirarSolicitud,
    this.alPedirEntrar,
    this.alCanjearUnCodigo,
    this.vecesQueCambioLaComunidad = 0,
    required this.editor,
    required this.nadador,
    required this.planes,
    required this.asignaciones,
    required this.resumenDelEntrenador,
    this.plazasOcupadas,
    this.plazasDeEncuentro = const [],
    this.alOfrecerUnaPlaza,
    this.alRetirarUnaPlaza,
    this.horasAbiertas = const [],
    this.devolucionesPendientes = const [],
    this.alMarcarDevolucionResuelta,
    this.alAbrirUnaHora,
    this.alRetirarUnaHora,
    this.alNoPoderAsistir,
    this.noSePudoContar,
    this.queMirar = QueMirar.todos,
    this.idsQueMirar,
    this.alQuitarElFiltro,
    this.alEmpezarUnMacrociclo,
    this.alVerSuMacrociclo,
    this.quienTieneMacrociclo = const {},
    this.macrociclos,
    this.registrosDelNadador,
    this.registrosDelEntrenador,
    this.macrociclosDelEntrenador,
    this.peticionesDeFeedback,
    this.comunidades,
    this.asignacionesDelEntrenador,
    required this.hoy,
    this.alMirar,
    required this.irAVerPlan,
    required this.alGenerar,
    required this.alRevisarPlan,
    required this.alEntregar,
    this.alAprobar,
    this.quienPuedeRecibir,
    this.alBorrarElPlan,
    this.cargarElPlan,
    this.alCrearFicha,
    this.alInvitarConCodigo,
    this.alInvitarPorCorreo,
    this.alRetirarInvitacion,
    this.invitacionesPendientes = const [],
    this.codigoEmitido,
    this.fichaRecienCreada,
    required this.uid,
    required this.repositorioPerfil,
    this.nadadorId,
    this.operaciones,
    this.identidad,
    this.constancias,
    this.derechos,
    this.suscripciones,
    this.alElegirApariencia,
    this.conmutadorDeRecorrido,
    this.selectorDePerfil,
  });

  final Biblioteca biblioteca;
  final IndiceTerminos indiceTerminos;
  final String versionMetodologia;
  final RepositorioNadadores nadadores;

  /// Lo que los nadadores piden (feature 008). Nulo sin servidor.
  final RepositorioPeticiones? peticiones;

  /// El almacén de esta cuenta, para lo que se responde a medias.
  final AlmacenLocal? almacen;

  /// Vuelve a intentar mandar lo retenido, por si ya hay consentimiento.
  final Future<void> Function(String nadadorId)? alReintentarLoRetenido;

  /// Donde se guarda el borrador que sale de una petición, antes de firmarlo.
  final RepositorioPlanes? repositorioPlanes;

  /// Si lo que mandó sigue retenido en el dispositivo (feature 008).
  final Future<bool> Function(String nadadorId)? estaRetenida;

  /// Las molestias que el nadador ya contó en sus sesiones. **Se leen donde
  /// ya viven; esta feature no las copia** (FR-038). Nulo sin servidor.
  final LectorDeMolestias? molestias;

  /// Cierra una petición a través del servidor. Nulo sin servidor.
  final AlCerrarPeticion? alCerrarPeticion;

  /// Quien ha pedido entrar en su comunidad (feature 012, FR-009).
  final RepositorioSolicitudes? solicitudes;

  /// El catálogo del mes de demostración (feature 013). Nulo sin servidor.
  final RepositorioDemostracion? demostracion;

  /// Confirma una estructura **a través del servidor**. Nulo sin servidor.
  final AlConfirmarEstructura? alConfirmarEstructura;

  /// Su comunidad: su propio identificador de cuenta. Nulo si quien abre no es
  /// un entrenador, y entonces la seccion no existe.
  final String? miComunidad;

  /// Resolver pasa por el servidor: aceptar escribe la pertenencia y cierra la
  /// solicitud, y las dos cosas ocurren juntas o ninguna (garantia F5).
  final AlResolverIngreso? alResolverIngreso;

  /// Sacarla de su comunidad (feature 012, FR-025). Nulo sin servidor.
  final Future<void> Function(Nadador)? alSacarDeLaComunidad;

  /// Mandarle a su familia el enlace de pago (feature 020).
  final Future<ResultadoDePedirElPago> Function(Nadador, String)?
  alPedirElPago;

  /// Pedirle a su familia permiso para grabarla (feature 019b).
  final Future<ResultadoDePedirElAlcance> Function(Nadador, String)?
  alPedirElAlcanceDeVideo;

  final Future<List<VideoQueSePuedeVer>> Function(Nadador)? losVideosDe;
  final Future<bool> Function(String)? alMarcarElVideoVisto;

  /// Y que ella se vaya de la suya. Nulo sin servidor o si no pertenece a
  /// ninguna: un control que no lleva a ninguna parte es peor que no tenerlo.
  final Future<void> Function()? alSalirDeLaComunidad;

  /// Dónde está ella respecto de pertenecer a algo (feature 012).
  final DondeEsta? dondeEsta;

  /// El letrero con el que reconoce su comunidad.
  final String? nombreDeMiComunidad;

  /// Retirar lo que pidió, mientras nadie le ha contestado (FR-007).
  final Future<void> Function()? alRetirarSolicitud;

  /// Abrir donde elige comunidad y pide entrar (FR-005). Nulo sin servidor.
  final VoidCallback? alPedirEntrar;

  /// Ella canjea el codigo que le dieron (feature 028).
  final Future<void> Function(String codigo)? alCanjearUnCodigo;

  /// Cuántas veces ha cambiado quién pertenece a su comunidad en esta sesión.
  /// Solo sirve para que las pantallas que cachean su lista la relean.
  final int vecesQueCambioLaComunidad;

  /// A qué sub-pestaña de `Generar` ir, cuando algo pide ir a una concreta.
  ///
  /// Lo pide el hallazgo 4 de la 018: el aviso de la portada lleva a las
  /// solicitudes, y dejarlo en `Generar` a secas sería dejarlo a un toque de
  /// donde iba —media reparación, que es de lo que esta tanda trata—.
  final int? subPestanaDeGenerar;

  /// Cuántas solicitudes de ingreso esperan; nulo si no se pudieron leer.
  final int? ingresosEsperando;

  /// Por qué no se pudieron leer, si no se pudieron.
  final String? noSePudieronLeerLosIngresos;

  /// Llevar a la cola donde se deciden.
  final VoidCallback? alVerLasSolicitudes;

  final EstadoEditor editor;
  final EstadoNadador nadador;

  final List<Plan> planes;
  final List<Asignacion> asignaciones;
  final ResumenDelEntrenador? resumenDelEntrenador;

  /// Cuantas plazas de Premium estan ocupadas, o nulo si no se sabe (021).
  final int? plazasOcupadas;

  /// Las medias horas que el entrenador ha ofrecido (021).
  final List<PlazaDeEncuentro> plazasDeEncuentro;

  /// Las horas abiertas para una sesion presencial (022).
  final List<HoraAbierta> horasAbiertas;

  /// **Las devoluciones que él debe** (029, FR-015c).
  ///
  /// Su marca de resuelta ausente es lo que las mantiene delante de él, y la
  /// SC-005b convierte quedarse sin resolver en fallo, no en un borde callado.
  final List<PeticionDeDevolucion> devolucionesPendientes;

  /// Cerrar una que ya resolvió a mano en la pasarela. **Nulo sin servidor**:
  /// un botón que no puede terminar lo que empieza no se enseña (H12).
  final void Function(String peticionId)? alMarcarDevolucionResuelta;

  /// Abrir una hora, con su lugar y su cotizacion.
  final void Function(DateTime, String, int)? alAbrirUnaHora;

  /// Retirar una hora que nadie pago.
  final void Function(String)? alRetirarUnaHora;

  /// **Solo el: devolver por su propia ausencia.** No hay via del lado de ella.
  final void Function(CitaPresencial)? alNoPoderAsistir;

  /// Como ofrece una.
  final void Function(DateTime empiezaEn, String enlace)? alOfrecerUnaPlaza;

  /// Como retira una.
  final void Function(String plazaId)? alRetirarUnaPlaza;

  /// Por qué no se pudo contar, si no se pudo.
  final String? noSePudoContar;

  /// Qué grupo de planes se está mirando, y cómo salir de él.
  final QueMirar queMirar;
  final Set<String>? idsQueMirar;
  final VoidCallback? alQuitarElFiltro;
  final void Function(QueMirar)? alMirar;

  final VoidCallback irAVerPlan;
  final void Function(MicrocicloGenerado) alGenerar;
  final Future<void> Function() alRevisarPlan;
  final Future<void> Function(Plan, List<String>) alEntregar;

  /// Guardar la firma. Hallazgo 6 de su recorrido: la pantalla de un plan
  /// aprobaba en memoria y no escribía nada.
  final Future<void> Function(Plan, Map<String, dynamic>)? alAprobar;

  /// A quiénes se les puede entregar un plan, de entre los que se le pasen.
  ///
  /// **A7 de la 023, su hallazgo 9.** `PantallaPlan` pide este conjunto y su
  /// valor por omisión es el vacío, elegido así para fallar cerrado; nadie se
  /// lo pasaba, así que la entrega estaba cerrada a todo el mundo. Lo contesta
  /// el HUB, que es quien tiene el lector de constancias.
  final Future<Set<String>> Function(List<Nadador>)? quienPuedeRecibir;

  /// Borrar un plan en borrador (hallazgo 2 de la PWA).
  final Future<void> Function(Plan)? alBorrarElPlan;

  /// Lee un plan entero, con sus sesiones (su hallazgo 8).
  final Future<Plan?> Function(String id)? cargarElPlan;

  /// Inscribir a una nadadora (feature 028).
  final Future<String> Function(String nombre)? alCrearFicha;

  final Future<void> Function(String fichaId)? alInvitarConCodigo;

  final Future<void> Function(String fichaId, String correo)?
  alInvitarPorCorreo;

  final Future<void> Function(String fichaId)? alRetirarInvitacion;

  final List<Invitacion> invitacionesPendientes;

  final String? codigoEmitido;

  final String? fichaRecienCreada;

  /// Empezar un macrociclo para un nadador (feature 009).
  ///
  /// **La navegación la hace el HUB**, que es quien tiene los repositorios.
  /// Pasarlos por aquí habría metido tres campos más en un contexto que ya
  /// lleva treinta, para que esta función los volviera a repartir.
  /// Empezar un macrociclo. **Una sola puerta** (009, y desde la 017 también
  /// desde el generador): quien llama trae opcionalmente lo que el entrenador
  /// ya escribió, y la pantalla de estructura es la misma.
  final void Function(Nadador, {PeticionGeneracion? desdeElGenerador})?
  alEmpezarUnMacrociclo;

  /// Abrir el macrociclo que un nadador ya tiene (feature 009).
  final void Function(Nadador)? alVerSuMacrociclo;

  /// Quiénes tienen macrociclo, de una sola consulta.
  final Set<String> quienTieneMacrociclo;

  /// Los macrociclos, para que el nadador lea el suyo. Nulo sin servidor, y
  /// entonces `Ver Plan` enseña su sesión de hoy, que es lo que la feature 003
  /// le dio.
  final RepositorioMacrociclos? macrociclos;

  /// Lo que el nadador escribió, para calcular su progreso. Es el repositorio
  /// **local**: lo que escribió es suyo y está en su dispositivo primero.
  final RepositorioRegistros? registrosDelNadador;

  /// Lo que el **entrenador** lee de sus nadadores: el servidor, a secas
  /// (feature 010, decisión D3). **No es el de las dos partes**: su teléfono
  /// nunca escribió las respuestas de ella.
  final RepositorioRegistros? registrosDelEntrenador;

  /// Los macrociclos, para que el entrenador abra el de cada nadador. Va
  /// aparte de `macrociclos` porque ese es el del nadador y se queda nulo sin
  /// servidor para que `Ver Plan` enseñe su sesión de hoy; el `Análisis` del
  /// entrenador funciona igual en local, con los de memoria.
  final RepositorioMacrociclos? macrociclosDelEntrenador;

  /// Lo que los nadadores preguntan sobre una sesión (feature 010, US4).
  /// Nulo sin servidor.
  final RepositorioPeticionesDeFeedback? peticionesDeFeedback;

  /// Donde el entrenador nombra lo suyo (feature 012). Nulo sin servidor.
  final RepositorioComunidades? comunidades;

  /// A quién se le entregó cada plan, para leer a un nadador que tiene un
  /// plan suelto y ningún macrociclo (hallazgo del recorrido de la 010).
  ///
  /// Va aparte de `asignaciones`, que es la lista ya cargada para pintar los
  /// planes: esto es el repositorio, porque la lectura pregunta por nadador.
  final RepositorioAsignaciones? asignacionesDelEntrenador;

  /// Hoy. Entra como dato y no como `DateTime.now()` dentro de la pantalla
  /// para que una prueba pueda fijarlo: la feature 007 tuvo cuatro pruebas
  /// del HUB que se pusieron rojas solas al cambiar el día.
  final DateTime hoy;

  /// Lo que `Ajustes` necesita. Todo de quien está dentro y de nadie más.
  final String uid;
  final String? nadadorId;
  final RepositorioPerfil repositorioPerfil;
  final OperacionesDelServidor? operaciones;
  final Identidad? identidad;
  final LectorDeConstancias? constancias;
  final DerechosDelTitular? derechos;

  /// Su suscripción y su cuota (feature 020). Nulo sin Firestore, y entonces
  /// la fila no aparece en vez de aparecer y no llevar a ninguna parte.
  final SuscripcionesQueSeLeen? suscripciones;
  final ValueChanged<Apariencia>? alElegirApariencia;

  /// Solo en modo local: el conmutador de recorrido (decisión D13).
  final Widget? conmutadorDeRecorrido;

  /// La herramienta del entrenador para abrir la app como uno de sus
  /// nadadores. **Nula en el recorrido del nadador**: allí le hablaba de una
  /// pestaña que no tiene, y su perfil se abre solo, desde su cuenta.
  final Widget? selectorDePerfil;
}

/// El icono de cada destino. Lo único de Flutter que el reparto necesita.
IconData iconoDe(Destino destino, {bool activo = false}) {
  return switch (destino) {
    Destino.generar =>
      activo ? Icons.auto_awesome : Icons.auto_awesome_outlined,
    Destino.verPlan => activo ? Icons.pool : Icons.pool_outlined,
    Destino.home => activo ? Icons.home : Icons.home_outlined,
    Destino.analisis => activo ? Icons.timeline : Icons.timeline_outlined,
    Destino.ajustes => activo ? Icons.settings : Icons.settings_outlined,
  };
}

/// Qué se pinta en un destino para un rol.
///
/// La decisión de **qué le toca** no está aquí: está en `reparto`, en el
/// dominio. Aquí solo se traduce a widgets.
Widget contenidoDe(Destino destino, Rol rol, ContextoDelHub ctx) {
  final queHay = reparto(destino, rol);

  return switch (queHay) {
    TodaviaNo() => TodaviaNoHay(destino: destino, queHay: queHay),
    Contiene(contenido: final contenido) => _pantallaDe(contenido, ctx),
  };
}

Widget _pantallaDe(Contenido contenido, ContextoDelHub ctx) {
  return switch (contenido) {
    Contenido.generadorYEditor => _GenerarDelEntrenador(ctx: ctx),
    Contenido.peticionDelNadador => PeticionDelNadador(
      nadadorId: ctx.nadadorId,
      nadadores: ctx.nadadores,
      peticiones: ctx.peticiones,
      estaRetenida: ctx.estaRetenida,
      alReintentarLoRetenido: ctx.alReintentarLoRetenido,
      almacen: ctx.almacen,
    ),
    Contenido.planesDelEntrenador => PlanesDelEntrenador(
      // **La misma llave que `Análisis`, y por el mismo motivo** (hallazgo 3 de
      // la 018). Este destino cachea DOS listas de nadadores: los chips con
      // los que filtra sus planes, y la pestaña `Nadadores`, que es
      // `PantallaPerfiles` construida aquí dentro. Las dos se cargan en
      // `initState` y nada las volvía a leer.
      //
      // El contador existía desde la feature 012 y se gastaba en una sola
      // pantalla. Así que él aceptaba a alguien, la veía en `Análisis` y no
      // aquí, y eso parecía un filtro raro cuando era el mismo defecto.
      //
      // La llave va **aquí y no dentro**: al cambiar, este estado se monta de
      // nuevo y con él su subarbol, `PantallaPerfiles` incluida. Ponerla
      // también ahí sería una segunda declaración de lo mismo.
      key: ValueKey('planes-del-entrenador-${ctx.vecesQueCambioLaComunidad}'),
      queMirar: ctx.queMirar,
      idsQueMirar: ctx.idsQueMirar,
      alQuitarElFiltro: ctx.alQuitarElFiltro,
      planes: ctx.planes,
      asignaciones: ctx.asignaciones,
      nadadores: ctx.nadadores,
      versionMetodologia: ctx.versionMetodologia,
      alEntregar: ctx.alEntregar,
      alAprobar: ctx.alAprobar,
      quienPuedeRecibir: ctx.quienPuedeRecibir,
      alEmpezarUnMacrociclo: ctx.alEmpezarUnMacrociclo == null
          ? null
          : (ficha) => ctx.alEmpezarUnMacrociclo!(ficha),
      alVerSuMacrociclo: ctx.alVerSuMacrociclo,
      quienTieneMacrociclo: ctx.quienTieneMacrociclo,
      alSacarDeLaComunidad: ctx.alSacarDeLaComunidad,
      alPedirElPago: ctx.alPedirElPago,
      alPedirElAlcanceDeVideo: ctx.alPedirElAlcanceDeVideo,
      losVideosDe: ctx.losVideosDe,
      alMarcarElVideoVisto: ctx.alMarcarElVideoVisto,
      alBorrarElPlan: ctx.alBorrarElPlan,
      cargarElPlan: ctx.cargarElPlan,
      alCrearFicha: ctx.alCrearFicha,
      alInvitarConCodigo: ctx.alInvitarConCodigo,
      alInvitarPorCorreo: ctx.alInvitarPorCorreo,
      alRetirarInvitacion: ctx.alRetirarInvitacion,
      invitacionesPendientes: ctx.invitacionesPendientes,
      codigoEmitido: ctx.codigoEmitido,
      fichaRecienCreada: ctx.fichaRecienCreada,
    ),
    // El `Análisis` del entrenador (feature 010). El destino llevaba desde la
    // 007 con un «todavía no» que nombraba a esta feature por su número.
    //
    // **Los registros entran por `registrosDelEntrenador`**, que es el lector
    // del servidor: su teléfono nunca escribió las respuestas de ella, así que
    // «gana lo local» no tiene nada que ganar (decisión D3).
    Contenido.analisisDelEntrenador =>
      ctx.registrosDelEntrenador == null || ctx.macrociclosDelEntrenador == null
          ? const Padding(
              padding: EdgeInsets.all(Espaciado.amplio),
              child: EstadoVacio(
                key: Key('sin-donde-leer-el-analisis'),
                icono: Icons.timeline_outlined,
                titulo: 'No hay de dónde leer las respuestas',
                queHacer:
                    'El análisis lee lo que tus nadadores escribieron en el '
                    'servidor. Entra con tu cuenta para verlo.',
              ),
            )
          : PantallaAnalisis(
              // **Se vuelve a leer cuando cambia quién es suyo** (feature 012).
              // Esta pantalla carga su lista en `initState` y nada la
              // despertaba: el recorrido del quickstart aceptó a alguien y
              // `Análisis` siguió sin ella hasta recargar la app. La clave
              // cambia al aceptar o al sacar, y eso basta para que Flutter
              // monte un estado nuevo y lea otra vez.
              key: ValueKey('analisis-${ctx.vecesQueCambioLaComunidad}'),
              nadadores: ctx.nadadores,
              macrociclos: ctx.macrociclosDelEntrenador!,
              planes: ctx.repositorioPlanes!,
              registros: ctx.registrosDelEntrenador!,
              molestias: ctx.molestias,
              peticiones: ctx.peticionesDeFeedback,
              // Para los nadadores con un plan entregado y sin macrociclo,
              // que es lo que dejaban las features 003 y 007.
              asignaciones: ctx.asignacionesDelEntrenador,
              hoy: ctx.hoy,
            ),
    Contenido.homeDelEntrenador => HomeDelEntrenador(
      resumen: ctx.resumenDelEntrenador,
      // El encuentro virtual (021): sus plazas viven en su portada.
      plazasDeEncuentro: ctx.plazasDeEncuentro,
      alOfrecerUnaPlaza: ctx.alOfrecerUnaPlaza,
      alRetirarUnaPlaza: ctx.alRetirarUnaPlaza,
      // La sesion presencial (022): sus horas tambien.
      horasAbiertas: ctx.horasAbiertas,
      devolucionesPendientes: ctx.devolucionesPendientes,
      alMarcarDevolucionResuelta: ctx.alMarcarDevolucionResuelta,
      alAbrirUnaHora: ctx.alAbrirUnaHora,
      alRetirarUnaHora: ctx.alRetirarUnaHora,
      alNoPoderAsistir: ctx.alNoPoderAsistir,
      noSePudoContar: ctx.noSePudoContar,
      alMirar: ctx.alMirar,
      // Aparte del resumen, y a propósito: un fallo leyendo solicitudes no
      // puede llevarse la portada (hallazgo 4 de la 018).
      ingresosEsperando: ctx.ingresosEsperando,
      noSePudieronLeerLosIngresos: ctx.noSePudieronLeerLosIngresos,
      alVerLasSolicitudes: ctx.alVerLasSolicitudes,
    ),
    // `Ver Plan` del nadador (feature 009): su macrociclo entero, y **su
    // sesión de hoy cuando no tiene ninguno** (M23). La sesión de hoy se
    // construye igual que antes, con su provider: lo que cambió es que va
    // dentro, como respaldo, en lugar de ser el contenido del destino.
    Contenido.miMacrociclo =>
      ctx.macrociclos == null || ctx.nadadorId == null
          ? ChangeNotifierProvider<EstadoNadador>.value(
              value: ctx.nadador,
              child: PantallaSesionDelDia(selector: ctx.selectorDePerfil),
            )
          : PantallaMiMacrociclo(
              nadadorId: ctx.nadadorId!,
              macrociclos: ctx.macrociclos!,
              planes: ctx.repositorioPlanes!,
              registros: ctx.registrosDelNadador!,
              hoy: ctx.hoy,
              // Para que pueda marcar desde cualquier sesión del macrociclo,
              // con el mismo formulario de la feature 003.
              estado: ctx.nadador,
              sinMacrociclo: ChangeNotifierProvider<EstadoNadador>.value(
                value: ctx.nadador,
                child: PantallaSesionDelDia(selector: ctx.selectorDePerfil),
              ),
            ),
    Contenido.miProgreso => ChangeNotifierProvider<EstadoNadador>.value(
      value: ctx.nadador,
      child: const PantallaMiProgreso(),
    ),
    Contenido.homeDelNadador => ChangeNotifierProvider<EstadoNadador>.value(
      value: ctx.nadador,
      child: HomeDelNadador(irAVerPlan: ctx.irAVerPlan),
    ),
    Contenido.ajustes => PantallaAjustes(
      // **El cupo, por fin suministrado** (021, FR-013). `plazasOcupadas`
      // llevaba desde la 020 atravesando cuatro capas sin que nadie lo diera,
      // asi que era siempre nulo y ninguna pantalla decia cuantas plazas
      // quedan. El cupo ya se hacia cumplir en el servidor; lo que faltaba
      // era ensenarlo antes de pedir datos de pago.
      plazasOcupadas: ctx.plazasOcupadas,
      uid: ctx.uid,
      nadadorId: ctx.nadadorId,
      repositorioPerfil: ctx.repositorioPerfil,
      operaciones: ctx.operaciones,
      identidad: ctx.identidad,
      constancias: ctx.constancias,
      derechos: ctx.derechos,
      alElegirApariencia: ctx.alElegirApariencia,
      conmutadorDeRecorrido: ctx.conmutadorDeRecorrido,
      comunidades: ctx.comunidades,
      alSalirDeLaComunidad: ctx.alSalirDeLaComunidad,
      dondeEsta: ctx.dondeEsta,
      // **Y escuchándolo** (A6, su hallazgo 4): la página de «Con quién
      // entrenas» se empuja al Navigator y no la vuelve a construir nadie.
      dondeEstaEnVivo: ctx.nadador.dondeEstaEnVivo,
      nombreDeMiComunidad: ctx.nombreDeMiComunidad,
      alRetirarSolicitud: ctx.alRetirarSolicitud,
      alPedirEntrar: ctx.alPedirEntrar,
      alCanjearUnCodigo: ctx.alCanjearUnCodigo,
      suscripciones: ctx.suscripciones,
      // Lo que entrena, venga de su entrenador o de su mes de prueba. Sin
      // esto, Ajustes le decía que necesitaba un entrenador «para recibir un
      // plan» teniendo uno delante (recorrido del Pixel 7).
      yaTienePlan: ctx.nadador.plan != null,
    ),
  };
}

/// El `Generar` del entrenador: el generador y el editor en un mismo destino.
///
/// Son dos pantallas y un solo sitio porque así el plan recién generado se
/// revisa **sin cambiar de destino** (FR-009). El `IndexedStack` mantiene las
/// dos vivas: lo escrito a medias en una sigue ahí al volver de la otra.
class _GenerarDelEntrenador extends StatefulWidget {
  const _GenerarDelEntrenador({required this.ctx});

  final ContextoDelHub ctx;

  @override
  State<_GenerarDelEntrenador> createState() => _GenerarDelEntrenadorState();
}

class _GenerarDelEntrenadorState extends State<_GenerarDelEntrenador> {
  int _cual = 0;

  @override
  void initState() {
    super.initState();
    final pedida = widget.ctx.subPestanaDeGenerar;
    if (pedida != null) _cual = pedida;
  }

  @override
  void didUpdateWidget(_GenerarDelEntrenador anterior) {
    super.didUpdateWidget(anterior);

    // **Solo cuando cambia**, no en cada reconstrucción: si no, tocar otra
    // sub-pestaña a mano se desharía sola en el siguiente build.
    final pedida = widget.ctx.subPestanaDeGenerar;
    if (pedida != null && pedida != anterior.ctx.subPestanaDeGenerar) {
      setState(() => _cual = pedida);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.ctx;

    return Column(
      key: const Key('generar-del-entrenador'),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Espaciado.amplio,
            vertical: Espaciado.corto,
          ),
          // **Sin iconos, y entonces caben.**
          //
          // Esto se desplazaba en horizontal porque «Demostración» pedía 169
          // px —medido en `el_cuarto_segmento_cabe_test.dart`—. **Esos 169 px
          // eran de la fuente de las pruebas**, la misma trampa que escondía
          // las etiquetas de la barra del HUB: bajo `flutter test` cada
          // carácter es un cuadrado del tamaño de la letra. Con la fuente de
          // verdad «Demostración» ocupa 78,5 px.
          //
          // Las cuentas reales, a 14 px: con icono los cuatro piden 435 px y
          // en un Pixel 7 hay 380, así que no cabían y por eso se cortaban.
          // **Sin icono piden 331 y sí caben.** Y los iconos no hacían falta:
          // «Generador», «Editor», «Solicitudes» y «Demostración» se explican
          // solos.
          //
          // **Y aun así no caben, y por eso la barra lo dice.** El recorrido
          // del quickstart de la 013 (T073) volvió a encontrar «Demostración»
          // cortada en el Pixel 7 con los iconos ya quitados: esos 331 px son
          // del texto, y `SegmentedButton` añade su propio relleno y un ancho
          // mínimo por segmento que la cuenta no tenía dentro. Medir el texto
          // no basta cuando quien decide el ancho es el componente, que es la
          // cuarta vez que este proyecto se equivoca midiendo así.
          //
          // `BarraDesplazable` no intenta que quepa: hace visible que hay
          // más. Si cabe, no se ve nada.
          child: BarraDesplazable(
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Generador')),
                ButtonSegment(value: 1, label: Text('Editor')),
                ButtonSegment(value: 2, label: Text('Solicitudes')),
                // El catálogo del mes de demostración (feature 013). **Aquí y no
                // en un sexto destino**, por la misma razón que la cola de la
                // 008 y las solicitudes de la 012: confirmar qué se puede
                // generar es generación, y los cinco destinos del HUB —con el
                // cerrojo de la 007 que mide si sus cinco etiquetas caben a 320
                // px— no se mueven.
                ButtonSegment(value: 3, label: Text('Demostración')),
              ],
              selected: {_cual},
              onSelectionChanged: (cual) => setState(() => _cual = cual.first),
            ),
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _cual,
            children: [
              PantallaPeticion(
                biblioteca: ctx.biblioteca,
                indiceTerminos: ctx.indiceTerminos,
                // La misma llamada que usa la lista de nadadores, con lo que
                // él acaba de escribir encima (017).
                cargarNadadores: ctx.alEmpezarUnMacrociclo == null
                    ? null
                    : ctx.nadadores.listar,
                // Borradores incluidos: `macrocicloPorNadador` no filtra
                // por estado, y el caso que importa es el de hace una hora.
                macrocicloEnCurso: ctx.macrociclosDelEntrenador == null
                    ? null
                    : (nadadorId) async {
                        final cual = await ctx.macrociclosDelEntrenador!
                            .macrocicloPorNadador();
                        final id = cual[nadadorId];
                        if (id == null) return null;
                        return ctx.macrociclosDelEntrenador!.obtener(id);
                      },
                alPedirMacrociclo: ctx.alEmpezarUnMacrociclo == null
                    ? null
                    : (ficha, peticion) => ctx.alEmpezarUnMacrociclo!(
                        ficha,
                        desdeElGenerador: peticion,
                      ),
                alGenerar: (generado) {
                  // Lo generado se abre en el editor, aquí mismo.
                  ctx.alGenerar(generado);
                  setState(() => _cual = 1);
                },
              ),
              ChangeNotifierProvider<EstadoEditor>.value(
                value: ctx.editor,
                child: PantallaEditor(alRevisarPlan: ctx.alRevisarPlan),
              ),
              // La cola vive aquí, junto al generador y el editor, y no en un
              // sexto destino: los cinco del HUB no cambian, y con ellos se
              // quedan quietos los cerrojos de la feature 007 —incluido el
              // que mide si las cinco etiquetas caben a 320 px.
              ColaDelEntrenador(
                peticiones: ctx.peticiones,
                nadadores: ctx.nadadores,
                molestias: ctx.molestias,
                planes: ctx.repositorioPlanes,
                biblioteca: ctx.biblioteca,
                versionMetodologia: ctx.versionMetodologia,
                alCerrar: ctx.alCerrarPeticion,
                solicitudes: ctx.solicitudes,
                miComunidad: ctx.miComunidad,
                alResolverIngreso: ctx.alResolverIngreso,
              ),
              if (ctx.demostracion case final demostracion?)
                CatalogoDelEntrenador(
                  demostracion: demostracion,
                  versionMetodologia: ctx.versionMetodologia,
                  alConfirmar: ctx.alConfirmarEstructura,
                )
              else
                // Sin servidor no hay catálogo: lo que se guardaría es su
                // firma, y eso no lo escribe ningún cliente. Decirlo es más
                // honesto que enseñarle una lista vacía que no podría llenar.
                const Padding(
                  key: Key('sin-catalogo-en-local'),
                  padding: EdgeInsets.all(Espaciado.amplio),
                  child: Aviso(
                    tono: TonoDeAviso.informativo,
                    titulo: 'El mes de demostración necesita servidor',
                    mensaje:
                        'Las tres estructuras que se ofrecen llevan tu firma, '
                        'y eso lo guarda el servidor. En modo local no hay '
                        'catálogo que confirmar.',
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
