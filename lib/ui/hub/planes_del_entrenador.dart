/// El `Ver Plan` del entrenador: sus planes y sus nadadores.
///
/// Los dos en un destino, no en dos. La barra tiene cinco posiciones y el panel
/// de nadadores no se queda con una: buscar un plan y buscar a quién se lo
/// entregó son la misma tarea vista por dos lados.
///
/// Buscar y filtrar por nadador es FR-010, y sirve para lo que el entrenador
/// hace de verdad: encontrar el plan de alguien entre veinte.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/video/los_videos_de.dart';
import 'package:natacion_app/dominio/entidades/asignacion.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/ui/suscripcion/pedir_el_pago.dart';
import 'package:natacion_app/ui/nadador/resultado_de_pedir_el_alcance.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/hub/resumen_del_entrenador.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/ui/componentes/campo.dart';
import 'package:natacion_app/ui/componentes/estado_vacio.dart';
import 'package:natacion_app/ui/componentes/etiqueta_de_estado.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/dominio/comunidad/invitacion.dart';
import 'package:natacion_app/ui/comunidad/invitaciones_pendientes.dart';
import 'package:natacion_app/ui/comunidad/pantalla_inscribir.dart';
import 'package:natacion_app/ui/nadadores/pantalla_perfiles.dart';
import 'package:natacion_app/ui/planes/pantalla_plan.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class PlanesDelEntrenador extends StatefulWidget {
  const PlanesDelEntrenador({
    super.key,
    required this.planes,
    required this.asignaciones,
    required this.nadadores,
    required this.versionMetodologia,
    required this.alEntregar,
    this.alAprobar,
    this.queMirar = QueMirar.todos,
    this.idsQueMirar,
    this.alQuitarElFiltro,
    this.alEmpezarUnMacrociclo,
    this.alVerSuMacrociclo,
    this.quienTieneMacrociclo = const {},
    this.alSacarDeLaComunidad,
    this.alPedirElPago,
    this.alPedirElAlcanceDeVideo,
    this.losVideosDe,
    this.alMarcarElVideoVisto,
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
  });

  final List<Plan> planes;
  final List<Asignacion> asignaciones;
  final RepositorioNadadores nadadores;
  final String versionMetodologia;
  final Future<void> Function(Plan, List<String>) alEntregar;

  /// Qué hacer con la firma. **La otra mitad del hallazgo 6 de su recorrido**:
  /// esta vista y el hub montan la misma pantalla, y las dos la montaban sin
  /// nada con lo que guardar lo aprobado.
  final Future<void> Function(Plan, Map<String, dynamic>)? alAprobar;

  /// A quiénes se les puede entregar un plan, de entre los que se le pasen.
  ///
  /// **A7 de la 023, su hallazgo 9**: «el consentimiento sigue impidiendo
  /// entregar a un nadador mayor de edad». `PantallaPlan` pide ese conjunto y
  /// su valor por omisión es el vacío —fallar cerrado—; esta vista, que es una
  /// de las dos que la montan, no se lo pasaba nunca. Resultado: el diálogo de
  /// entrega marcaba a todo el mundo como sin consentimiento.
  final Future<Set<String>> Function(List<Nadador>)? quienPuedeRecibir;

  /// Qué grupo se está mirando, porque se tocó un número de la portada.
  final QueMirar queMirar;

  /// Los planes de ese grupo. Nulo significa «todos».
  ///
  /// Vienen calculados del mismo sitio que el número: así el número y la lista
  /// que abre no pueden decir cosas distintas.
  final Set<String>? idsQueMirar;

  final VoidCallback? alQuitarElFiltro;

  /// Empezar un macrociclo para un nadador (feature 009).
  ///
  /// Nula sin servidor: sin dónde guardarlo, ofrecerlo llevaría a una pantalla
  /// que no puede terminar lo que empieza, y un control que no lleva a ninguna
  /// parte está prohibido desde la feature 007 (H12).
  final void Function(Nadador)? alEmpezarUnMacrociclo;

  /// Abrir el macrociclo que un nadador ya tiene (feature 009).
  final void Function(Nadador)? alVerSuMacrociclo;

  /// Quiénes tienen macrociclo, de una sola consulta.
  final Set<String> quienTieneMacrociclo;

  /// Sacarla de su comunidad (feature 012, FR-025). Nulo sin servidor, y
  /// entonces la ficha no ofrece el control: uno deshabilitado como señuelo
  /// está prohibido desde la feature 007 (H12).
  final Future<void> Function(Nadador)? alSacarDeLaComunidad;

  /// Mandarle a su familia el enlace de pago (feature 020).
  final Future<ResultadoDePedirElPago> Function(Nadador, String)?
  alPedirElPago;

  /// Pedirle a su familia permiso para grabarla (feature 019b).
  final Future<ResultadoDePedirElAlcance> Function(Nadador, String)?
  alPedirElAlcanceDeVideo;

  final Future<List<VideoQueSePuedeVer>> Function(Nadador)? losVideosDe;
  final Future<bool> Function(String)? alMarcarElVideoVisto;

  /// Borrar un plan en borrador (hallazgo 2 de la PWA).
  ///
  /// **A qué planes se les ofrece lo dice `Plan.sePuedeBorrar`** y no esta
  /// pantalla: un borrador que no sea mesociclo de un macrociclo. Nulo donde
  /// no haya dónde borrar, y entonces la fila no lleva el control en lugar de
  /// llevarlo apagado (H12).
  final Future<void> Function(Plan)? alBorrarElPlan;

  /// Lee un plan entero, con sus sesiones. Ver `_abrir`.
  final Future<Plan?> Function(String id)? cargarElPlan;

  /// **Inscribir a una nadadora** (feature 028). Va aqui, donde el ya trabaja
  /// con ellas, por lo mismo que el alcance de video vive en la ficha: crear a
  /// alguien e invitarla son dos mitades de la misma conversacion.
  ///
  /// Nulo sin servidor, y entonces la seccion no se pinta: un control que no
  /// lleva a ninguna parte es peor que no tenerlo.
  final Future<String> Function(String nombre)? alCrearFicha;

  final Future<void> Function(String fichaId)? alInvitarConCodigo;

  final Future<void> Function(String fichaId, String correo)?
  alInvitarPorCorreo;

  final Future<void> Function(String fichaId)? alRetirarInvitacion;

  final List<Invitacion> invitacionesPendientes;

  final String? codigoEmitido;

  final String? fichaRecienCreada;

  @override
  State<PlanesDelEntrenador> createState() => _PlanesDelEntrenadorState();
}

class _PlanesDelEntrenadorState extends State<PlanesDelEntrenador> {
  int _cual = 0;
  String _busqueda = '';
  String? _nadadorFiltrado;
  List<Nadador> _suyos = const [];

  /// Quiénes pueden recibir un plan. **Vacío hasta que se sepa**, igual que en
  /// `PantallaPlan`: ante la duda no se entrega.
  Set<String> _conConsentimiento = const <String>{};

  @override
  void initState() {
    super.initState();
    _cargarNadadores();
  }

  Future<void> _cargarNadadores() async {
    try {
      final nadadores = await widget.nadadores.listar();
      if (mounted) setState(() => _suyos = nadadores);

      // **Y quiénes de ellos pueden recibir un plan** (A7). Se pregunta aquí,
      // donde la lista de nadadores ya está leída, para no leerla dos veces.
      // La regla vive en `quienPuedeRecibirPlan`, la misma que usa el HUB por
      // su ruta: dos cálculos que se parecen serían dos sitios donde
      // equivocarse, y equivocarse en esto lo paga una familia.
      final pueden = await widget.quienPuedeRecibir?.call(nadadores);
      if (mounted && pueden != null) {
        setState(() => _conConsentimiento = pueden);
      }
    } on FalloDeDatos {
      // Sin nadadores que listar, el filtro no aparece y los planes se siguen
      // viendo. Es un filtro, no una condición para trabajar.
    }
  }

  /// Los planes que pasan la búsqueda y el filtro.
  List<Plan> get _visibles {
    final texto = _busqueda.trim().toLowerCase();

    return widget.planes.where((plan) {
      // El grupo que se vino a mirar desde la portada, si vino alguno.
      final grupo = widget.idsQueMirar;
      if (grupo != null && !grupo.contains(plan.id)) return false;

      if (texto.isNotEmpty &&
          !plan.nombre.toLowerCase().contains(texto) &&
          !(plan.pruebaObjetivo.toLowerCase().contains(texto))) {
        return false;
      }

      final nadadorId = _nadadorFiltrado;
      if (nadadorId == null) return true;

      return widget.asignaciones.any(
        (a) => a.planId == plan.id && a.nadadorId == nadadorId,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('ver-plan-del-entrenador'),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Espaciado.amplio,
            vertical: Espaciado.corto,
          ),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                value: 0,
                label: Text('Planes'),
                icon: Icon(Icons.description_outlined),
              ),
              ButtonSegment(
                value: 1,
                label: Text('Nadadores'),
                icon: Icon(Icons.groups_outlined),
              ),
            ],
            selected: {_cual},
            onSelectionChanged: (cual) => setState(() => _cual = cual.first),
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _cual,
            children: [
              _ListaDePlanes(
                planes: _visibles,
                hayAlguno: widget.planes.isNotEmpty,
                nadadores: _suyos,
                nadadorFiltrado: _nadadorFiltrado,
                versionMetodologia: widget.versionMetodologia,
                asignaciones: widget.asignaciones,
                alEntregar: widget.alEntregar,
                alAprobar: widget.alAprobar,
                alBuscar: (texto) => setState(() => _busqueda = texto),
                alFiltrar: (id) => setState(() => _nadadorFiltrado = id),
                queMirar: widget.idsQueMirar == null ? null : widget.queMirar,
                alQuitarElFiltro: widget.alQuitarElFiltro,
                alBorrarElPlan: widget.alBorrarElPlan,
                cargarElPlan: widget.cargarElPlan,
                conConsentimiento: _conConsentimiento,
              ),
              if (widget.alCrearFicha != null &&
                  widget.alInvitarConCodigo != null &&
                  widget.alInvitarPorCorreo != null) ...[
                PantallaInscribir(
                  alCrearFicha: widget.alCrearFicha!,
                  alInvitarConCodigo: widget.alInvitarConCodigo!,
                  alInvitarPorCorreo: widget.alInvitarPorCorreo!,
                  fichaRecienCreada: widget.fichaRecienCreada,
                  codigoEmitido: widget.codigoEmitido,
                ),
                if (widget.alRetirarInvitacion != null)
                  InvitacionesPendientes(
                    invitaciones: widget.invitacionesPendientes,
                    nombrePorFicha: (fichaId) => fichaId,
                    alRetirar: (fichaId) =>
                        widget.alRetirarInvitacion!(fichaId),
                  ),
              ],
              PantallaPerfiles(
                repositorio: widget.nadadores,
                alEmpezarUnMacrociclo: widget.alEmpezarUnMacrociclo,
                alVerSuMacrociclo: widget.alVerSuMacrociclo,
                quienTieneMacrociclo: widget.quienTieneMacrociclo,
                alSacarDeLaComunidad: widget.alSacarDeLaComunidad,
                alPedirElPago: widget.alPedirElPago,
                alPedirElAlcanceDeVideo: widget.alPedirElAlcanceDeVideo,
              losVideosDe: widget.losVideosDe,
              alMarcarElVideoVisto: widget.alMarcarElVideoVisto,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ListaDePlanes extends StatelessWidget {
  const _ListaDePlanes({
    required this.planes,
    required this.hayAlguno,
    required this.nadadores,
    required this.nadadorFiltrado,
    required this.versionMetodologia,
    required this.asignaciones,
    required this.alEntregar,
    this.alAprobar,
    required this.alBuscar,
    required this.alFiltrar,
    this.queMirar,
    this.alQuitarElFiltro,
    this.alBorrarElPlan,
    this.cargarElPlan,
    this.conConsentimiento = const <String>{},
  });

  final List<Plan> planes;
  final bool hayAlguno;
  final List<Nadador> nadadores;
  final String? nadadorFiltrado;
  final String versionMetodologia;
  final List<Asignacion> asignaciones;
  final Future<void> Function(Plan, List<String>) alEntregar;
  final Future<void> Function(Plan, Map<String, dynamic>)? alAprobar;
  final ValueChanged<String> alBuscar;
  final ValueChanged<String?> alFiltrar;

  /// Quiénes pueden recibir un plan (A7, su hallazgo 9). Vacío por omisión,
  /// como en `PantallaPlan`: no se entrega a nadie mientras no conste que
  /// puede.
  final Set<String> conConsentimiento;

  /// El grupo que se vino a mirar desde la portada, si vino alguno.
  final QueMirar? queMirar;
  final VoidCallback? alQuitarElFiltro;
  final Future<void> Function(Plan)? alBorrarElPlan;

  /// Lee un plan entero, con sus sesiones. Ver `_abrir`.
  final Future<Plan?> Function(String id)? cargarElPlan;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(Espaciado.amplio),
      children: [
        // Qué grupo se está mirando, y cómo salir de él. Un filtro que no se
        // ve es un filtro que deja al entrenador preguntándose dónde están
        // sus otros planes.
        if (queMirar != null) ...[
          InputChip(
            key: const Key('filtro-de-la-portada'),
            avatar: const Icon(Icons.filter_alt_outlined, size: 18),
            label: Text(queMirar!.etiqueta),
            onDeleted: alQuitarElFiltro,
          ),
          const SizedBox(height: Espaciado.normal),
        ],
        Campo(
          key: const Key('buscar-plan'),
          etiqueta: 'Buscar un plan',
          ayuda: 'Por nombre o por prueba objetivo',
          alCambiar: alBuscar,
        ),
        if (nadadores.isNotEmpty) ...[
          const SizedBox(height: Espaciado.normal),
          Wrap(
            spacing: Espaciado.corto,
            runSpacing: Espaciado.corto,
            children: [
              ChoiceChip(
                label: const Text('Todos'),
                selected: nadadorFiltrado == null,
                onSelected: (_) => alFiltrar(null),
              ),
              for (final nadador in nadadores)
                ChoiceChip(
                  label: Text(nadador.nombre),
                  selected: nadadorFiltrado == nadador.id,
                  onSelected: (_) => alFiltrar(nadador.id),
                ),
            ],
          ),
        ],
        const SizedBox(height: Espaciado.amplio),
        if (planes.isEmpty)
          EstadoVacio(
            icono: Icons.search_off_outlined,
            titulo: hayAlguno
                ? 'Ningún plan coincide'
                : 'Todavía no has generado ningún plan',
            queHacer: hayAlguno
                ? 'Prueba con otro nombre, u quita el filtro de nadador.'
                : 'Empieza en «Generar»: la app devuelve el microciclo '
                      'cuadrado para que lo revises y lo firmes.',
          )
        else
          for (final plan in planes) ...[
            _FilaDePlan(
              plan: plan,
              versionMetodologia: versionMetodologia,
              nadadores: nadadores,
              yaAsignados: [
                for (final a in asignaciones)
                  if (a.planId == plan.id) a.nadadorId,
              ],
              alEntregar: alEntregar,
              alAprobar: alAprobar,
              alBorrarElPlan: alBorrarElPlan,
              cargarElPlan: cargarElPlan,
              conConsentimiento: conConsentimiento,
            ),
            const SizedBox(height: Espaciado.normal),
          ],
      ],
    );
  }
}

class _FilaDePlan extends StatelessWidget {
  const _FilaDePlan({
    required this.plan,
    required this.versionMetodologia,
    required this.nadadores,
    required this.yaAsignados,
    required this.alEntregar,
    this.alAprobar,
    this.alBorrarElPlan,
    this.cargarElPlan,
    this.conConsentimiento = const <String>{},
  });

  final Plan plan;
  final String versionMetodologia;
  final List<Nadador> nadadores;
  final List<String> yaAsignados;
  final Future<void> Function(Plan, List<String>) alEntregar;
  final Future<void> Function(Plan, Map<String, dynamic>)? alAprobar;
  final Future<void> Function(Plan)? alBorrarElPlan;

  /// Quiénes pueden recibir un plan (A7, su hallazgo 9).
  final Set<String> conConsentimiento;
  final Future<Plan?> Function(String id)? cargarElPlan;

  /// Pregunta antes, y dice que no hay vuelta.
  ///
  /// **Un borrado no se hace a un toque.** Es la única acción de esta pantalla
  /// que destruye algo, y el plan lleva sus sesiones dentro: un toque mal dado
  /// en una lista de veinte filas no puede deshacerse.
  ///
  /// ## Qué se pierde, dicho antes (FR-013 de la 023)
  ///
  /// Desde su hallazgo 5 se puede borrar **cualquier** plan, lo entregado
  /// incluido. Él lo decidió advertido de que puede dejar a una nadadora sin el
  /// plan que estaba siguiendo, y lo que hace honesta esa decisión es que la
  /// confirmación diga qué se lleva por delante: cuántas sesiones y si está
  /// entregado.
  ///
  /// «No se puede deshacer» ya estaba y se queda. Lo que faltaba era el
  /// tamaño: borrar un borrador de tres sesiones y borrar un mesociclo
  /// entregado de doce no son la misma pregunta, y hasta aquí se hacían con las
  /// mismas palabras.
  String _queSePierde(Plan plan) {
    // **El número solo si se sabe** (lo encontró el recorrido del 2026-12-15).
    //
    // La primera versión decía «y sus $n sesiones» siempre, y desde esta lista
    // el número era siempre cero: `listar()` lee el documento del plan y no su
    // subcolección de sesiones. Un plan entregado de doce sesiones se
    // anunciaba como «sus 0 sesiones».
    //
    // Es el mismo defecto que esta tanda lleva cerrando, cometido aquí mismo:
    // una frase que afirma algo que quien la escribe no sabe. Y era peor que
    // callar, porque un cero tranquiliza.
    //
    // **A3**: aquel arreglo era la mitad. Callar el número era honesto y
    // seguía siendo poco: borrar tres sesiones y borrar doce no son la misma
    // pregunta, que es justo lo que esta frase existe para decir. Desde A1 el
    // plan se puede leer entero por su identificador, así que ahora se lee
    // antes de preguntar y el número es el de verdad. La rama del cero se
    // queda para cuando la lectura no llegue: seguir sin saber es posible, y
    // entonces se calla igual que antes.
    final cuantas = plan.sesiones.length;
    final sesiones = switch (cuantas) {
      0 => 'con sus sesiones',
      1 => 'con su única sesión',
      _ => 'con sus $cuantas sesiones',
    };

    // Sin asteriscos: esto es un `Text`, no Markdown, y en el recorrido
    // salieron literales en pantalla.
    final entregado = switch (plan.estado) {
      EstadoPlan.publicado =>
        ' Está entregado: quien lo esté siguiendo se queda sin él.',
      EstadoPlan.aprobado => ' Está firmado, con su fecha y su metodología.',
      EstadoPlan.borrador => '',
    };

    return 'Se borra «${plan.nombre}» $sesiones.$entregado '
        'No se puede deshacer.';
  }

  Future<void> _preguntarYBorrar(BuildContext context) async {
    final borrar = alBorrarElPlan;
    if (borrar == null) return;

    // **Se lee el plan entero antes de preguntar** (A3). La fila tiene la
    // copia de la lista, que viene sin sesiones; el aviso necesita saber
    // cuántas se lleva por delante. Mismo camino que `_abrir`.
    //
    // Si la lectura falla se pregunta con lo que hay, y entonces la frase
    // calla el número en vez de inventarlo: perder el tamaño es peor que
    // perder el borrado.
    var completo = plan;
    final id = plan.id;
    if (id != null && cargarElPlan != null) {
      final leido = await cargarElPlan!(id);
      if (leido != null) completo = leido;
    }

    if (!context.mounted) return;

    final seguro = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        key: const Key('confirmar-borrar-plan'),
        title: const Text('¿Borrar este plan?'),
        content: Text(_queSePierde(completo)),
        actions: [
          TextButton(
            key: const Key('no-borrar-el-plan'),
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('Dejarlo'),
          ),
          TextButton(
            key: const Key('si-borrar-el-plan'),
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Borrarlo'),
          ),
        ],
      ),
    );

    if (seguro ?? false) await borrar(plan);
  }


  /// Abre el detalle del plan, **leído por su identificador**.
  ///
  /// Su hallazgo 8 del recorrido del 2026-12-16: el detalle de un plan
  /// aprobado decía «0 m» y «0 sesiones» de un plan que tenía doce.
  ///
  /// La causa, medida: `listar()` construye cada plan desde su documento y no
  /// lee la subcolección `sesiones` —Firestore no las trae con el padre—, así
  /// que **todos** los planes de esta lista llegan sin ellas. `obtener(id)` sí
  /// las lee, y es lo que la pantalla de la nadadora ya hacía.
  ///
  /// La lista se queda como está, a propósito: muestra veinte filas y no
  /// necesita ninguna sesión. Hacer que `listar()` las leyera sería una
  /// lectura más por fila para pintar algo que no se pinta.
  ///
  /// Si la lectura falla se abre con la copia de la lista: ver el plan sin sus
  /// sesiones es peor que verlo entero, pero es mejor que un toque que no hace
  /// nada.
  Future<void> _abrir(BuildContext context) async {
    final id = plan.id;
    var completo = plan;

    if (id != null && cargarElPlan != null) {
      final leido = await cargarElPlan!(id);
      if (leido != null) completo = leido;
    }

    if (!context.mounted) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PantallaPlan(
          plan: completo,
          versionMetodologia: versionMetodologia,
          nadadores: nadadores,
          yaAsignados: yaAsignados,
          conConsentimiento: conConsentimiento,
          alEntregar: (publicado, ids) => alEntregar(publicado, ids),
          alAprobar: alAprobar,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;

    return Tarjeta(
      key: Key('plan-${plan.id}'),
      alPulsar: () => _abrir(context),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(plan.nombre, style: textos.titleSmall),
                const SizedBox(height: Espaciado.minimo),
                // **Sin contar sesiones aquí.**
                //
                // `listar()` no las trae —una consulta en lugar de una por
                // plan—, así que el número sería siempre «0 sesiones». Un cero
                // que no significa nada es peor que no decir nada: se dice lo
                // que de la lista sí se sabe.
                Text(
                  [
                    plan.categoria.nombre,
                    if (plan.faseAtr != null) plan.faseAtr!.nombre,
                    if (yaAsignados.isNotEmpty)
                      '${yaAsignados.length} '
                          '${yaAsignados.length == 1 ? 'entrega' : 'entregas'}',
                  ].join(' · '),
                  style: textos.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: Espaciado.corto),
          EtiquetaDeEstado(estado: plan.estado),
          // **Solo donde el dominio lo permite.** Un borrador suyo y de nadie
          // más; un plan firmado, entregado o de un macrociclo no lleva el
          // control, en lugar de llevarlo apagado (H12).
          if (plan.sePuedeBorrar && alBorrarElPlan != null)
            IconButton(
              key: Key('borrar-plan-${plan.id}'),
              tooltip: 'Borrar este plan',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _preguntarYBorrar(context),
            ),
        ],
      ),
    );
  }
}
