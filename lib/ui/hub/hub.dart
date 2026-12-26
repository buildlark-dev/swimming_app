/// El HUB: la barra de cinco destinos y los dos recorridos.
///
/// Vivía dentro de `main.dart` hasta la feature 007. Salió aquí porque son dos
/// trabajos distintos —arrancar la app y disponerla— y porque esta feature
/// multiplica el segundo por dos recorridos (decisión D1).
///
/// Lo que decide **qué le toca a quién** no está en este archivo: está en
/// `lib/dominio/hub/destino.dart`, en Dart puro, y se comprueba sin pintar
/// nada. Aquí se monta lo que esa tabla dice.
///
/// Los contenidos se mantienen vivos en un `IndexedStack`: cambiar de destino
/// conserva lo escrito a medias (H8). Y como solo se construyen los del rol que
/// entró, **el contenido del otro recorrido no existe ni en memoria** (H6).
library;

import 'dart:async';
import 'package:natacion_app/datos/presencial/devoluciones_en_firestore.dart';
import 'package:natacion_app/dominio/presencial/peticion_de_devolucion.dart';
import 'package:natacion_app/datos/encuentro/encuentros_en_firestore.dart';
import 'package:natacion_app/datos/encuentro/encuentros_gastados_en_firestore.dart';
import 'package:natacion_app/datos/suscripcion/las_plazas_en_firestore.dart';
import 'package:natacion_app/datos/presencial/citas_en_firestore.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/dominio/presencial/citas_presenciales.dart';
import 'package:natacion_app/dominio/presencial/pedir_una_cita.dart';
import 'package:natacion_app/dominio/encuentro/encuentro.dart';
import 'package:natacion_app/dominio/encuentro/encuentros_gastados.dart';
import 'package:natacion_app/dominio/encuentro/plazas_de_encuentro.dart';
import 'package:natacion_app/dominio/encuentro/reservar_un_encuentro.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/componentes/ancho_de_lectura.dart';
import 'package:natacion_app/ui/componentes/margen_seguro.dart';
import 'package:natacion_app/ui/hub/cola_del_entrenador.dart';
import 'package:natacion_app/ui/comunidad/elegir_comunidad.dart';
import 'package:natacion_app/dominio/comunidad/membresia.dart';
import 'package:natacion_app/dominio/comunidad/solicitud_de_ingreso.dart';
import 'package:natacion_app/datos/firestore/invitaciones_firestore.dart';
import 'package:natacion_app/dominio/comunidad/invitacion.dart';
import 'package:natacion_app/datos/firestore/mis_nadadores.dart';
import 'package:natacion_app/dominio/consentimiento/quien_puede_recibir.dart';
import 'package:natacion_app/datos/firestore/molestias_firestore.dart';
import 'package:natacion_app/dominio/peticiones/molestias_enlazadas.dart';
import 'package:natacion_app/datos/firestore/consentimientos.dart';
import 'package:natacion_app/dominio/consentimiento/consentimiento.dart';
import 'package:natacion_app/datos/suscripcion/meses_gastados.dart';
import 'package:natacion_app/datos/suscripcion/suscripcion_en_firestore.dart';
import 'package:natacion_app/datos/local/almacen_local.dart';
import 'package:natacion_app/datos/local/repositorios_locales.dart';
import 'package:natacion_app/datos/perfil/repositorio_perfil.dart';
import 'package:natacion_app/datos/preferencias/apariencia.dart';
import 'package:natacion_app/datos/recursos/recursos_iniciales.dart';
import 'package:natacion_app/dominio/consentimiento/constancia.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/dominio/datos_personales/derechos_del_titular.dart';
import 'package:natacion_app/dominio/calculo/el_plan_de_ahora.dart';
import 'package:natacion_app/dominio/entidades/asignacion.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/hub/destino.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/ui/generacion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/hub/resumen_del_entrenador.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/dominio/sincronizacion/bandeja_salida.dart';
import 'package:natacion_app/dominio/sincronizacion/despertador.dart';
import 'package:natacion_app/ui/componentes/aviso.dart';
import 'package:natacion_app/ui/editor/estado_editor.dart';
import 'package:natacion_app/dominio/macrociclo/guardar_macrociclo.dart';
import 'package:natacion_app/dominio/macrociclo/leer_los_mesociclos.dart';
import 'package:natacion_app/ui/macrociclo/estructura.dart';
import 'package:natacion_app/ui/macrociclo/revisar_macrociclo.dart';
import 'package:natacion_app/ui/hub/contenidos.dart';
import 'package:natacion_app/ui/suscripcion/pedir_el_pago.dart';
import 'package:natacion_app/ui/nadador/resultado_de_pedir_el_alcance.dart';
import 'package:natacion_app/datos/video/elegir_con_image_picker.dart';
import 'package:natacion_app/dominio/video/elegir_un_video.dart';
import 'package:natacion_app/datos/video/medir_con_video_player.dart';
import 'package:natacion_app/datos/video/los_videos_en_firestore.dart';
import 'package:natacion_app/dominio/video/los_videos_de.dart';
import 'package:natacion_app/datos/video/video_en_storage.dart';
import 'package:natacion_app/dominio/video/guardar_un_video.dart';
import 'package:natacion_app/dominio/suscripcion/cuota_del_mes.dart';
import 'package:natacion_app/dominio/video/mandar_un_video.dart' as dominio;
import 'package:natacion_app/ui/hub/repositorios_del_hub.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/nadador/perfil_activo.dart';
import 'package:natacion_app/ui/planes/pantalla_plan.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

/// La casa de la app: cinco destinos, dos recorridos.
class PantallaPrincipal extends StatefulWidget {
  const PantallaPrincipal({
    super.key,
    required this.recursos,
    this.cuenta,
    this.modoLocal = false,
    this.repositorios,
    this.hoyParaPruebas,
    this.alElegirApariencia,
  });

  final RecursosIniciales recursos;

  /// Quién tiene la sesión abierta. Nula en [modoLocal].
  final Cuenta? cuenta;

  /// Sin servidor: no hay cuentas, no hay consentimiento y no hay dónde
  /// guardar nada. Es el modo de desarrollo, y va rotulado.
  final bool modoLocal;

  /// Para que la app entera se repinte cuando alguien elige la apariencia en
  /// Ajustes. Nula en pruebas.
  final ValueChanged<Apariencia>? alElegirApariencia;

  /// Para pruebas: repositorios ya sembrados.
  ///
  /// En la app no se pasa, y se construyen de los recursos. Existe porque sin
  /// esto el recorrido del nadador no se podía comprobar: los repositorios se
  /// creaban dentro del estado y no había forma de sembrar ni un nadador.
  final RepositoriosDelHub? repositorios;

  /// Para pruebas: qué día es hoy.
  ///
  /// En la app no se pasa y es `DateTime.now()`. Existe porque una prueba
  /// anclada al día real se pone roja sola: pasó en la feature 007 con cuatro
  /// pruebas del HUB que fallaron el 2026-11-02 sin que nadie tocara el
  /// código.
  final DateTime? hoyParaPruebas;

  @override
  State<PantallaPrincipal> createState() => _PantallaPrincipalState();
}

class _PantallaPrincipalState extends State<PantallaPrincipal> {
  /// Se abre en `Home`, para los dos roles (decisión D3).
  Destino _destino = Destino.home;

  /// Cuántas solicitudes esperan, y por qué no se supo si no se supo.
  ///
  /// **Se leen aparte del resumen** (hallazgo 4 de la 018). El resumen se
  /// construye de los planes dentro del `try` de `_recargar`; si el recuento
  /// viviera ahí, un fallo leyendo solicitudes borraría la portada. La cola ya
  /// había aprendido lo mismo y lo dejó escrito: lee sus ingresos en su propio
  /// método, «aparte de `_cargar` a propósito».
  int? _ingresosEsperando;
  String? _noSePudieronLeerLosIngresos;

  /// La sub-pestaña de `Generar` a la que se pidió ir, si se pidió alguna.
  int? _subPestanaDeGenerar;

  /// En modo local no hay rol que consultar, así que se elige a propósito
  /// (decisión D13). Adivinarlo sería peor.
  Rol _recorridoLocal = Rol.entrenador;

  @override
  void initState() {
    super.initState();
    unawaited(_cargar());
    // **Los dos extremos de la 021 se enganchan aquí.** Sin esto, el lector de
    // plazas y el del cupo estarían construidos y nunca se les preguntaría:
    // exactamente el defecto que esta feature existe para cerrar.
    unawaited(_cargarLasPlazas());
    unawaited(_cargarLasHoras());
    // **Y sus devoluciones pendientes** (029). Se leen al entrar, porque una
    // petición que solo aparece si él pulsa algo no se le queda delante.
    unawaited(_cargarLasDevoluciones());
    unawaited(_cargarElCupo());

    // **El HUB se entera de dónde está ella** (feature 012).
    //
    // `ContextoDelHub` se construye en este `build`, así que lo que le pasa a
    // `_nadador` no repinta Ajustes por sí solo: las pantallas que viven bajo
    // su `ChangeNotifierProvider` sí, pero `dondeEsta` viaja por el contexto.
    // El recorrido del quickstart lo enseñó así: salió de la comunidad, el
    // servidor la sacó de verdad, y la tarjeta siguió diciendo «perteneces a
    // Club Acuático del Valle» hasta recargar la app.
    _nadador.addListener(_repintar);
  }

  void _repintar() {
    if (mounted) setState(() {});
  }

  /// Particionado por cuenta: dos hermanos con el mismo teléfono no comparten
  /// ni una clave, tampoco en la bandeja de salida (garantía A9).
  late final AlmacenLocal _almacen = AlmacenPreferencias(
    cuentaId: widget.cuenta?.id,
  );

  /// Su comunidad, cuando quien abre es un entrenador (feature 012).
  ///
  /// **Es su propio identificador de cuenta**: «una comunidad por entrenador»
  /// es un hecho de la clave. De aquí dependen las cinco consultas del
  /// entrenador: desde que la frontera existe, ninguna se puede hacer sin
  /// filtro.
  String? get _miComunidad {
    final cuenta = widget.cuenta;
    if (cuenta == null || cuenta.rol != Rol.entrenador) return null;
    return cuenta.id;
  }

  late final RepositoriosDelHub _repos =
      widget.repositorios ??
      RepositoriosDelHub.de(
        widget.recursos,
        _almacen,
        miComunidadId: _miComunidad,
      );

  /// Sus propios datos de cuenta, para Ajustes. Sin servidor, vacíos: se ven
  /// pero no hay nada guardado que mostrar.
  late final RepositorioPerfil _repositorioPerfil =
      widget.recursos.firestore == null
      ? RepositorioPerfilEnMemoria()
      : RepositorioPerfilFirestore(widget.recursos.firestore!);

  /// Su suscripción y su cuota (feature 020). Nula sin servidor, y entonces la
  /// fila de Ajustes no aparece: mejor que aparezca y no lleve a ningún sitio.
  ///
  /// El conteo entra inyectado desde `contarMesesGastados`, que es su única
  /// casa, en vez de que este repositorio escriba la consulta otra vez.
  late final SuscripcionesQueSeLeen? _suscripciones =
      widget.recursos.firestore == null
      ? null
      : SuscripcionEnFirestore(
          firestore: widget.recursos.firestore!,
          contarGastados: (nadadorId, desde, hasta) => contarMesesGastados(
            widget.recursos.firestore!,
            nadadorId,
            desde,
            hasta,
          ),
        );

  /// La constancia del consentimiento, para poder verla. Nula sin servidor.
  late final LectorDeConstancias? _constancias =
      widget.recursos.firestore == null
      ? null
      : ConstanciasFirestore(widget.recursos.firestore!);

  /// Las molestias que sus nadadores ya contaron en sus sesiones, para que las
  /// vea al abrir una petición. **Solo lee**: nada de esta feature las copia
  /// (FR-038). Nulo sin servidor.
  late final LectorDeMolestias? _molestias = widget.recursos.firestore == null
      ? null
      : MolestiasFirestore(
          widget.recursos.firestore!,
          // Acotado a los suyos, igual que las otras cinco (feature 012).
          mios: _miComunidad == null
              ? null
              : MisNadadores(
                  db: widget.recursos.firestore!,
                  comunidadId: _miComunidad!,
                ),
        );

  /// Acepta o rechaza a quien pidió entrar (feature 012, FR-011).
  ///
  /// **Pasa por el servidor**, y por una razón más fuerte que la de cerrar una
  /// petición: aceptar escribe la pertenencia en la ficha de ella y cierra la
  /// solicitud, y media aceptación es una nadadora que no pertenece a nadie y
  /// que ya no tiene solicitud que enseñar (garantía F5).
  ///
  /// Nulo sin servidor, y entonces la cola no pinta los botones: uno que no
  /// lleva a ninguna parte es peor que no tenerlo.
  AlResolverIngreso? get _resolverIngreso {
    final operaciones = widget.recursos.operaciones;
    if (operaciones == null) return null;

    return ({required String nadadorId, required bool acepto}) async {
      if (acepto) {
        await operaciones.aceptarIngreso(nadadorId: nadadorId);
        if (mounted) setState(() => _vecesQueCambioLaComunidad++);
        // La acaba de aceptar: ya es suya, y lo que vea de ella tiene que
        // contarla. Sin esto seguiría sin aparecer hasta el siguiente arranque.
        await _recargar();
      } else {
        await operaciones.rechazarIngreso(nadadorId: nadadorId);
      }
      // Resuelta de un modo u otro, ya no espera: la portada deja de decir que
      // alguien quiere entrar. Un aviso que sobrevive a su causa es una
      // mentira con fecha.
      await _contarLosIngresos();
    };
  }

  /// Inscribir a una nadadora: crear su ficha e invitarla (feature 028).
  ///
  /// **Nulo sin servidor**, por lo mismo que la cola de ingresos: un control que
  /// no lleva a ninguna parte es peor que no tenerlo.
  ///
  /// Crear la ficha va **contra Firestore** y no por el servidor, porque la
  /// regla reparada es su puerta: una llamada al servidor usaría el SDK de
  /// administrador, que no pasa por reglas, y la reparación no protegería nada.
  /// Emitir y canjear **sí** van por el servidor, porque el código lo genera él
  /// y nunca el cliente.
  Future<String> Function(String nombre)? get _crearUnaFicha {
    final db = widget.recursos.firestore;
    final suCuenta = widget.cuenta?.id;
    if (db == null || suCuenta == null) return null;
    final invitaciones = InvitacionesFirestore(
      db: db,
      // **Su id de CUENTA**, que es tambien el de su comunidad. Nunca un id de
      // ficha: la ficha que se va a crear no existe todavia.
      cuentaDelEntrenador: suCuenta,
    );
    return (nombre) async {
      final fichaId = await invitaciones.crearFicha(nombre: nombre);
      if (mounted) setState(() => _ultimaFichaCreada = fichaId);
      // Acaba de nacer suya: lo que lea de sus nadadoras tiene que contarla.
      // Sin esto no aparecería hasta el siguiente arranque, que es exactamente
      // el defecto que el recorrido del 2026-12-24 encontró cuatro veces.
      await _recargar();
      return fichaId;
    };
  }

  Future<void> Function(String fichaId)? get _invitarConCodigo {
    final operaciones = widget.recursos.operaciones;
    if (operaciones == null) return null;
    return (fichaId) async {
      // El código vuelve para que él lo lea en voz alta. No se guarda nada de
      // ella por este camino.
      final codigo = await operaciones.emitirInvitacion(nadadorId: fichaId);
      if (mounted) setState(() => _ultimoCodigoEmitido = codigo);
      await _leerSusInvitaciones();
    };
  }

  Future<void> Function(String fichaId, String correo)? get _invitarPorCorreo {
    final operaciones = widget.recursos.operaciones;
    if (operaciones == null) return null;
    return (fichaId, correo) async {
      await operaciones.emitirInvitacion(nadadorId: fichaId, correo: correo);
    };
  }

  Future<void> Function(String codigo)? get _canjearUnCodigo {
    final operaciones = widget.recursos.operaciones;
    if (operaciones == null) return null;
    return (codigo) async {
      await operaciones.canjearInvitacion(codigo: codigo);
      // Acaba de entrar: lo suyo cambia de sitio y la pantalla tiene que
      // contarlo.
      if (mounted) setState(() => _vecesQueCambioLaComunidad++);
      await _recargar();
    };
  }

  /// Lee sus invitaciones pendientes. **Va contra Firestore**, como su lista
  /// de nadadoras, y por la misma razon: la regla es su puerta.
  Future<void> _leerSusInvitaciones() async {
    final db = widget.recursos.firestore;
    final suCuenta = widget.cuenta?.id;
    if (db == null || suCuenta == null) return;
    final leidas = await InvitacionesFirestore(
      db: db,
      cuentaDelEntrenador: suCuenta,
    ).lasQueEsperan();
    if (mounted) setState(() => _invitacionesPendientes = leidas);
  }

  Future<void> Function(String fichaId)? get _retirarUnaInvitacion {
    final operaciones = widget.recursos.operaciones;
    if (operaciones == null) return null;
    return (fichaId) async {
      await operaciones.retirarInvitacion(nadadorId: fichaId);
      await _leerSusInvitaciones();
      await _recargar();
    };
  }

  /// Confirmar una estructura del mes de demostración (feature 013).
  ///
  /// **Pasa por el servidor**, como aceptar a alguien en la comunidad y por una
  /// razón de la misma familia: lo que se guarda es su firma, y las reglas
  /// niegan a todo cliente —también al suyo— escribir en esa colección. Nulo
  /// sin servidor, y entonces la pantalla lo dice en lugar de ofrecer un botón
  /// que no puede terminar lo que empieza.
  ///
  /// `diasPorSemana` no se le pregunta: es el de la categoría (FR-016).
  AlConfirmarEstructura? get _confirmarEstructura {
    final operaciones = widget.recursos.operaciones;
    if (operaciones == null) return null;

    return ({
      required Categoria categoria,
      required String componenteAcentuado,
      required FaseAtr? faseAtr,
      required String titulo,
      required String paraQueSirve,
      required Estilo estiloObjetivo,
      required String pruebaObjetivo,
      required int duracionSesionMinutos,
      String? reemplazaA,
    }) async {
      await operaciones.confirmarEstructura(
        categoria: categoria.name,
        componenteAcentuado: componenteAcentuado,
        faseAtr: faseAtr?.name,
        titulo: titulo,
        paraQueSirve: paraQueSirve,
        estiloObjetivo: estiloObjetivo.name,
        pruebaObjetivo: pruebaObjetivo,
        diasPorSemana: categoria.sesionesPorSemana,
        duracionSesionMinutos: duracionSesionMinutos,
        versionMetodologia: widget.recursos.versionMetodologia,
        reemplazaA: reemplazaA,
      );
    };
  }

  /// El conmutador de recorrido del modo local. Vive en Ajustes (T053).
  Widget _conmutadorDeRecorrido() => SegmentedButton<Rol>(
    key: const Key('recorrido-en-modo-local'),
    segments: const [
      ButtonSegment(value: Rol.entrenador, label: Text('Entrenador')),
      ButtonSegment(value: Rol.nadador, label: Text('Nadador')),
    ],
    selected: {_recorridoLocal},
    onSelectionChanged: (cual) => setState(() => _recorridoLocal = cual.first),
  );

  /// Un solo estado de editor para todo el destino `Generar`, para que lo
  /// generado aparezca en el editor sin cambiar de sitio.
  late final EstadoEditor _editor = EstadoEditor(
    biblioteca: widget.recursos.biblioteca,
  );

  /// El recorrido del nadador (feature 003).
  ///
  /// **Escribir no consulta la red**, y lo que quede pendiente viaja cuando
  /// vuelva.
  late final EstadoNadador _nadador = EstadoNadador(
    sincronizador: Sincronizador(
      registros: _repos.registrosLocales,
      bandeja: BandejaLocal(_almacen),
      red: widget.recursos.red,
      transporte: widget.recursos.transporte,
      // **El segundo disparador del contrato, cableado** (feature 011).
      //
      // Sin esta línea la bandeja no se mira sola y lo que ella anota sin
      // señal solo sale cuando vuelve a abrir la app. Es el único sitio de
      // producción donde se pone, y `el_despertar_esta_cableado_test.dart`
      // vigila que siga aquí: lo que esta feature arregla es, literalmente,
      // algo construido, probado y nunca conectado.
      despertador: DespertadorDeReloj(),
      // Y lo que diga cada intento es lo que se sabe de la red (D1).
      alIntentar: widget.recursos.alIntentar,
    ),
    // Para que pueda preguntarle algo de una sesión que ya nadó (feature 010).
    // Nulo sin servidor, y entonces la pantalla no lo ofrece.
    peticiones: _repos.peticionesDeFeedback,
    // El mes de prueba de quien no es de nadie (feature 013).
    //
    // Los tres juntos o ninguno: sin repositorio no hay catálogo que leer, y
    // sin biblioteca no hay con qué componer el mes. `sePuedeOfrecerElMes` lo
    // comprueba, y las tres pantallas de la nadadora le ceden el sitio a la
    // oferta solo cuando es verdad.
    demostracion: _repos.demostracion,
    biblioteca: widget.recursos.biblioteca,
    versionMetodologia: widget.recursos.versionMetodologia,
    // El otro alcance (feature 019). **Otra instancia de la misma puerta**,
    // no otra clase: `PuertaFirestore` ya nace parametrizada por alcance.
    //
    // Y separada de la de datos de entrenamiento a propósito, porque conceder
    // uno no concede el otro (FR-023 de la 004). El día que alguien las
    // juntara «porque son lo mismo», una familia que autorizó anotar sesiones
    // habría autorizado grabar a su hija sin que se lo preguntaran.
    // **Y cómo manda ella un vídeo, que es el extremo que faltaba.**
    //
    // `guardarElVideo` y `VideoEnStorage` estaban escritos y probados desde la
    // 019 y no los construía nadie: para subir un vídeo había que escribir en
    // Firestore a mano. Aquí se construyen por primera vez.
    mandarUnVideo: _sePuedeMandarVideo ? _mandarUnVideo : null,
    // **El encuentro virtual (021).** `encuentrosAlMes` llevaba desde la 020
    // vendiendose en la fuente unica y ensenandose en la pantalla de niveles,
    // sin que nada lo entregara. Aqui se construye por primera vez quien sabe
    // de plazas y quien cuenta los encuentros gastados.
    plazasDeEncuentro: _plazasLibres,
    miEncuentro: _miEncuentro,
    porQueNoPuedeReservar: _porQueNoPuedeReservar,
    alReservarElEncuentro: _lasPlazas == null ? null : _reservarLaPlaza,
    horasAbiertas: _horasAbiertas,
    alPedirLaHora: _lasCitas == null ? null : _pedirLaHora,
    alTrasladarLaCita: _lasCitas == null ? null : _trasladarLaCita,
    alEscogerOtroHorario:
        widget.recursos.operaciones == null ? null : _escogerOtroHorario,
    alPedirLaDevolucion:
        widget.recursos.operaciones == null ? null : _pedirLaDevolucion,

    alSoltarLaPlaza: _lasPlazas == null ? null : _soltarLaPlaza,
    recuperarElVideoPerdido: _sePuedeMandarVideo
        ? _recuperarElVideoPerdido
        : null,
    puertaDeVideo: widget.recursos.firestore == null
        ? null
        : PuertaFirestore(widget.recursos.firestore!, alcance: Alcance.video),
    // Y cómo se le pide a su familia ese alcance.
    //
    // **Solo ese**: `alcances` lleva `video` y nada más, así que lo que ya
    // concedió sigue concedido con su fecha original. El servidor ya sabía
    // registrarlo —`emitirSolicitud` valida contra la lista desde la 004—; lo
    // que no existía era alguien que lo pidiera, y por eso ninguna familia lo
    // había consentido nunca.
    pedirAlcance: widget.recursos.operaciones == null
        ? null
        : ({required String nadadorId, required String canal}) =>
              widget.recursos.operaciones!.pedirConsentimiento(
                nadadorId: nadadorId,
                canal: canal,
                alcances: const {Alcance.video},
              ),
  );

  /// Lo que hay cargado para pintar. **La fuente de verdad son los
  /// repositorios**: esto es una copia que se recarga desde ellos.
  final List<Plan> _planes = [];
  final List<Asignacion> _asignaciones = [];

  ResumenDelEntrenador? _resumen;

  /// Por qué no se pudo contar, si no se pudo. La portada lo dice en lugar de
  /// girar sin fin.
  String? _noSePudoContar;

  /// Qué macrociclo tiene cada nadador: `nadadorId` -> `macrocicloId`.
  ///
  /// Se carga con **una sola consulta** junto con lo demás de la portada, no
  /// una por ficha.
  Map<String, String> _macrocicloDe = const {};

  /// Qué grupo de planes se vino a mirar desde la portada.
  QueMirar _queMirar = QueMirar.todos;

  Rol? get _rol => widget.modoLocal ? _recorridoLocal : widget.cuenta?.rol;

  bool get _esEntrenador => _rol == Rol.entrenador;

  /// Carga lo que el recorrido de quien entró necesita, y **solo eso**.
  ///
  /// La diferencia no es de comodidad: pedir la lista de planes es una lectura
  /// que las reglas le deniegan a un nadador, así que su recorrido tiene que
  /// llegar a lo suyo por sus asignaciones.
  Future<void> _cargar() async {
    if (_esEntrenador) {
      // **Sin `await` y aparte**: que no se puedan leer las solicitudes no
      // puede impedir que se cuenten los planes, ni al revés.
      unawaited(_contarLosIngresos());
      await _recargar();
    } else {
      await _abrirMiPerfil();
    }
  }

  /// **El nadador llega a lo suyo sin tocar nada** (T067).
  ///
  /// Antes su perfil solo se abría si elegía un chip en el selector del
  /// entrenador, y ese selector se alimenta de una lista que las reglas no le
  /// dejan leer: veía «Todavía no hay perfiles. Crea uno en la pestaña
  /// Nadadores» —sobre una pestaña que no tiene— y su plan no aparecía nunca.
  ///
  /// Ahora sale de su cuenta: su ficha, sus asignaciones, y de ahí su plan
  /// publicado.
  Future<void> _abrirMiPerfil() async {
    final nadadorId = widget.cuenta?.nadadorId;
    // **Siempre hay que contestarle algo** (feature 011, D4). Si esto vuelve
    // sin decir nada, su pantalla se queda en «todavía buscando» para
    // siempre, que es cambiar una mentira por un giro infinito.
    if (nadadorId == null) {
      _nadador.noSePudoAbrir('esta cuenta no tiene un perfil de nadador');
      return;
    }

    try {
      final nadador = await _repos.nadadores.obtener(nadadorId);
      if (nadador == null) {
        _nadador.noSePudoAbrir('no se encontró el perfil de esta cuenta');
        return;
      }

      final suyas = await _repos.asignaciones.deNadador(nadadorId);

      // De haber varios, **el de ahora**: el que contiene hoy. Misma regla que
      // `planDe`, que no se puede reutilizar entera aquí porque esa trabaja
      // sobre la lista completa de planes y el nadador no puede pedirla — así
      // que se comparte la elección, que es donde estaba el defecto.
      //
      // Esto se quedaba con el último que iterara la consulta. Desde la 009
      // cada mesociclo es un plan asignado, así que a Ana le tocó el Mesociclo
      // 3: su Home decía «Hoy no hay sesión» teniéndola, y su `Análisis` le
      // enseñaba sesiones de dentro de tres meses.
      final publicados = <Plan>[];
      for (final asignacion in suyas) {
        final candidato = await _repos.planes.obtener(asignacion.planId);
        if (candidato != null && candidato.estado == EstadoPlan.publicado) {
          publicados.add(candidato);
        }
      }

      final plan = elPlanDeAhora(
        publicados,
        widget.hoyParaPruebas ?? DateTime.now(),
      );

      final registros = plan == null
          ? <RegistroDeSesion>[]
          // Su teléfono y el servidor: entrar desde otro aparato no le
          // borra lo que ya había contestado.
          : await _repos.registrosDelNadador.obtenerDePlan(
              nadadorId,
              plan.id ?? '',
            );

      if (!mounted) return;
      _nadador.abrirComo(nadador, plan: plan, registros: registros);

      // **Y la segunda pregunta, aparte de la primera** (feature 012, FR-020).
      //
      // «¿Tengo plan?» ya está contestada arriba. «¿Pertenezco a algo?» es
      // otra, y de ella depende qué significa no tener plan. Va después de
      // `abrirComo` y sin bloquearlo: la pantalla sale con lo que hay y se
      // despierta cuando esto llegue, igual que las peticiones.
      unawaited(_averiguarDondeEsta(nadador));

      // **Y su mes de prueba (feature 013), desde aquí y no desde un widget.**
      //
      // La primera versión lo leía en el `initState` de `ElegirElMes`, y la
      // revisión encontró las dos cosas que eso rompía: esa pantalla solo se
      // monta cuando ella **no** tiene plan, así que a quien su entrenador ya
      // le publicó uno su mes no se leía nunca —y FR-035 dice que unirse no lo
      // esconde—; y el `IndexedStack` del HUB mantiene los destinos vivos, así
      // que ese `initState` corría una vez por sesión y una lectura fallida no
      // se repetía jamás.
      //
      // Aquí se lee para toda nadadora, en cada apertura y en cada cambio de
      // perfil, sin bloquear la pintura. Quien no tiene mes cuesta **una**
      // lectura: `elMioDe` sale en cuanto el documento no está.
      unawaited(_mirarSuMesDePrueba(nadadorId));

      await _nadador.sincronizar();
    } on FalloDeDatos catch (e) {
      // Sin red y sin caché, entra igual: su plan aparecerá cuando se pueda
      // leer. Dejarlo fuera de la app por un problema de lectura sería lo
      // contrario de lo que la feature 003 promete.
      //
      // **Pero se le dice que no se pudo**, en vez de dejarla mirando un
      // estado vacío que afirma algo falso o un giro que no termina. No se
      // sabe si tiene plan; eso es lo que la pantalla cuenta (D4).
      if (mounted) _nadador.noSePudoAbrir('$e');
    }
  }

  /// Cuántas veces ha cambiado quién pertenece a su comunidad en esta sesión.
  ///
  /// **Solo sirve para despertar a quien cachea su lista.** `Análisis` la lee
  /// en `initState` y nada la volvía a leer: el recorrido del quickstart
  /// aceptó a alguien y esa pantalla siguió sin ella hasta recargar la app.
  int _vecesQueCambioLaComunidad = 0;

  /// El ultimo codigo emitido, para que el lo lea en voz alta. **Vive solo en
  /// la pantalla**: no se guarda en ningun sitio, porque el documento ya lo
  /// tiene y una segunda copia seria una segunda cosa que borrar.
  String? _ultimoCodigoEmitido;

  /// La ficha con la que esta trabajando ahora mismo. **Id de FICHA**, nunca
  /// de cuenta.
  String? _ultimaFichaCreada;

  /// Sus invitaciones pendientes, con la fecha en que las emitio (FR-010).
  /// Caducar es silencioso, asi que esa fecha es lo unico que le avisa.
  List<Invitacion> _invitacionesPendientes = const [];

  /// Él la saca de su comunidad (feature 012, FR-025).
  ///
  /// Después de sacarla, su pantalla tiene que dejar de contarla: sin el
  /// recuento, seguiría apareciendo en sus listas hasta el siguiente arranque,
  /// que es la misma clase de defecto que la cola de peticiones ya tuvo.
  /// Si hay con qué subir un vídeo. **Nulo abajo significa que la pantalla no
  /// lo ofrece**, en vez de ofrecerlo y fallar (H12).
  bool get _sePuedeMandarVideo =>
      widget.recursos.firestore != null &&
      widget.recursos.almacenamiento != null &&
      _suscripciones != null;

  /// Elige, mide y guarda un vídeo suyo.
  ///
  /// La cuota se lee **al preguntar** y no de nada que corra (D2 de la 020), y
  /// el consentimiento se le pregunta a la misma puerta que ya decide si puede
  /// grabar: componer en vez de sustituir, que es el FR-010 de la 019.
  Future<ResultadoDeGuardar?> _mandarUnVideo() =>
      _guardarEsteVideo(ElegirConImagePicker());

  // --- El cupo, divulgado (021, FR-013) -----------------------------------

  int? _plazasOcupadas;

  /// Lee el conteo que el servidor ya lleva. **No cuenta nada nuevo.**
  Future<void> _cargarElCupo() async {
    final bd = widget.recursos.firestore;
    if (bd == null) return;
    final quedan = await LasPlazasEnFirestore(
      bd,
    ).cuantasQuedanEn(ClaveDeNivel.premium);
    if (!mounted) return;
    final total = niveles[ClaveDeNivel.premium]!.plazas;
    setState(() {
      // Nulo sigue siendo nulo: no se enseña un número que nadie ha contado.
      _plazasOcupadas = (quedan == null || total == null)
          ? null
          : total - quedan;
    });
  }

  // --- El encuentro virtual (021) -----------------------------------------

  /// Las horas abiertas para una sesion presencial (022).
  List<HoraAbierta> _horasAbiertas = const [];

  List<PlazaDeEncuentro> _plazasLibres = const [];
  PlazaDeEncuentro? _miEncuentro;
  List<PlazaDeEncuentro> _todasLasPlazas = const [];
  ResultadoDeReservar? _porQueNoPuedeReservar;

  /// Quien sabe de plazas. **Aqui se construye el adaptador**, que es lo
  /// unico que no se puede fingir con una firma.
  PlazasDeEncuentro? get _lasPlazas {
    final bd = widget.recursos.firestore;
    if (bd == null) return null;
    return EncuentrosEnFirestore(bd);
  }

  /// Quien cuenta los encuentros gastados.
  EncuentrosGastados? get _losGastados {
    final bd = widget.recursos.firestore;
    if (bd == null) return null;
    return EncuentrosGastadosEnFirestore(bd);
  }
  /// Quien sabe de citas presenciales. **Aquí se construye el adaptador**, que
  /// es lo único que no se puede fingir con una firma: la compuerta exige una
  /// construcción y no una anotación de tipo.
  CitasPresenciales? get _lasCitas {
    final bd = widget.recursos.firestore;
    if (bd == null) return null;
    return CitasEnFirestore(bd);
  }

  /// Baja al estado de ella lo que el HUB acaba de leer, **y avisa**.
  ///
  /// **Esto es lo que faltaba y por lo que la 021 y la 022 no le llegaban.**
  /// `_nadador` es un `late final`: su inicializador corre una sola vez, antes
  /// de que terminen las lecturas que arranca `initState`. Con campos finales,
  /// lo leído se quedaba en el HUB. El recorrido del 2026-12-24 lo midió:
  /// `horas recibidas = 2` en la consola y «Todavía no hay horas abiertas» en
  /// la pantalla.
  ///
  /// Va en **un solo sitio** y lo llaman todos los cargadores, para que no se
  /// pueda poner al día una lista y olvidar la otra: ese olvido es la forma
  /// exacta del defecto que esto arregla.
  void _ponerAlDiaLoDeElla({bool? noSePudoLeerLasHoras}) {
    _nadador.loDeLasReservas(
      plazas: _plazasLibres,
      encuentro: _miEncuentro,
      encuentroPuesto: true,
      porQueNo: _porQueNoPuedeReservar,
      porQueNoPuesto: true,
      horas: _horasAbiertas,
      noSePudoLeerLasHoras: noSePudoLeerLasHoras,
      miCuentaId: widget.cuenta?.id,
    );
  }

  /// Lee las horas abiertas y separa la cita suya.
  Future<void> _cargarLasHoras() async {
    final puerto = _lasCitas;
    if (puerto == null) return;
    final ahora = widget.hoyParaPruebas ?? DateTime.now();
    try {
      final horas = await puerto.horasAbiertas(
        ahora,
        ahora.add(const Duration(days: diasDeCalendarioDeCitas)),
      );
      if (!mounted) return;
      setState(() => _horasAbiertas = horas);

      // **Y se relee su cita, que es la mitad que faltaba** (029, T039).
      //
      // `citaPuesta` existía y **nadie se la pasaba**: dos apariciones en todo
      // `lib/`, su declaración y su uso, así que `_miCita` no se escribía nunca
      // y una cita confirmada **se desvanecía al recargar**. Este es su primer
      // llamante.
      //
      // Va por el id de la FICHA, que la regla compara con `request.auth.uid`.
      final fichaId = widget.cuenta?.nadadorId;
      if (fichaId != null) {
        final suCita = await puerto.laCitaDe(fichaId);
        if (!mounted) return;
        _nadador.loDeLasReservas(cita: suCita, citaPuesta: true);
      }

      _ponerAlDiaLoDeElla(noSePudoLeerLasHoras: false);
    } on Exception {
      // No se inventa una lista si no se pudo leer. **Pero tampoco se calla:**
      // antes, un fallo de lectura se le enseñaba a la familia como la frase
      // «Todavía no hay horas abiertas», que afirma algo distinto y falso. Son
      // dos estados y ahora se distinguen, igual que se distinguieron los tres
      // motivos del enlace del acudiente.
      if (!mounted) return;
      _ponerAlDiaLoDeElla(noSePudoLeerLasHoras: true);
    }
  }

  /// Pide una hora **y abre su pago**, que es lo que el botón dice (029, T027).
  ///
  /// **Hasta esta feature solo sostenía la hora.** El control se llama
  /// `pagar-la-cita` y está etiquetado «Pagar y reservar esta hora», y su
  /// manejador llamaba a `sostenerLaHora` y nada más: la app le enseñaba a una
  /// familia una frase que no era verdad de lo que el botón hacía. La clave se
  /// queda y no se renombra —el defecto estaba en el manejador, no en el
  /// nombre—.
  ///
  /// **Las dos identidades, y las dos hacen falta.** `sostenidaPor` lo compara
  /// la regla con `request.auth.uid`, así que la retención va con el id de la
  /// CUENTA; la cita y el pago van con el id de la FICHA, que para una ficha
  /// que él inscribió **no es el mismo valor**. Mandar uno donde va el otro ya
  /// pasó: el recorrido del 2026-12-24 pulsó este botón y no se escribió nada,
  /// sin un solo mensaje.
  Future<void> _pedirLaHora(HoraAbierta hora, String? direccion) async {
    final puerto = _lasCitas;
    final cuentaId = widget.cuenta?.id;
    if (puerto == null || cuentaId == null) return;
    final ahora = widget.hoyParaPruebas ?? DateTime.now();

    final resultado = await pedirUnaCita(
      hora: direccion == null || direccion.isEmpty
          ? hora
          : hora.copiaCon(lugar: direccion),
      cuentaId: cuentaId,
      citas: puerto,
      ahora: ahora,
    );

    // **La hora ya tomada se distingue de todo lo demás y se dice con la
    // redacción del entrenador.** Y se le dice ANTES de que se abra ningún
    // pago, que es lo único que permite prometerle que no se le cobra
    // (FR-014b).
    if (resultado is LaHoraYaEstaReservada || resultado is NoSePudoSostener) {
      if (!mounted) return;
      _nadador.loDeLasReservas(
        horaQueOtraPersonaTomo: hora.id,
        espacioTomadoPuesto: true,
      );
      await _cargarLasHoras();
      return;
    }

    if (resultado is! SeSostuvoLaHora) {
      await _cargarLasHoras();
      return;
    }

    // **El paso que faltaba.** La retención ES la autorización, y por eso esto
    // va por su propia llamada y no por `pedirElPago`, que está cerrada al
    // entrenador con su razón escrita.
    final servidor = widget.recursos.operaciones;
    final fichaId = widget.cuenta?.nadadorId;
    if (servidor == null || fichaId == null) {
      await _cargarLasHoras();
      return;
    }

    try {
      await servidor.pedirElPagoDeUnaCita(nadadorId: fichaId, horaId: hora.id);
      if (!mounted) return;
      // El estado «en camino» sale de la solicitud de pago, nunca de la cita:
      // una cita sin confirmar no debe existir (FR-012).
      _nadador.loDeLasReservas(
        horaConPagoEnCamino: hora.id,
        pagoEnCaminoPuesto: true,
      );
    } on Object {
      // **Un fallo no se disfraza de pago en camino.** Decirle que su dinero va
      // de camino cuando no salió nada sería fingir que se pidió algo que no se
      // mandó.
      if (!mounted) return;
      _nadador.loDeLasReservas(
        horaConPagoEnCamino: null,
        pagoEnCaminoPuesto: true,
      );
    }

    await _cargarLasHoras();
  }

  /// Usa el pago ya aprobado en otra hora. **No cobra nada más** (FR-015b).
  ///
  /// La transacción ya aprobada es lo que paga la hora nueva; exigirle pagar de
  /// nuevo mientras su dinero está en el aire sería cobrarle dos veces por una
  /// sesión.
  Future<void> _escogerOtroHorario(String horaQueSePerdio) async {
    final servidor = widget.recursos.operaciones;
    final fichaId = widget.cuenta?.nadadorId;
    final referencia = _nadador.referenciaSinHora;
    if (servidor == null || fichaId == null || referencia == null) return;

    final libre = _horasAbiertas.where(
      (h) => h.estaLibre(widget.hoyParaPruebas ?? DateTime.now()),
    );
    if (libre.isEmpty) return;

    final seUso = await servidor.usarElPagoEnOtraHora(
      nadadorId: fichaId,
      referencia: referencia,
      horaId: libre.first.id,
    );
    if (!mounted) return;
    if (seUso) {
      // El aviso de hora perdida se retira **solo si de verdad se usó**: dejar
      // de avisarle sin haber movido nada la dejaría creyendo que se resolvió.
      _nadador.loDeLasReservas(horaQueSePerdio: null, horaPerdidaPuesta: true);
    }
    await _cargarLasHoras();
  }

  /// Pide la devolución. **La app no pregunta a dónde mandar el dinero** (D5).
  ///
  /// Va por la pasarela al mismo método que pagó, que la transacción ya nombra,
  /// y él la hace a mano en la consola. Lo único que viaja es **qué pago**
  /// (FR-015c): **ningún destino de ninguna clase** (FR-015e, FR-017a).
  Future<void> _pedirLaDevolucion() async {
    final servidor = widget.recursos.operaciones;
    final fichaId = widget.cuenta?.nadadorId;
    final referencia = _nadador.referenciaSinHora;
    if (servidor == null || fichaId == null || referencia == null) return;

    await servidor.pedirLaDevolucion(
      nadadorId: fichaId,
      referencia: referencia,
    );
    if (!mounted) return;
    _nadador.loDeLasReservas(
      horaQueSePerdio: null,
      horaPerdidaPuesta: true,
      devolucionPedida: true,
    );
  }

  /// Las peticiones de devolución que él todavía no ha cerrado (029).
  List<PeticionDeDevolucion> _devolucionesPendientes = const [];

  /// Las relee. **Sin servidor no hay ninguna**, y entonces la lista dice que
  /// no hay en vez de quedarse en blanco.
  Future<void> _cargarLasDevoluciones() async {
    final bd = widget.recursos.firestore;
    if (bd == null || !_esEntrenador) return;
    try {
      final cuales = await DevolucionesEnFirestore(bd).lasQueFaltanPorResolver();
      if (!mounted) return;
      setState(() => _devolucionesPendientes = cuales);
    } on Exception {
      // No se inventa una lista vacía: quedarse sin leer no es «no hay».
    }
  }

  /// Cierra una que ya resolvió a mano en la pasarela.
  Future<void> _marcarDevolucionResuelta(String peticionId) async {
    final servidor = widget.recursos.operaciones;
    if (servidor == null) return;
    await servidor.marcarDevolucionResuelta(peticionId);
    await _cargarLasDevoluciones();
  }

  /// Traslada la cita, una sola vez.
  Future<void> _trasladarLaCita(CitaPresencial cita) async {
    final puerto = _lasCitas;
    if (puerto == null) return;
    final libre = _horasAbiertas.where(
      (h) => h.estaLibre(widget.hoyParaPruebas ?? DateTime.now()),
    );
    if (libre.isEmpty) return;
    await puerto.trasladarLaCita(cita.id, libre.first.id);
    await _cargarLasHoras();
  }

  /// Abre una hora, con su lugar y su cotización.
  Future<void> _abrirUnaHora(
    DateTime empiezaEn,
    String lugar,
    int cotizacion,
  ) async {
    final puerto = _lasCitas;
    if (puerto == null) return;
    await puerto.abrirUnaHora(
      HoraAbierta(
        id: 'h-${empiezaEn.millisecondsSinceEpoch}',
        empiezaEn: empiezaEn,
        lugar: lugar,
        centavosCotizados: cotizacion,
      ),
    );
    await _cargarLasHoras();
  }

  /// Retira una hora que nadie pagó.
  Future<void> _retirarUnaHora(String horaId) async {
    final puerto = _lasCitas;
    if (puerto == null) return;
    await puerto.retirarUnaHora(horaId);
    await _cargarLasHoras();
  }

  /// Devuelve el dinero: **solo él, y solo por su propia ausencia**.
  Future<void> _noPudeAsistir(CitaPresencial cita) async {
    final puerto = _lasCitas;
    if (puerto == null) return;
    await puerto.devolverElDinero(cita.id);
    await _cargarLasHoras();
  }


  /// Lee las plazas y separa la suya de las libres.
  Future<void> _cargarLasPlazas() async {
    final puerto = _lasPlazas;
    if (puerto == null) return;
    final mias = widget.cuenta?.id;
    try {
      final todas = await puerto.lasQueHay((widget.hoyParaPruebas ?? DateTime.now()));
      if (!mounted) return;
      setState(() {
        _todasLasPlazas = todas;
        // **Se compara con la CUENTA**, porque es lo que la regla deja
        // escribir en `reservadaPor`. Comparar con la ficha no encontraba
        // nunca la suya, así que una plaza ya reservada seguía pareciendo de
        // nadie.
        _miEncuentro = todas
            .where((p) => mias != null && p.reservadaPor == mias)
            .firstOrNull;
        _plazasLibres = todas.where((p) => p.estaLibre).toList();
      });
      _ponerAlDiaLoDeElla();
    } on Object {
      // Un fallo leyendo plazas no se lleva el resto del hub, que es el
      // hallazgo 4 de la 018 aplicado aqui.
      if (!mounted) return;
      setState(() => _porQueNoPuedeReservar = const NoSePudoReservar());
      _ponerAlDiaLoDeElla();
    }
  }

  /// Reserva, pasando por las tres puertas del dominio.
  Future<void> _reservarLaPlaza(String plazaId) async {
    final puerto = _lasPlazas;
    final gastados = _losGastados;
    final nadadorId = widget.cuenta?.nadadorId;
    final plaza = _todasLasPlazas.where((p) => p.id == plazaId).firstOrNull;
    if (puerto == null || gastados == null || nadadorId == null ||
        plaza == null) {
      return;
    }
    final suscripciones = _suscripciones;
    if (suscripciones == null) return;
    final ahora = widget.hoyParaPruebas ?? DateTime.now();
    final suya = await suscripciones.loSuyo(nadadorId, ahora);
    final cuentaId = widget.cuenta?.id;
    if (cuentaId == null) return;
    final resultado = await reservarUnEncuentro(
      nadadorId: nadadorId,
      cuentaId: cuentaId,
      plazaId: plazaId,
      plaza: plaza,
      suscripcion: suya.suscripcion,
      plazas: puerto,
      gastados: gastados,
      ahora: ahora,
    );
    if (!mounted) return;
    setState(() {
      _porQueNoPuedeReservar =
          resultado is SeReservoLaPlaza ? null : resultado;
    });
    await _cargarLasPlazas();
  }

  /// Suelta la plaza que sostiene, gastando el encuentro solo pasado el plazo.
  Future<void> _soltarLaPlaza(String plazaId) async {
    final puerto = _lasPlazas;
    final gastados = _losGastados;
    final nadadorId = widget.cuenta?.nadadorId;
    final plaza = _todasLasPlazas.where((p) => p.id == plazaId).firstOrNull;
    if (puerto == null || gastados == null || nadadorId == null ||
        plaza == null) {
      return;
    }
    await soltarLaPlaza(
      nadadorId: nadadorId,
      plaza: plaza,
      plazas: puerto,
      gastados: gastados,
      ahora: (widget.hoyParaPruebas ?? DateTime.now()),
    );
    await _cargarLasPlazas();
  }

  /// Ofrece una plaza. Solo desde su portada.
  Future<void> _ofrecerUnaPlaza(DateTime empiezaEn, String enlace) async {
    final puerto = _lasPlazas;
    if (puerto == null) return;
    await puerto.ofrecer(
      PlazaDeEncuentro(
        id: 'p-${empiezaEn.microsecondsSinceEpoch}',
        empiezaEn: empiezaEn,
        enlace: enlace,
      ),
    );
    await _cargarLasPlazas();
  }

  /// Retira una plaza.
  Future<void> _retirarUnaPlaza(String plazaId) async {
    final puerto = _lasPlazas;
    if (puerto == null) return;
    await puerto.retirar(plazaId);
    await _cargarLasPlazas();
  }

  /// Quién lee los vídeos. Nulo sin bucket o sin Firestore.
  LosVideosDe? get _lector {
    final bucket = widget.recursos.almacenamiento;
    final bd = widget.recursos.firestore;
    if (bucket == null || bd == null) return null;
    return LosVideosEnFirestore(bd, bucket);
  }

  /// Los vídeos de ella. Lista vacía si no hay con qué leer.
  Future<List<VideoQueSePuedeVer>> _susVideos(Nadador quien) async =>
      await _lector?.deElla(quien.id ?? '') ?? const [];

  /// Deja constancia de que él lo vio. Devuelve si quedó marcado.
  ///
  /// **Un no del servidor devuelve falso y no se disfraza**: la regla puede
  /// negar el segundo tránsito (I4), y decirle que quedó marcado algo que no lo
  /// está sería mentirle sobre lo que el producto recuerda.
  Future<bool> _marcarVisto(String videoId) async {
    final lector = _lector;
    if (lector == null) return false;
    try {
      await lector.marcarComoVisto(videoId);
      return true;
    } on Object {
      return false;
    }
  }

  /// Recoge un vídeo que Android se llevó por delante y lo guarda.
  ///
  /// **Pasa por las mismas puertas y en el mismo orden**, porque comparte el
  /// método de abajo. Darle una ruta propia sería exactamente la segunda ruta
  /// de subida que la invariante I15 existe para que no pueda aparecer.
  Future<ResultadoDeGuardar?> _recuperarElVideoPerdido() async {
    final perdido = await ElegirConImagePicker().loQueSePerdio();
    // Nulo es «no había nada perdido», que es el caso normal.
    if (perdido == null) return null;
    return _guardarEsteVideo(_ElSelectorYaEligio(perdido));
  }

  /// Mide y guarda lo que el selector dado devuelva.
  Future<ResultadoDeGuardar?> _guardarEsteVideo(ElegirUnVideo selector) async {
    final quien = _nadador.nadador;
    final suscripciones = _suscripciones;
    final bucket = widget.recursos.almacenamiento;
    final bd = widget.recursos.firestore;
    if (quien == null || suscripciones == null || bucket == null ||
        bd == null) {
      return const NoSePudoGuardar();
    }

    final ahora = DateTime.now();
    final suyo = await suscripciones.loSuyo(quien.id ?? '', ahora);

    return dominio.mandarUnVideo(
      selector: selector,
      medidor: const MedirConVideoPlayer(),
      donde: VideoEnStorage(bucket, bd),
      nadadorId: quien.id ?? '',
      // El identificador lo pone el reloj del servidor al escribir; aquí hace
      // falta uno estable para la ruta del bucket, y el instante basta.
      videoId: 'v-${ahora.microsecondsSinceEpoch}',
      peticionId: '',
      suFamiliaLoAutorizo: _nadador.puedeGrabar ?? false,
      ahora: ahora,
      cuota: suyo.cuota,
      // Sin suscripción no hay periodo que contar: el nivel gratuito no lleva
      // vídeo, así que la puerta de la cuota va a negar antes de que esto se
      // mire. Se manda una cadena vacía y no una inventada, para que si algún
      // día llegara a escribirse se vea que no vino de ninguna parte.
      periodoDeCuota: suyo.suscripcion == null
          ? ''
          : periodoDeLaCuota(suyo.suscripcion!, ahora),
    );
  }

  /// Le pide a su familia permiso para grabarla.
  ///
  /// Traduce el fallo al sellado que la 019 ya había escrito en vez de dejar
  /// escapar la excepción, porque la tarjeta tiene que poder decir que no se
  /// mandó nada.
  Future<ResultadoDePedirElAlcance> _pedirElAlcanceDeVideo(
    Nadador quien,
    String canal,
  ) async {
    final servidor = widget.recursos.operaciones;
    if (servidor == null) return const NoSeLePudoPedir();
    try {
      await servidor.pedirElAlcanceDeVideo(
        nadadorId: quien.id ?? '',
        canal: canal,
      );
      return const SePidioElAlcance();
    } on Object {
      return const NoSeLePudoPedir();
    }
  }

  /// Le manda a su familia el enlace para pagar.
  ///
  /// No lleva nivel ni ciclo: los elige el acudiente viendo el precio completo.
  /// Y traduce el fallo a un resultado sellado en vez de dejar escapar la
  /// excepción, porque la tarjeta tiene que poder decir «no se ha cobrado
  /// nada».
  Future<ResultadoDePedirElPago> _pedirElPago(
    Nadador quien,
    String canal,
  ) async {
    final servidor = widget.recursos.operaciones;
    if (servidor == null) return const NoSeMandoElEnlace();
    try {
      await servidor.pedirElPago(nadadorId: quien.id ?? '', canal: canal);
      return const SeMandoElEnlace();
    } on Object {
      return const NoSeMandoElEnlace();
    }
  }

  Future<void> Function(Nadador)? get _sacarDeLaComunidad {
    final operaciones = widget.recursos.operaciones;
    if (operaciones == null || !_esEntrenador) return null;

    return (nadador) async {
      final id = nadador.id;
      if (id == null) return;
      await operaciones.sacarDeLaComunidad(nadadorId: id);
      if (mounted) setState(() => _vecesQueCambioLaComunidad++);
      await _recargar();
    };
  }

  /// Y ella se va de la suya.
  ///
  /// **Solo se ofrece si pertenece a alguna**, y eso se sabe por `dondeEsta`:
  /// un «salir de la comunidad» a quien no está en ninguna es un control que
  /// no lleva a ninguna parte (H12).
  Future<void> Function()? get _salirDeLaComunidad {
    final operaciones = widget.recursos.operaciones;
    if (operaciones == null || _esEntrenador) return null;
    if (_nadador.dondeEsta is! Pertenece) return null;

    return () async {
      await operaciones.salirDeLaComunidad();
      // Y se vuelve a mirar dónde está: lo que la pantalla le diga a partir de
      // ahora tiene que ser verdad sin que ella haga nada (FR-022, por el
      // otro lado).
      await _abrirMiPerfil();
    };
  }

  /// Ella retira lo que pidió, mientras nadie le ha contestado (FR-007).
  ///
  /// **Esta sí la puede hacer el cliente**, y es la única de las cuatro. La
  /// regla se lo permite: su propia solicitud, de `esperando` a `retirada`, y
  /// nada más. Aceptar y rechazar son del entrenador y escriben además la
  /// pertenencia; retirarse no escribe nada de nadie más.
  Future<void> Function()? get _retirarSolicitud {
    final repo = _repos.solicitudes;
    final donde = _nadador.dondeEsta;
    final nadadorId = widget.cuenta?.nadadorId;
    if (repo == null || nadadorId == null || donde is! Esperando) return null;

    return () async {
      await repo.retirar(nadadorId, donde.comunidadId);
      // Y se vuelve a mirar: ya no espera, así que la pantalla de planes deja
      // de decirle que espera.
      await _abrirMiPerfil();
    };
  }

  /// Ella pide entrar desde Ajustes (FR-005).
  ///
  /// **El alta ya lo prometía**: su último paso dice «puedes pedirlo más
  /// adelante desde Ajustes», y hasta que el recorrido del quickstart lo leyó
  /// en voz alta esa frase no llevaba a ningún sitio. Quien se saltara el paso
  /// —o a quien le dijeran que no— se quedaba sin puerta.
  VoidCallback? get _pedirEntrar {
    final comunidades = _repos.comunidades;
    final solicitudes = _repos.solicitudes;
    final nadadorId = widget.cuenta?.nadadorId;
    if (comunidades == null ||
        solicitudes == null ||
        nadadorId == null ||
        _esEntrenador) {
      return null;
    }

    return () async {
      final pedida = await pedirEntrarEnUnaComunidad(
        context,
        comunidades: comunidades,
        solicitudes: solicitudes,
        nadadorId: nadadorId,
        // De su propia ficha, que sí puede leer: lo que el entrenador no puede
        // es leerla a ella antes de aceptarla (garantía F3).
        miNombre: _nadador.nadador?.nombre ?? '',
      );
      if (pedida == null || !mounted) return;

      // Si pidió, lo que las pantallas le digan a partir de ahora tiene que
      // ser verdad sin que ella haga nada más.
      await _abrirMiPerfil();
      if (!mounted) return;

      // **Y se lo dice** (A6, su hallazgo 4): «cuando pido unirme a una
      // comunidad no me da ningún aviso». La hoja se cerraba y nada más, que
      // sobre una escritura que ya se fue al servidor es indistinguible de no
      // haber hecho nada.
      //
      // Nombrando la comunidad, que es lo que le dice que la app entendió
      // cuál, y diciendo qué falta ahora: la respuesta no la da la app.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pediste entrar en ${pedida.nombre}. Tu entrenador tiene que '
            'aceptarte; mientras tanto puedes usar la app igual.',
          ),
        ),
      );
    };
  }

  /// Cómo se llama donde está o donde pidió.
  ///
  /// **El letrero que el entrenador organizó**, no un identificador: ella
  /// eligió por el nombre y por el nombre tiene que reconocerlo. Se lee aparte
  /// y sin bloquear nada; si no se puede, la pantalla dice lo que sabe sin
  /// inventarse un nombre.
  String? _nombreDeMiComunidad;

  Future<void> _leerElNombreDeSuComunidad(String comunidadId) async {
    final repo = _repos.comunidades;
    if (repo == null) return;

    try {
      final comunidad = await repo.obtener(comunidadId);
      if (!mounted || comunidad == null) return;
      setState(() => _nombreDeMiComunidad = comunidad.nombre);
    } on FalloDeDatos {
      return;
    }
  }

  /// Dónde está ella respecto de pertenecer a algo (feature 012, FR-020).
  ///
  /// Dos lecturas como mucho, y la segunda solo si hace falta: **su propia
  /// ficha ya dice si pertenece**, porque la pertenencia vive en un solo sitio
  /// (research D1). Solo cuando no pertenece hay que mirar si pidió.
  ///
  /// **Si esto falla, no se anota nada**, y la pantalla dice lo de siempre.
  /// Inventarse un «estás esperando» que nadie comprobó sería peor que la
  /// frase genérica: la mandaría a esperar algo que quizá nadie va a hacer.
  Future<void> _averiguarDondeEsta(Nadador nadador) async {
    final comunidadId = nadador.comunidadId;
    final desde = nadador.miembroDesde;
    final id = nadador.id;

    if (comunidadId != null && id != null) {
      unawaited(_leerElNombreDeSuComunidad(comunidadId));
      _nadador.anotarDondeEsta(
        Pertenece(
          Membresia(
            nadadorId: id,
            comunidadId: comunidadId,
            // Sin fecha guardada, la de hoy: lo que la pantalla usa es **que**
            // pertenece, no desde cuándo, y un nulo aquí obligaría a que el
            // tipo admitiera una pertenencia sin principio.
            desde: desde ?? (widget.hoyParaPruebas ?? DateTime.now()),
          ),
        ),
      );
      return;
    }

    final repo = _repos.solicitudes;
    if (repo == null || id == null) return;

    try {
      final suya = await repo.laMia(id);
      if (!mounted) return;

      if (suya != null) {
        unawaited(_leerElNombreDeSuComunidad(suya.comunidadId));
      }

      _nadador.anotarDondeEsta(switch (suya?.estado) {
        null => const NoHaPedido(),
        EstadoDeSolicitud.esperando => Esperando(suya!.comunidadId),
        EstadoDeSolicitud.rechazada => LeDijeronQueNo(suya!.comunidadId),
        // Se retiró ella, así que no está esperando nada y puede volver a
        // pedir: es el mismo sitio que no haber pedido nunca.
        EstadoDeSolicitud.retirada => const NoHaPedido(),
        // Aceptada y sin `comunidadId` en su ficha es una aceptación a medias,
        // que la garantía F5 hace imposible desde el servidor. Si pasara, lo
        // honesto es no afirmar que pertenece.
        EstadoDeSolicitud.aceptada => const NoHaPedido(),
      });
    } on FalloDeDatos {
      return;
    }
  }

  /// Vuelve a leer lo del entrenador, y recuenta su resumen.
  /// Cuántas esperan entrar. **Su propio método, con su propio `catch`.**
  Future<void> _contarLosIngresos() async {
    final repo = _repos.solicitudes;
    final comunidad = _miComunidad;
    if (repo == null || comunidad == null) return;

    try {
      final esperando = await repo.lasQueEsperanEn(comunidad);
      if (!mounted) return;
      setState(() {
        _ingresosEsperando = esperando.length;
        _noSePudieronLeerLosIngresos = null;
      });
    } catch (fallo) {
      // Cualquier fallo, no solo los que tienen nombre, por lo mismo que
      // `_recargar` lo aprendió con un `TypeError` en vivo.
      if (!mounted) return;
      setState(() {
        _ingresosEsperando = null;
        _noSePudieronLeerLosIngresos = '$fallo';
      });
    }
  }

  /// Desde la portada a donde se deciden: `Generar`, sub-pestaña Solicitudes.
  void _verLasSolicitudes() {
    setState(() {
      _subPestanaDeGenerar = 2;
      _destino = Destino.generar;
    });
  }

  Future<void> _recargar() async {
    try {
      final listados = await _repos.planes.listar();

      // **Los borradores, completos.**
      //
      // `listar()` no trae las sesiones a propósito: es una consulta en lugar
      // de una por plan. Pero sin sesiones la auditoría da cualquier plan por
      // incompleto, así que «esperando tu firma» no podía dar otra cosa que
      // cero —lo enseñó la app, con un borrador delante y el número en 0—.
      //
      // Se completan **solo los borradores**, que son pocos y son los únicos
      // que el número mira. Los demás se quedan como vienen.
      final planes = <Plan>[];
      for (final plan in listados) {
        final id = plan.id;
        if (plan.estado != EstadoPlan.borrador || id == null) {
          planes.add(plan);
          continue;
        }
        planes.add(await _repos.planes.obtener(id) ?? plan);
      }

      final asignaciones = await _repos.asignaciones.listar();
      // Qué planes ha contestado cada nadadora, no solo quiénes contestaron
      // algo: el resumen lo necesita para no contar «en uso» un plan que ella
      // nunca tocó (feature 027).
      final conRegistros = await _repos.registrosParaContar
          .nadadoresConRegistros();
      final macrociclos = await _repos.macrociclos.macrocicloPorNadador();

      if (!mounted) return;
      setState(() {
        _planes
          ..clear()
          ..addAll(planes);
        _asignaciones
          ..clear()
          ..addAll(asignaciones);
        _macrocicloDe = macrociclos;
        _resumen = ResumenDelEntrenador.de(
          planes: planes,
          asignaciones: asignaciones,
          nadadoresConRegistros: conRegistros,
        );
      });
    } catch (fallo) {
      // **Cualquier fallo, no solo los que tienen nombre.**
      //
      // Lo encontró la app en vivo: un documento con una forma que el cliente
      // no esperaba —una fecha guardada como marca de tiempo donde se leía
      // texto— lanza un `TypeError`, que no es `FalloDeDatos` ni
      // `FalloDeAlmacenLocal`. Con un `catch` por tipo, eso se escapaba y
      // **la portada se quedaba girando para siempre**, sin decir nada.
      //
      // Girar sin fin es la peor respuesta posible: no se puede distinguir de
      // «está tardando». Así que se guarda qué pasó y la pantalla lo dice.
      if (!mounted) return;
      setState(() => _noSePudoContar = '$fallo');
    }
  }

  /// Publica y asigna: es el puente entre el entrenador y el nadador.
  ///
  /// **Dos cosas distintas y por eso dos parámetros.** El plan cambia de
  /// estado; cada entrega es una asignación propia, que en el servidor pasa
  /// por la puerta de consentimiento de ese nadador.
  Future<void> _entregar(Plan publicado, List<String> nadadoresIds) async {
    final planId = publicado.id;
    if (planId == null) return;

    // **Solo el estado.** Reescribir el documento entero —que es lo que hace
    // `guardarAprobado`— cambia más campos que `estado`, y la regla de
    // Firestore solo acepta la entrega cuando el diff afecta a ese y a nada
    // más: lo firmado es inmutable (FR-025). Entregar fallaba con «The caller
    // does not have permission». Lo encontró el recorrido de la feature 009.
    await _repos.planes.publicar(planId);

    // Una escritura por nadador. Cada una pasa por la puerta: si alguno no
    // tiene consentimiento vigente, el servidor la deniega y se dice cuál.
    final sinPermiso = <String>[];
    for (final nadadorId in nadadoresIds) {
      try {
        await _repos.asignaciones.asignar(
          Asignacion(
            planId: planId,
            nadadorId: nadadorId,
            asignadaEn: DateTime.now(),
          ),
        );
      } on FalloDeDatos {
        sinPermiso.add(nadadorId);
      }
    }

    await _recargar();

    if (!mounted || sinPermiso.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'No se pudo entregar a ${sinPermiso.length} nadador'
          '${sinPermiso.length == 1 ? '' : 'es'}: les falta el consentimiento '
          'del acudiente.',
        ),
      ),
    );
  }

  /// Carga el perfil elegido con su plan publicado y sus registros.
  ///
  /// Sigue siendo la herramienta del entrenador para abrir la app como uno de
  /// sus nadadores, y en modo local la única forma de ver ese recorrido.
  Future<void> _abrirComoNadador(Nadador nadador) async {
    final plan = planDe(
      nadador,
      _planes,
      _asignaciones,
      hoy: widget.hoyParaPruebas ?? DateTime.now(),
    );
    final registros = plan == null
        ? <RegistroDeSesion>[]
        : await _repos.registrosDelNadador.obtenerDePlan(
            nadador.id ?? '',
            plan.id ?? '',
          );

    _nadador.abrirComo(nadador, plan: plan, registros: registros);
    await _nadador.sincronizar();
  }

  /// A quiénes se les puede entregar un plan hoy.
  ///
  /// **A7 de la 023, su hallazgo 9**: «el consentimiento sigue impidiendo
  /// entregar a un nadador mayor de edad». La causa medida no era la edad:
  /// `PantallaPlan` espera este conjunto, su valor por omisión es el conjunto
  /// vacío —elegido así para fallar cerrado— y **nadie se lo pasaba nunca**.
  /// Ni esta ruta ni la de «Ver Plan». El diálogo de entrega marcaba a todo el
  /// mundo como sin consentimiento, adulta o menor.
  ///
  /// La regla vive en `quienPuedeRecibirPlan` y no aquí, porque la pregunta se
  /// hace desde dos sitios y dos cálculos que se parecen son dos sitios donde
  /// equivocarse.
  Future<Set<String>> _quienPuedeRecibir(List<Nadador> nadadores) =>
      quienPuedeRecibirPlan(
        nadadores: nadadores,
        constancias: _constancias,
        referencia: DateTime.now(),
      );

  /// Abre el plan que se está revisando para aprobarlo y entregarlo.
  Future<void> _revisarPlan() async {
    final plan = _editor.planRevisado;
    if (plan == null) return;

    final nadadores = await _repos.nadadores.listar();
    final conConsentimiento = await _quienPuedeRecibir(nadadores);
    if (!mounted) return;

    final planId = plan.id;

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PantallaPlan(
          plan: plan,
          versionMetodologia: widget.recursos.versionMetodologia,
          nadadores: nadadores,
          conConsentimiento: conConsentimiento,
          // También faltaba por aquí: sin esto, un plan ya entregado a alguien
          // no lo mostraba marcado y se le podía entregar dos veces.
          yaAsignados: planId == null
              ? const []
              : _asignaciones
                    .where((a) => a.planId == planId)
                    .map((a) => a.nadadorId)
                    .toList(),
          alEntregar: _entregar,
          // **Sin esto la firma no aterrizaba** (hallazgo 6 de su recorrido).
          // Esta pantalla llevaba callback para entregar y ninguno para
          // aprobar, y los dos sitios que la montan lo omitían igual.
          alAprobar: _firmar,
        ),
      ),
    );
  }

  /// Guarda la firma del entrenador sobre un plan.
  ///
  /// Junto al plan va la instantánea de auditoría que la feature 001 guarda
  /// con cada firma: qué criterios cumplía el plan el día que se firmó.
  ///
  /// ## Un plan del generador todavía no existe en ninguna parte
  ///
  /// **Lo encontró el recorrido de la 023, y el arreglo de US1 lo destapó.**
  /// Lo que llega aquí desde «Revisar y entregar» es el plan que el editor
  /// tiene en memoria: se generó, se revisó y **nunca se guardó**, así que no
  /// tiene identificador. Firmarlo fallaba con «Un plan aprobado debe tener
  /// identificador» —correctamente, y diciéndolo— pero lo que él quiere es
  /// firmar, no enterarse de un detalle de almacenamiento.
  ///
  /// La cola del entrenador ya resolvió esto mismo en la feature 018, y su
  /// prueba se llama «**el borrador se guarda antes de firmarlo**». Aquí se
  /// hace igual: si no tiene identificador, primero nace como borrador y
  /// después se firma. Dos escrituras, como allí, porque son dos hechos.
  Future<void> _firmar(Plan firmado, Map<String, dynamic> auditoria) async {
    var plan = firmado;

    if (plan.id == null) {
      final id = await _repos.planes.guardarBorrador(
        plan.copiarCon(estado: EstadoPlan.borrador),
      );
      plan = plan.copiarCon(id: id);
    }

    await _repos.planes.guardarAprobado(plan, auditoria);

    // **Y la lista se entera.** A5 de la 023, su hallazgo 7: «al aprobar no se
    // actualiza en tiempo real, hay que cerrar y volver a abrir la app».
    //
    // Entregar recarga y borrar recarga; firmar era el único que escribía y
    // volvía a una lista que seguía siendo la de antes, con el plan todavía en
    // «Borrador» y el recuento de «esperando tu firma» sin bajar. Medido: el
    // hueco es de la firma sola, los otros dos no lo comparten.
    //
    // Se recarga **después** de escribir y dentro de lo que la pantalla espera,
    // porque hasta que la lista lo refleja la firma no ha aterrizado del todo
    // para quien mira. `_recargar` atrapa sus propios fallos, así que una
    // recarga que falle no se cuenta como una firma que falló: eso sería
    // mentir al revés.
    await _recargar();
  }

  /// Borra un plan en borrador y recarga la lista (hallazgo 2 de la PWA).
  ///
  /// **La condición no se comprueba aquí**: la trae el plan
  /// —`Plan.sePuedeBorrar`— y el repositorio la vuelve a comprobar contra lo
  /// guardado. Esto es la navegación y el aviso, que es lo que el HUB hace.
  Future<void> _borrarElPlan(Plan plan) async {
    final planId = plan.id;
    if (planId == null) return;

    try {
      await _repos.planes.borrar(planId);
    } on FalloDeDatos catch (e) {
      if (!mounted) return;
      // Lo que el repositorio diga, tal cual: la frase es suya y explica por
      // qué, que es lo que un «no se pudo» a secas no hace.
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.mensaje)));
      return;
    }

    await _recargar();

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Se borró «${plan.nombre}».')));
  }

  /// Abre el microciclo generado para revisarlo **y lo guarda como borrador**.
  ///
  /// Hallazgo 1 de la tanda de correcciones: antes esto abría el editor y nada
  /// más, así que la semana generada se perdía al salir de la pantalla. No
  /// llegaba a «Ver Plan», el botón de guardar del editor estaba apagado —sin
  /// identificador `puedeGuardar` es falso— y no se le ofrecía borrarlo, porque
  /// ese control solo lo tiene un plan que está en la lista. Tres síntomas de
  /// una causa.
  ///
  /// `guardarBorrador` existe desde la feature 001, con su regla de Firestore
  /// para borradores. Lo que faltaba era llamarlo.
  ///
  /// **Se abre primero y se guarda después, y ese orden es parte del arreglo.**
  /// Al revés, un guardado que tarda o que falla se llevaría por delante la
  /// semana que acaba de generarse, que es el defecto otra vez con otra excusa.
  void _abrirGenerado(MicrocicloGenerado generado) {
    _editor.abrirGenerado(generado.plan);
    unawaited(_guardarElGenerado(generado.plan));
  }

  Future<void> _guardarElGenerado(Plan plan) async {
    try {
      final id = await _repos.planes.guardarBorrador(plan);
      _editor.leAsignaronId(id);
      await _recargar();
    } catch (fallo) {
      // **Cualquier fallo, no solo los que tienen nombre**, por lo mismo que
      // `_recargar` lo aprendió: un documento con una forma inesperada lanza
      // `TypeError`, que no es `FalloDeDatos`, y con un `catch` por tipo eso se
      // escapa.
      //
      // Y se dice. Un guardado que falla en silencio es peor que no guardar:
      // él creería que tiene la semana guardada.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'La semana está aquí, pero no se pudo guardar como borrador '
            '($fallo). Si sales ahora, se pierde.',
          ),
        ),
      );
    }
  }

  /// Empezar un macrociclo para un nadador (feature 009).
  ///
  /// Los dos actos van en dos pantallas: confirmar la estructura y, con lo
  /// guardado, revisar para firmar y entregar. **La navegación está aquí**
  /// porque el HUB es quien tiene los repositorios.
  /// **Una sola puerta, también desde el generador** (017). Cuando la petición
  /// viene de ahí, llega en `desdeElGenerador` y prerrellena lo que él ya
  /// escribió. No hay una segunda navegación ni una segunda pantalla: lo que la
  /// 017 añade es desde dónde se llama a esto.
  Future<void> _empezarUnMacrociclo(
    Nadador ficha, {
    PeticionGeneracion? desdeElGenerador,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (contextoDeLaRuta) => PantallaEstructura(
          ficha: ficha,
          desdeElGenerador: desdeElGenerador,
          biblioteca: widget.recursos.biblioteca,
          indiceTerminos: widget.recursos.indiceTerminos,
          versionMetodologia: widget.recursos.versionMetodologia,
          hoy: DateTime.now(),
          planes: _repos.planes,
          macrociclos: _repos.macrociclos,
          // **Para que la negativa lleve a alguna parte** (024, US4). Sin
          // esto la pantalla no ofrece completar la ficha, porque no tendría
          // dónde guardarlo.
          nadadores: _repos.nadadores,
          alVolver: () => Navigator.of(contextoDeLaRuta).pop(),
          alConfirmar: (guardado) =>
              Navigator.of(contextoDeLaRuta).pushReplacement<void, void>(
                MaterialPageRoute(
                  builder: (contextoDeLaRevision) => PantallaRevisarMacrociclo(
                    guardado: guardado,
                    hoy: DateTime.now(),
                    planes: _repos.planes,
                    asignaciones: _repos.asignaciones,
                    macrociclos: _repos.macrociclos,
                    alVolver: () => Navigator.of(contextoDeLaRevision).pop(),
                  ),
                ),
              ),
        ),
      ),
    );

    // Al volver, los planes del HUB cambiaron: hay mesociclos nuevos.
    if (mounted) await _cargar();
  }

  /// Abrir el macrociclo que un nadador **ya tiene** (feature 009).
  ///
  /// **Sin esto el reajuste no se podía hacer.** La pantalla de revisión, que
  /// es donde vive, solo se alcanzaba desde `_empezarUnMacrociclo`: salir de
  /// ella dejaba el macrociclo inalcanzable, y en la lista de planes sus
  /// mesociclos aparecían como tres planes sueltos sin nada que dijera que
  /// son uno. El recorrido en el Pixel 7 se paró aquí.
  ///
  /// Y el reajuste está hecho para después (M30, FR-029): el entrenador mira
  /// cómo respondió el nadador y entonces decide. Eso es otro día y otra
  /// sesión de la app.
  Future<void> _verSuMacrociclo(Nadador ficha) async {
    final macrocicloId = _macrocicloDe[ficha.id];
    if (macrocicloId == null) return;

    try {
      final macrociclo = await _repos.macrociclos.obtener(macrocicloId);

      // **Antes esto era `if (macrociclo == null) return;` y el botón no
      // hacía nada**: una pulsación indistinguible de una que no registró.
      // FR-008 de la 024: un fallo se dice.
      if (macrociclo == null) {
        if (!mounted) return;
        setState(
          () => _noSePudoContar =
              'No se pudo leer su macrociclo. Vuelva a intentarlo.',
        );
        return;
      }

      // **Y antes aquí se tragaba el que fallara**, con
      // `if (plan != null) mesociclos.add(plan)`: cuatro mesociclos se
      // enseñaban como tres, numerados del uno al tres, sin que faltara
      // nada en pantalla. `leerLosMesociclos` dice cuáles no están.
      final leido = await leerLosMesociclos(
        macrociclo: macrociclo,
        planes: _repos.planes,
      );

      if (!mounted) return;

      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (contextoDeLaRevision) => PantallaRevisarMacrociclo(
            guardado: MacrocicloGuardado(
              macrociclo: macrociclo,
              mesociclos: leido.leidos,
            ),
            noSeLeyeron: leido.noSeLeyeron,
            hoy: DateTime.now(),
            planes: _repos.planes,
            asignaciones: _repos.asignaciones,
            macrociclos: _repos.macrociclos,
            alVolver: () => Navigator.of(contextoDeLaRevision).pop(),
          ),
        ),
      );

      // Al volver pudo haber reajuste: hay versiones nuevas de mesociclos.
      if (mounted) await _cargar();
    } on FalloDeDatos catch (problema) {
      if (!mounted) return;
      setState(() => _noSePudoContar = problema.mensaje);
    }
  }

  /// Lo retenido sube, y después se mira qué tiene (feature 013).
  ///
  /// **En ese orden.** Si el acudiente autorizó entre dos aperturas, su mes
  /// sube primero y la lectura de después lo encuentra ya en el servidor, sin
  /// una copia local que pueda quedarse vieja.
  Future<void> _mirarSuMesDePrueba(String nadadorId) async {
    await _repos.subirElMesRetenido(nadadorId);
    if (!mounted) return;
    await _nadador.mirarElMesDeDemostracion();
    if (!mounted) return;

    // **Y sus registros de ese plan**, que arriba no se pidieron.
    //
    // El arranque los pide del plan del entrenador; quien no tiene
    // entrenador abría con la lista vacía aunque el servidor los tuviera, y
    // su contador decía «0 de 12» debajo de un «Al día» (hallazgo 11 de la
    // PWA). Aquí ya se sabe cuál es el plan que manda.
    //
    // Solo cuando el que manda es el del mes: si manda el del entrenador,
    // sus registros ya vinieron en `abrirComo` y repetir la consulta sería
    // una lectura por nadadora para no cambiar nada.
    final queToca = _nadador.queLeTocaHoy;
    if (queToca.demostracion == null) return;

    final plan = queToca.plan;
    if (plan == null || plan.id != nadadorId) return;

    try {
      _nadador.anadirRegistrosLeidos(
        await _repos.registrosDelNadador.obtenerDePlan(nadadorId, plan.id!),
      );
    } on Object {
      // Que no se puedan leer no borra lo que ella tenga delante: lo de
      // memoria sigue, y el contador dirá de menos en vez de mentir.
      return;
    }
  }

  @override
  void dispose() {
    _nadador.removeListener(_repintar);
    _editor.dispose();
    _nadador.dispose();
    super.dispose();
  }

  /// El selector de perfil: **solo del entrenador y del modo local**.
  ///
  /// En el recorrido del nadador le hablaba de una pestaña que no tiene, y su
  /// perfil se abre solo desde su cuenta.
  Widget? get _selector {
    if (!widget.modoLocal && _esEntrenador) return null;
    if (!widget.modoLocal) return null;

    return FutureBuilder<List<Nadador>>(
      future: _repos.nadadores.listar(),
      builder: (context, instantanea) => SelectorDePerfil(
        estado: _nadador,
        nadadores: instantanea.data ?? const [],
        planes: _planes,
        asignaciones: _asignaciones,
        alElegir: _abrirComoNadador,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rol = _rol;

    if (rol == null) {
      return const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(Espaciado.seccion),
            child: Text(
              'Tu cuenta todavía no tiene nada asignado.\n'
              'Cuando tu entrenador te inscriba, aparecerá aquí.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final ctx = ContextoDelHub(
      biblioteca: widget.recursos.biblioteca,
      indiceTerminos: widget.recursos.indiceTerminos,
      versionMetodologia: widget.recursos.versionMetodologia,
      nadadores: _repos.nadadores,
      peticiones: _repos.peticiones,
      estaRetenida: _repos.estaRetenida,
      alReintentarLoRetenido: _repos.reintentarLoRetenido,
      repositorioPlanes: _repos.planes,
      molestias: _molestias,
      alCerrarPeticion: widget.recursos.operaciones?.cerrarPeticion,
      almacen: _almacen,
      editor: _editor,
      nadador: _nadador,
      planes: _planes,
      asignaciones: _asignaciones,
      resumenDelEntrenador: _resumen,
      plazasOcupadas: _plazasOcupadas,
      // **El encuentro virtual (021), el extremo de el.**
      plazasDeEncuentro: _todasLasPlazas,
      alOfrecerUnaPlaza: _lasPlazas == null ? null : _ofrecerUnaPlaza,
      horasAbiertas: _horasAbiertas,
      devolucionesPendientes: _devolucionesPendientes,
      alMarcarDevolucionResuelta: widget.recursos.operaciones == null
          ? null
          : _marcarDevolucionResuelta,
      alAbrirUnaHora: _lasCitas == null ? null : _abrirUnaHora,
      alRetirarUnaHora: _lasCitas == null ? null : _retirarUnaHora,
      alNoPoderAsistir: _lasCitas == null ? null : _noPudeAsistir,
      alRetirarUnaPlaza: _lasPlazas == null ? null : _retirarUnaPlaza,
      noSePudoContar: _noSePudoContar,
      queMirar: _queMirar,
      idsQueMirar: _resumen?.idsDe(_queMirar),
      alQuitarElFiltro: () => setState(() => _queMirar = QueMirar.todos),
      alMirar: (que) => setState(() {
        _queMirar = que;
        _destino = Destino.verPlan;
      }),
      irAVerPlan: () => setState(() => _destino = Destino.verPlan),
      alGenerar: _abrirGenerado,
      alRevisarPlan: _revisarPlan,
      quienPuedeRecibir: _quienPuedeRecibir,
      alEntregar: _entregar,
      alAprobar: _firmar,
      // **Sin condición de servidor**, al revés que los macrociclos de aquí
      // debajo: borrar funciona igual en los dos modos, porque el repositorio
      // de planes existe en los dos. Un control se esconde cuando no puede
      // terminar lo que empieza (H12), y este puede.
      alBorrarElPlan: _borrarElPlan,
      cargarElPlan: _repos.planes.obtener,
      // **Inscribir a una nadadora** (feature 028). Enchufado aqui, que es la
      // mitad que la 020 midio que se olvida: seis pruebas de comportamiento
      // pasan igual con un control construido y sin cablear.
      alCrearFicha: _crearUnaFicha,
      alInvitarConCodigo: _invitarConCodigo,
      alInvitarPorCorreo: _invitarPorCorreo,
      alRetirarInvitacion: _retirarUnaInvitacion,
      invitacionesPendientes: _invitacionesPendientes,
      codigoEmitido: _ultimoCodigoEmitido,
      fichaRecienCreada: _ultimaFichaCreada,
      // Sin servidor no se ofrece: un macrociclo que no se puede guardar es
      // una pantalla que no puede terminar lo que empieza (H12).
      alEmpezarUnMacrociclo: widget.recursos.firestore == null
          ? null
          : _empezarUnMacrociclo,
      alVerSuMacrociclo: widget.recursos.firestore == null
          ? null
          : _verSuMacrociclo,
      quienTieneMacrociclo: _macrocicloDe.keys.toSet(),
      macrociclos: widget.recursos.firestore == null
          ? null
          : _repos.macrociclos,
      // **Su teléfono y el servidor**: su historial no se queda en un
      // aparato (hallazgo del recorrido de la 009).
      registrosDelNadador: _repos.registrosDelNadador,
      // **Del servidor, no de su dispositivo** (feature 010, decisión D3).
      registrosDelEntrenador: _repos.registrosParaElEntrenador,
      // Aparte de `macrociclos`, que es el del nadador y se queda nulo sin
      // servidor para que `Ver Plan` enseñe su sesión de hoy.
      macrociclosDelEntrenador: _repos.macrociclos,
      // Lo que los nadadores le preguntaron sobre una sesión (US4).
      peticionesDeFeedback: _repos.peticionesDeFeedback,
      comunidades: _repos.comunidades,
      // Quién quiere entrar, y en qué comunidad preguntarlo (feature 012). La
      // comunidad no es un adorno: sin ella la consulta no se puede demostrar
      // por sus filtros y el servidor la rechaza entera.
      solicitudes: _repos.solicitudes,
      // El catálogo del mes de demostración (feature 013), dentro de `Generar`
      // y no en un sexto destino.
      demostracion: _repos.demostracion,
      alConfirmarEstructura: _confirmarEstructura,
      miComunidad: _miComunidad,
      alResolverIngreso: _resolverIngreso,
      alSacarDeLaComunidad: _sacarDeLaComunidad,
      // **El extremo que le faltaba al pago.** El servidor sabía emitir la
      // solicitud desde el primer commit de la 020; nadie la llamaba, así que
      // no había forma de cobrarle a una familia sin escribir en Firestore a
      // mano. Nulo sin servidor, y entonces la ficha no ofrece nada.
      alPedirElPago: widget.recursos.operaciones == null ? null : _pedirElPago,
      // **El extremo que le faltaba al consentimiento de vídeo.** El callback
      // pedirAlcance ya se le pasa al estado de ella desde la 019 y ninguna
      // pantalla lo llamaba nunca; esto lo pone donde el entrenador trabaja
      // con ella. Sin esto, ninguna familia puede autorizar nada.
      // **Y leer lo que llegó.** Las reglas que protegen `videos` llevaban
      // desde la 020 desplegadas y probadas, y nada en la app las ejercitaba:
      // no había forma de ver un vídeo sin abrir la consola de Firebase.
      losVideosDe: _sePuedeMandarVideo ? _susVideos : null,
      alMarcarElVideoVisto: _sePuedeMandarVideo ? _marcarVisto : null,
      alPedirElAlcanceDeVideo: widget.recursos.operaciones == null
          ? null
          : _pedirElAlcanceDeVideo,
      alSalirDeLaComunidad: _salirDeLaComunidad,
      dondeEsta: _nadador.dondeEsta,
      nombreDeMiComunidad: _nombreDeMiComunidad,
      alRetirarSolicitud: _retirarSolicitud,
      alPedirEntrar: _pedirEntrar,
      alCanjearUnCodigo: _canjearUnCodigo,
      vecesQueCambioLaComunidad: _vecesQueCambioLaComunidad,
      subPestanaDeGenerar: _subPestanaDeGenerar,
      ingresosEsperando: _ingresosEsperando,
      noSePudieronLeerLosIngresos: _noSePudieronLeerLosIngresos,
      alVerLasSolicitudes: _repos.solicitudes == null
          ? null
          : _verLasSolicitudes,
      asignacionesDelEntrenador: _repos.asignaciones,
      hoy: widget.hoyParaPruebas ?? DateTime.now(),
      selectorDePerfil: _selector,
      uid: widget.cuenta?.id ?? '',
      nadadorId: widget.cuenta?.nadadorId,
      repositorioPerfil: _repositorioPerfil,
      operaciones: widget.recursos.operaciones,
      identidad: widget.recursos.identidad,
      constancias: _constancias,
      suscripciones: _suscripciones,
      // **Aquí se enchufa por primera vez lo que la feature 004 construyó.**
      // `DerechosDelTitular` existía con sus pruebas y ninguna pantalla lo
      // montaba: los tres derechos de la Ley 1581 estaban en el código y no
      // estaban para la persona.
      derechos: DerechosDelTitular(
        nadadores: _repos.nadadores,
        registros: _repos.registrosParaContar,
        asignaciones: _repos.asignaciones,
      ),
      alElegirApariencia: widget.alElegirApariencia,
      conmutadorDeRecorrido: widget.modoLocal ? _conmutadorDeRecorrido() : null,
    );

    return PopScope(
      // Volver atrás lleva a `Home`; desde `Home`, sale de la app (H10).
      canPop: _destino == Destino.home,
      onPopInvokedWithResult: (hecho, _) {
        if (!hecho && _destino != Destino.home) {
          setState(() => _destino = Destino.home);
        }
      },
      child: Scaffold(
        // **Por debajo del reloj.** Sin esto, en un teléfono la franja de
        // sesión se pinta bajo la barra de estado y «Entrenador» queda encima
        // de la hora. El `Scaffold` no lo evita por su cuenta cuando no hay
        // `AppBar`, que es el caso desde que el HUB pone su propio título.
        //
        // `bottom: false` porque abajo ya se encarga `NavigationBar`, que
        // añade el hueco de la barra de gestos él mismo; duplicarlo dejaría
        // una franja vacía.
        body: AnchoDeLectura(
          child: MargenSeguro(
            abajo: false,
            child: Column(
              children: [
                _BarraDeSesion(
                  cuenta: widget.cuenta,
                  modoLocal: widget.modoLocal,
                ),
                // El nombre del destino, cuando la barra no puede mostrarlo.
                // Nadie se queda sin saber dónde está.
                _TituloDelDestino(destino: _destino),
                Expanded(
                  child: IndexedStack(
                    index: _destino.posicion,
                    children: [
                      for (final destino in Destino.values)
                        contenidoDe(destino, rol, ctx),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // **Y aire bajo la barra.** En un teléfono `NavigationBar` reserva
        // el hueco de la barra de gestos ella sola; en la PWA ese hueco es
        // cero y el HUB queda a ras del borde de la ventana (hallazgo 1).
        //
        // El relleno va **dentro** del color de la barra, no debajo: un
        // `Padding` por fuera dejaría una franja del color del `Scaffold`
        // bajo una barra que se ve flotando.
        bottomNavigationBar: LayoutBuilder(
          builder: (context, medidas) {
            // **Donde no caben, cede la barra y no la palabra**, y eso no
            // cambia. Lo que cambia es cómo se decide si caben: se **mide**.
            final caben = lasEtiquetasCaben(context, medidas.maxWidth);

            final abajo = MediaQuery.paddingOf(context).bottom;

            return ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainer,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: abajo > 0 ? 0 : Espaciado.corto,
                ),
                child: NavigationBar(
                  selectedIndex: _destino.posicion,
                  labelBehavior: caben
                      ? NavigationDestinationLabelBehavior.alwaysShow
                      : NavigationDestinationLabelBehavior.alwaysHide,
                  onDestinationSelected: (posicion) =>
                      setState(() => _destino = Destino.values[posicion]),
                  destinations: [
                    for (final destino in Destino.values)
                      NavigationDestination(
                        key: Key('destino-${destino.name}'),
                        icon: Icon(iconoDe(destino)),
                        selectedIcon: Icon(iconoDe(destino, activo: true)),
                        label: destino.etiqueta,
                        tooltip: destino.etiqueta,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Quién está dentro, y el aviso de modo local.
///
/// **Ya no lleva «Salir»**: cerrar sesión vive en `Ajustes` desde la feature
/// 007 (H23, FR-019), y tenerlo en dos sitios no lo hace más fácil de
/// encontrar, solo más fácil de pulsar sin querer.
///
/// El aviso de modo local **se queda**, porque avisa de una condición y no de
/// una identidad: sin servidor no hay consentimiento registrado, y el
/// principio V exige que entonces la app se use solo con datos de prueba.
class _BarraDeSesion extends StatelessWidget {
  const _BarraDeSesion({required this.cuenta, required this.modoLocal});

  final Cuenta? cuenta;
  final bool modoLocal;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;

    if (modoLocal) {
      // **Tono de cuidado, no de error.**
      //
      // El modo local no es un fallo: es un modo de trabajo, el que permite
      // desarrollar sin servidor. Lo que exige es cuidado.
      return const Padding(
        padding: EdgeInsets.symmetric(
          horizontal: Espaciado.amplio,
          vertical: Espaciado.corto,
        ),
        child: Aviso(
          tono: TonoDeAviso.cuidado,
          icono: Icons.cloud_off_outlined,
          claveDelMensaje: Key('aviso-modo-local'),
          mensaje:
              'Modo local, sin servidor: no hay cuentas ni consentimiento '
              'registrado, y nada se guarda al cerrar. Solo datos de prueba. '
              'El recorrido se elige en Ajustes.',
        ),
      );
    }

    final dentro = cuenta;
    if (dentro == null) return const SizedBox.shrink();

    return Material(
      key: const Key('barra-de-sesion'),
      color: esquema.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Espaciado.amplio,
          vertical: Espaciado.minimo,
        ),
        child: Row(
          children: [
            Icon(
              dentro.esEntrenador ? Icons.sports : Icons.person_outline,
              size: 18,
            ),
            const SizedBox(width: Espaciado.corto),
            Expanded(
              child: Text(
                dentro.esEntrenador ? 'Entrenador' : 'Nadador',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cuántos píxeles de ancho hacen falta para que las cinco etiquetas caben.
///
/// Medido, no elegido: la más larga —«Ver Plan»— pide 100 px con la etiqueta de
/// 13 px que la feature 005 fijó como suelo, y son cinco. Por debajo de esto la
/// barra pasa a iconos y el nombre va de título (garantía H9).
///
/// En la práctica: **ningún teléfono llega**. Los anchos de teléfono van de 320
/// a 430, así que las cinco etiquetas se ven en tableta y en escritorio, y en el
/// teléfono se ve el nombre del destino actual, entero, como título.
const double anchoParaLasEtiquetas = 500;

/// Si las cinco etiquetas caben enteras en [ancho].
///
/// **Se mide con la letra que esa persona tiene puesta**, y eso es la
/// corrección de un error de bulto de la feature 007.
///
/// Aquel número —500 px, «ningún teléfono llega»— salió de medir dentro de
/// `flutter test`, donde la fuente por omisión pinta **cada carácter como un
/// cuadrado del tamaño de la letra**. Por eso «Ver Plan» y «Análisis» daban
/// exactamente 100,0 px las dos: ocho caracteres por 12,5. Con una fuente de
/// verdad esas mismas palabras ocupan cerca de la mitad, así que en un
/// teléfono de 412 px —donde cada destino tiene 82— **sí caben**, y la app
/// estaba escondiendo las etiquetas por una cuenta hecha sobre una fuente que
/// nadie ve.
///
/// Medir en vez de suponer arregla además lo que el número fijo no podía: con
/// la letra del sistema al 130% o al 200% las etiquetas dejan de caber en el
/// mismo teléfono, y entonces la barra cede sola. El suelo de 13 px que la
/// feature 005 fijó sigue intacto: aquí no se encoge nada, se decide.
bool lasEtiquetasCaben(BuildContext context, double ancho) {
  final porDestino = ancho / Destino.values.length;
  final estilo = Theme.of(context).textTheme.labelMedium;
  final escala = MediaQuery.textScalerOf(context);

  for (final destino in Destino.values) {
    final medidor = TextPainter(
      text: TextSpan(text: destino.etiqueta, style: estilo),
      textDirection: TextDirection.ltr,
      textScaler: escala,
      maxLines: 1,
    )..layout();

    // La misma tolerancia de medio píxel que usa el cerrojo al comprobar que
    // un texto se lee entero: por debajo de eso es redondeo, no recorte.
    if (medidor.width > porDestino + 0.5) return false;
  }
  return true;
}

/// El nombre del destino, cuando la barra no puede mostrarlo.
///
/// No es decoración: es la mitad de la promesa. La barra cede las etiquetas en
/// pantallas angostas, y el nombre tiene que seguir leyéndose **entero y a
/// tamaño de lectura** en alguna parte.
class _TituloDelDestino extends StatelessWidget {
  const _TituloDelDestino({required this.destino});

  final Destino destino;

  @override
  Widget build(BuildContext context) {
    // **La misma pregunta que se hace la barra**, y por eso la misma
    // función: si se decidieran por separado habría un ancho en el que el
    // nombre no está en ninguno de los dos sitios, o está en los dos.
    final ancho = MediaQuery.sizeOf(context).width;
    if (lasEtiquetasCaben(context, ancho)) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(
        left: Espaciado.amplio,
        right: Espaciado.amplio,
        top: Espaciado.normal,
      ),
      child: Row(
        children: [
          Icon(iconoDe(destino, activo: true), size: 20),
          const SizedBox(width: Espaciado.corto),
          Expanded(
            child: Text(
              destino.etiqueta,
              key: Key('titulo-${destino.name}'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ],
      ),
    );
  }
}

/// Un selector para un vídeo que ya se eligió.
///
/// **Existe para que un vídeo recuperado entre por la misma puerta.** Lo que
/// Android se llevó por delante ya pasó por el selector de verdad; lo que falta
/// es medirlo y guardarlo, y eso lo hace el mismo método que todo lo demás.
class _ElSelectorYaEligio implements ElegirUnVideo {
  const _ElSelectorYaEligio(this._loQueSeRecupero);

  final VideoElegido _loQueSeRecupero;

  @override
  Future<VideoElegido?> elegir() async => _loQueSeRecupero;
}
