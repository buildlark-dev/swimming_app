/// Ajustes: donde cada quien manda sobre lo suyo.
///
/// Es el destino que hace ejercitables los tres derechos que la Ley 1581
/// reconoce al titular. Estaban construidos en el dominio desde la feature 004
/// —`DerechosDelTitular`, con sus pruebas— y **ninguna pantalla los usaba**. Un
/// derecho que solo existe en el dominio no está concedido.
///
/// Todo lo de aquí es de **quien está dentro** y de nadie más (H19). El
/// entrenador no gobierna desde aquí las cuentas de sus nadadores: lo que él ve
/// de ellos sigue en `Ver Plan`.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:natacion_app/datos/suscripcion/suscripcion_en_firestore.dart';
import 'package:natacion_app/ui/ajustes/un_ajuste.dart';
import 'package:natacion_app/ui/suscripcion/pantalla_suscripcion.dart';
import 'package:natacion_app/ui/componentes/fila_con_icono.dart';
import 'package:natacion_app/ui/ajustes/mi_comunidad.dart';
import 'package:natacion_app/ui/comunidad/canjear_una_invitacion.dart';
import 'package:natacion_app/ui/comunidad/mi_pertenencia.dart';
import 'package:natacion_app/dominio/comunidad/membresia.dart';
import 'package:natacion_app/datos/perfil/repositorio_perfil.dart';
import 'package:natacion_app/datos/preferencias/apariencia.dart';
import 'package:natacion_app/datos/servidor/operaciones.dart';
import 'package:natacion_app/dominio/consentimiento/constancia.dart';
import 'package:natacion_app/dominio/cuentas/perfil.dart';
import 'package:natacion_app/dominio/datos_personales/derechos_del_titular.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/ui/ajustes/apariencia.dart';
import 'package:natacion_app/ui/ajustes/lo_que_acepte.dart';
import 'package:natacion_app/ui/ajustes/mis_datos.dart';
import 'package:natacion_app/ui/ajustes/mis_derechos.dart';
import 'package:natacion_app/ui/ajustes/supresion.dart';
import 'package:natacion_app/ui/componentes/aviso.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class PantallaAjustes extends StatefulWidget {
  const PantallaAjustes({
    super.key,
    required this.uid,
    required this.repositorioPerfil,
    this.nadadorId,
    this.operaciones,
    this.identidad,
    this.constancias,
    this.derechos,
    this.alElegirApariencia,
    this.conmutadorDeRecorrido,
    this.comunidades,
    this.alSalirDeLaComunidad,
    this.dondeEsta,
    this.dondeEstaEnVivo,
    this.nombreDeMiComunidad,
    this.alRetirarSolicitud,
    this.alPedirEntrar,
    this.alCanjearUnCodigo,
    this.suscripciones,
    this.plazasOcupadas,
    this.yaTienePlan = false,
  });

  /// De quién es esta pantalla. Nunca de otra persona.
  final String uid;

  final RepositorioPerfil repositorioPerfil;

  /// Su ficha de nadador, si tiene. La cuenta del entrenador no tiene.
  final String? nadadorId;

  /// Nulas sin servidor: entonces se ve pero no se corrige, y se dice.
  final OperacionesDelServidor? operaciones;

  /// Su suscripción y su cuota, para la fila de abajo. Nulo sin Firestore.
  ///
  /// **Aquí es donde cancelar se vuelve alcanzable.** El FR-023 pide que
  /// cancelar no cueste más que suscribirse, y hasta esta fila no había forma
  /// de llegar a la pantalla donde está el botón: el servidor sabía cancelar y
  /// nada lo llamaba.
  final SuscripcionesQueSeLeen? suscripciones;

  /// Cuántas plazas Premium van ocupadas, si se sabe. Nulo **no promete ni
  /// niega capacidad**: se calla en vez de inventar escasez.
  final int? plazasOcupadas;

  final Identidad? identidad;
  final LectorDeConstancias? constancias;
  final DerechosDelTitular? derechos;

  final ValueChanged<Apariencia>? alElegirApariencia;

  /// Solo en modo local: sin rol que consultar, el recorrido se elige a
  /// propósito (decisión D13).
  final Widget? conmutadorDeRecorrido;

  /// Donde el entrenador le pone nombre a lo suyo (feature 012, US1).
  ///
  /// Nulo sin servidor: entonces la sección no se pinta, porque no hay dónde
  /// guardarlo.
  final RepositorioComunidades? comunidades;

  /// Salir de su comunidad (feature 012, FR-025).
  ///
  /// **Aquí porque aquí es donde ella gobierna su cuenta**: al lado de sus
  /// datos, sus derechos y la supresión. Nula sin servidor, o si no pertenece
  /// a ninguna, y entonces la sección no existe.
  final Future<void> Function()? alSalirDeLaComunidad;

  /// Dónde está ella respecto de pertenecer a algo (feature 012). Decide si
  /// esta pantalla le ofrece salir, retirar lo que pidió, o nada.
  final DondeEsta? dondeEsta;

  /// Lo mismo que [dondeEsta], pero enterándose de los cambios.
  ///
  /// **A6 de la 023, su hallazgo 4.** «Con quién entrenas» se abre como una
  /// página propia, empujada al `Navigator`, y una página empujada se
  /// construye una vez: el `setState` del HUB no la vuelve a construir. Así
  /// que ella pedía entrar, el HUB se enteraba de que pasaba a esperar, y esa
  /// página seguía diciéndole que no está con ningún entrenador —con el botón
  /// de pedir encendido, invitándola a pedir otra vez lo que ya pidió—.
  ///
  /// Nulo en modo local y en las pruebas que no lo necesitan: entonces manda
  /// [dondeEsta] y la página se queda como estaba, que es lo de antes.
  final ValueListenable<DondeEsta?>? dondeEstaEnVivo;

  /// El nombre con el que lo reconoce: el letrero que el entrenador organizó.
  final String? nombreDeMiComunidad;

  /// Retirar lo que pidió, mientras nadie le ha contestado (FR-007).
  final Future<void> Function()? alRetirarSolicitud;

  /// Abrir donde elige comunidad y pide entrar (FR-005). Nulo sin servidor.
  final VoidCallback? alPedirEntrar;

  /// Ella canjea el codigo que le dieron (feature 028).
  ///
  /// Nulo sin servidor, y entonces no se pinta: un control que no lleva a
  /// ninguna parte es peor que no tenerlo.
  final Future<void> Function(String codigo)? alCanjearUnCodigo;

  /// Si ya tiene un plan que entrenar: cambia lo que la tarjeta de
  /// pertenencia puede afirmar.
  final bool yaTienePlan;

  @override
  State<PantallaAjustes> createState() => _PantallaAjustesState();
}

class _PantallaAjustesState extends State<PantallaAjustes> {
  /// Abre su suscripción: lo que tiene, lo que le queda y el botón de irse.
  ///
  /// **Se lee al abrir y no se guarda en el estado de esta pantalla.** La cuota
  /// se deriva en el momento de preguntar (D2), así que una copia guardada aquí
  /// envejecería en cuanto subiera un vídeo.
  Future<void> _abrirLaSuscripcion(BuildContext context) async {
    final suscripciones = widget.suscripciones;
    final nadadorId = widget.nadadorId;
    if (suscripciones == null || nadadorId == null) return;

    final ahora = DateTime.now();
    final LoSuyo suyo;
    try {
      suyo = await suscripciones.loSuyo(nadadorId, ahora);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo leer tu suscripción. Inténtalo otra vez.'),
        ),
      );
      return;
    }

    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PantallaSuscripcion(
          suscripcion: suyo.suscripcion,
          cuota: suyo.cuota,
          ahora: ahora,
          plazasOcupadas: widget.plazasOcupadas,
          // **Cancelar llama al servidor**, que lee de quién es la suscripción
          // del token y no de la petición: mandarlo sería poder cancelar la de
          // otra persona.
          alCancelar: widget.operaciones == null
              ? null
              : () async {
                  try {
                    await widget.operaciones!.cancelarSuscripcion();
                  } on FalloDelServidor catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(e.mensaje)),
                    );
                  }
                },
        ),
      ),
    );
  }

  /// El valor fijo, para cuando no hay nadie a quien escuchar.
  ///
  /// Se crea una vez y no cada `build`: un `ValueNotifier` nuevo por
  /// construcción dejaría oyentes colgando de uno que ya nadie mira.
  late final ValueNotifier<DondeEsta?> _laFoto = ValueNotifier(
    widget.dondeEsta,
  );

  @override
  void dispose() {
    _laFoto.dispose();
    super.dispose();
  }

  Perfil? _perfil;
  ConstanciaDeConsentimiento? _constancia;
  bool _cargando = true;
  String? _avisoDeClave;

  /// Qué no se pudo leer, para decirlo. Nulo cuando se leyó todo.
  String? _noSePudoLeer;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  /// Carga cada cosa **por separado**, y si una falla sigue con las demás.
  ///
  /// Antes era un `await` detrás de otro sin red de seguridad: lo que fallara
  /// se llevaba por delante la pantalla entera y la dejaba con la rueda dando
  /// vueltas, que no se distingue de estar tardando. Lo vio el teléfono con la
  /// cuenta de una nadadora —el documento de consentimiento tenía la fecha en
  /// otro formato— y lo que se perdía no era un dato: eran los tres derechos
  /// de la Ley 1581 y el botón de pedir el borrado, inalcanzables.
  ///
  /// Que no se pueda leer algo se dice. Quedarse callado girando, no.
  Future<void> _cargar() async {
    final noSePudo = <String>[];

    Perfil? perfil;
    try {
      perfil = await widget.repositorioPerfil.obtener(widget.uid);
    } catch (_) {
      noSePudo.add('tus datos de cuenta');
    }

    ConstanciaDeConsentimiento? constancia;
    final nadadorId = widget.nadadorId;
    if (nadadorId != null) {
      try {
        constancia = await widget.constancias?.de(nadadorId);
      } catch (_) {
        noSePudo.add('la constancia del consentimiento');
      }
    }

    if (!mounted) return;
    setState(() {
      _perfil = perfil;
      _constancia = constancia;
      _cargando = false;
      _noSePudoLeer = noSePudo.isEmpty
          ? null
          : 'No se pudo leer ${noSePudo.join(' ni ')}. Lo demás de esta '
                'pantalla funciona igual.';
    });
  }

  Future<void> _pedirCambioDeClave() async {
    try {
      await widget.identidad?.pedirCambioDeClave();
      if (mounted) {
        setState(
          () => _avisoDeClave =
              'Te mandamos un correo para cambiar la contraseña.',
        );
      }
    } on FalloDeAcceso catch (e) {
      if (mounted) setState(() => _avisoDeClave = e.mensaje);
    }
  }

  @override
  Widget build(BuildContext context) {
    final perfil = _perfil;

    if (_cargando) {
      return const Center(
        key: Key('ajustes-cargando'),
        child: CircularProgressIndicator(),
      );
    }

    // **Un índice, no una pila.** Antes esta pantalla desplegaba las ocho
    // secciones a la vez, en una columna que había que recorrer entera para
    // llegar a una. Ahora cada asunto es una línea que dice qué hay dentro,
    // y el contenido —los mismos widgets de siempre— vive detrás.
    return ListView(
      key: const Key('ajustes'),
      // **Margen a los lados para que el suelo de la pantalla se vea.** Lo
      // encontraron las capturas de la 016: la tarjeta del índice iba de borde
      // a borde y el gris solo asomaba por abajo, así que la pantalla volvía a
      // leerse como un campo plano aunque el tema ya tuviera dos superficies.
      //
      // Una tarjeta que toca los bordes no es una tarjeta: es el fondo con
      // otro color.
      padding: const EdgeInsets.symmetric(
        vertical: Espaciado.corto,
        horizontal: Espaciado.amplio,
      ),
      children: [
        if (_noSePudoLeer != null) ...[
          // **De cuidado, no de error.** No se perdió nada: hay algo que no
          // se pudo leer y el resto de la pantalla sirve igual. Va arriba y
          // fuera del índice, porque afecta a lo que hay detrás de dos
          // filas y quien no entre en ellas igual tiene que saberlo.
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Espaciado.amplio,
              Espaciado.corto,
              Espaciado.amplio,
              Espaciado.amplio,
            ),
            child: Aviso(
              tono: TonoDeAviso.cuidado,
              icono: Icons.cloud_off_outlined,
              claveDelMensaje: const Key('ajustes-no-se-pudo-leer'),
              mensaje: _noSePudoLeer!,
            ),
          ),
        ],

        // **El índice va dentro de una tarjeta** (016). Una lista de filas
        // sobre el suelo gris de la pantalla se lee como algo sin terminar;
        // en la referencia que él trajo, las filas viven dentro de la
        // tarjeta y el título de la sección va fuera. El aviso de arriba se
        // queda fuera a propósito, porque habla de lo que hay detrás de dos
        // filas y no del índice.
        Tarjeta(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sin perfil no se pueden abrir estas dos, y **lo que viene después
              // sí**: los derechos y el borrado no dependen de haber podido leer
              // el nombre. Así que no se pinta la fila en vez de pintarla y dejar
              // que termine en una pantalla vacía (H12).
              if (perfil != null) ...[
                FilaConIcono(
                  key: const Key('ajustes-mis-datos'),
                  icono: Icons.person_outline,
                  titulo: 'Mis datos',
                  descripcion: 'Tu nombre, tu fecha de nacimiento y tu país',
                  alAbrir: () => UnAjuste.abrir(
                    context,
                    titulo: 'Mis datos',
                    child: MisDatos(
                      perfil: perfil,
                      operaciones: widget.operaciones,
                      alCorregir: _cargar,
                    ),
                  ),
                ),
                const Divider(height: 1),
                FilaConIcono(
                  key: const Key('ajustes-lo-que-acepte'),
                  icono: Icons.shield_outlined,
                  titulo: 'Lo que aceptaste',
                  descripcion:
                      'Los términos y la constancia del consentimiento',
                  alAbrir: () => UnAjuste.abrir(
                    context,
                    titulo: 'Lo que aceptaste',
                    child: LoQueAcepte(perfil: perfil, constancia: _constancia),
                  ),
                ),
                const Divider(height: 1),
              ],

              // **Solo el entrenador.** Una nadadora no tiene comunidad que
              // nombrar, y que su `nadadorId` sea nulo es justo lo que distingue
              // la cuenta de él de la de ella en esta pantalla.
              if (widget.nadadorId == null) ...[
                FilaConIcono(
                  key: const Key('ajustes-mi-comunidad'),
                  icono: Icons.groups_outlined,
                  titulo: 'Mi comunidad',
                  descripcion:
                      'El nombre con el que te encuentran tus nadadores',
                  alAbrir: () => UnAjuste.abrir(
                    context,
                    titulo: 'Mi comunidad',
                    child: MiComunidad(
                      entrenadorId: widget.uid,
                      comunidades: widget.comunidades,
                    ),
                  ),
                ),
                const Divider(height: 1),
              ],

              // **Su suscripción, solo si es suya.** La cuenta del entrenador
              // no se suscribe a nada: él cobra, no paga.
              if (widget.nadadorId != null) ...[
                FilaConIcono(
                  key: const Key('ajustes-mi-suscripcion'),
                  icono: Icons.card_membership_outlined,
                  titulo: 'Tu suscripción',
                  descripcion: 'Qué tienes, qué te queda este mes, y cómo irte',
                  alAbrir: () => _abrirLaSuscripcion(context),
                ),
                const Divider(height: 1),
              ],

              // Y lo mismo por el otro lado: ella se va cuando quiera (FR-025).
              FilaConIcono(
                key: const Key('ajustes-mi-pertenencia'),
                icono: Icons.pool_outlined,
                titulo: 'Con quién entrenas',
                descripcion: 'Tu comunidad, o cómo pedir entrar en una',
                alAbrir: () => UnAjuste.abrir(
                  context,
                  titulo: 'Con quién entrenas',
                  // **Escuchando, no una foto** (A6). La tarjeta de dentro
                  // cambia sola cuando ella pide entrar, sin que haya que
                  // salir y volver a entrar en esta página.
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ValueListenableBuilder<DondeEsta?>(
                        valueListenable: widget.dondeEstaEnVivo ?? _laFoto,
                        builder: (_, donde, _) => MiPertenencia(
                          dondeEsta: donde,
                          nombreDeLaComunidad: widget.nombreDeMiComunidad,
                          alSalir: widget.alSalirDeLaComunidad,
                          alRetirarSolicitud: widget.alRetirarSolicitud,
                          alPedirEntrar: widget.alPedirEntrar,
                          yaTienePlan: widget.yaTienePlan,
                        ),
                      ),
                      // **Canjear un código va aquí** (feature 028), junto a su
                      // pertenencia, porque es la misma pregunta mirada desde
                      // el otro lado: con quién entrena. Quien recibió un
                      // código no está pidiendo entrar —ya la invitaron—, así
                      // que el control vive al lado y no dentro de «pedir
                      // entrar», que es otra cosa.
                      if (widget.alCanjearUnCodigo != null)
                        CanjearUnaInvitacion(
                          alCanjear: widget.alCanjearUnCodigo!,
                        ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),

              FilaConIcono(
                key: const Key('ajustes-mis-derechos'),
                icono: Icons.policy_outlined,
                titulo: 'Mis derechos',
                descripcion:
                    'Consultar, corregir y llevarte lo tuyo (Ley 1581)',
                alAbrir: () => UnAjuste.abrir(
                  context,
                  titulo: 'Mis derechos',
                  child: MisDerechos(
                    derechos: widget.derechos,
                    nadadorId: widget.nadadorId,
                  ),
                ),
              ),
              const Divider(height: 1),

              FilaConIcono(
                key: const Key('ajustes-apariencia'),
                icono: Icons.palette_outlined,
                titulo: 'Apariencia',
                descripcion: 'Claro, oscuro o como lo tenga el teléfono',
                alAbrir: () => UnAjuste.abrir(
                  context,
                  titulo: 'Apariencia',
                  child: SeccionApariencia(alElegir: widget.alElegirApariencia),
                ),
              ),
              const Divider(height: 1),

              FilaConIcono(
                key: const Key('ajustes-la-cuenta'),
                icono: Icons.lock_outline,
                titulo: 'Tu cuenta',
                descripcion: 'El correo con el que entras y tu contraseña',
                alAbrir: () => UnAjuste.abrir(
                  context,
                  titulo: 'Tu cuenta',
                  child: _LaCuenta(
                    identidad: widget.identidad,
                    avisoDeClave: _avisoDeClave,
                    alPedirClave: _pedirCambioDeClave,
                  ),
                ),
              ),

              if (widget.conmutadorDeRecorrido != null) ...[
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(Espaciado.amplio),
                  child: Tarjeta(child: widget.conmutadorDeRecorrido!),
                ),
              ],

              // **Abajo, aparte, y apagadas.**
              //
              // Borrar los datos y salir no son asuntos que se consulten: son el
              // final de la lista. La referencia que trajo el entrenador los pinta
              // en rojo, y el cerrojo de `avisos_test.dart` tiene razones medidas
              // para no hacerlo: de cincuenta y cuatro usos de color semántico,
              // treinta y cuatro estaban en la familia de error y solo dos eran
              // errores de verdad. Borrar a propósito no lo es.
              //
              // Así que se distinguen **al revés**: las demás filas llevan el
              // icono en el color de acento y estas dos en el gris del tema. Se
              // separan del resto sin reclamar la atención que merece un fallo, y
              // el rojo sigue significando una sola cosa en toda la app.
              const SizedBox(height: Espaciado.seccion),
              FilaConIcono(
                key: const Key('ajustes-borrar'),
                icono: Icons.delete_outline,
                tono: Theme.of(context).colorScheme.onSurfaceVariant,
                titulo: 'Borrar mis datos',
                descripcion: 'Se van de aquí y del servidor, y no se recuperan',
                alAbrir: () => UnAjuste.abrir(
                  context,
                  titulo: 'Borrar mis datos',
                  child: Supresion(
                    operaciones: widget.operaciones,
                    alSuprimir: () async {
                      // Sin datos y sin cuenta, lo que queda es salir.
                      await widget.identidad?.cerrarSesion();
                    },
                  ),
                ),
              ),

              // **Salir va al final y fuera del índice.** No es un asunto que se
              // consulte: es la salida, y quien la busca la busca abajo. Estuvo
              // dentro de «Tu cuenta», que es donde nadie la encontraba sin
              // abrir una fila que promete otra cosa.
              //
              // Perfilado y no relleno: lo que hace es irse, no destruir nada.
              if (widget.identidad != null) ...[
                const SizedBox(height: Espaciado.seccion),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Espaciado.amplio,
                  ),
                  child: OutlinedButton.icon(
                    key: const Key('ajustes-cerrar-sesion'),
                    onPressed: () => widget.identidad!.cerrarSesion(),
                    icon: const Icon(Icons.logout),
                    label: const Text('Cerrar sesión'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(
                        context,
                      ).colorScheme.onSurfaceVariant,
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                      minimumSize: const Size.fromHeight(
                        Espaciado.areaPulsableMinima,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: Espaciado.generoso),
            ],
          ),
        ),
      ],
    );
  }
}

class _LaCuenta extends StatelessWidget {
  const _LaCuenta({
    required this.identidad,
    required this.avisoDeClave,
    required this.alPedirClave,
  });

  final Identidad? identidad;
  final String? avisoDeClave;
  final VoidCallback alPedirClave;

  @override
  Widget build(BuildContext context) {
    if (identidad == null) {
      return const Tarjeta(
        child: Aviso(
          tono: TonoDeAviso.cuidado,
          icono: Icons.cloud_off_outlined,
          mensaje: 'Sin servidor no hay sesión que cerrar.',
        ),
      );
    }

    return Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // **Por correo, no en un formulario** (H30). Una pantalla que pide la
          // contraseña nueva sin comprobar quién la escribe deja que cualquiera
          // con el teléfono desbloqueado se quede con la cuenta, y el teléfono
          // lo comparten hermanos.
          OutlinedButton.icon(
            key: const Key('ajustes-cambiar-clave'),
            onPressed: alPedirClave,
            icon: const Icon(Icons.mail_outlined),
            label: const Text('Cambiar mi contraseña'),
          ),
          if (avisoDeClave != null) ...[
            const SizedBox(height: Espaciado.normal),
            Aviso(
              tono: TonoDeAviso.informativo,
              icono: Icons.info_outline,
              mensaje: avisoDeClave!,
            ),
          ],
        ],
      ),
    );
  }
}
