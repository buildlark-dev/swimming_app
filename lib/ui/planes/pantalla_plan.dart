/// Pantalla de plan: cabecera, microciclos, distribución y auditoría.
///
/// Es donde el entrenador ve lo que no se aprecia en una sesión aislada, y
/// desde donde aprueba.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/componentes/ancho_de_lectura.dart';
import 'package:natacion_app/ui/componentes/aviso.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:natacion_app/dominio/auditoria/auditoria.dart';
import 'package:natacion_app/dominio/entidades/ciclo_vida_plan.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/ui/nadador/sesion_en_lectura.dart';
import 'package:natacion_app/dominio/metodologia/validacion_fase.dart';
import 'package:natacion_app/ui/componentes/etiqueta_de_estado.dart';
import 'package:natacion_app/ui/planes/dialogo_aprobacion.dart';
import 'package:natacion_app/ui/planes/panel_distribucion.dart';
import 'package:natacion_app/ui/planes/tabla_auditoria.dart';

class PantallaPlan extends StatefulWidget {
  const PantallaPlan({
    super.key,
    required this.plan,
    required this.versionMetodologia,
    this.nadadores = const [],
    this.conConsentimiento = const <String>{},
    this.yaAsignados = const <String>[],
    this.alEntregar,
    this.alAprobar,
  });

  final Plan plan;
  final String versionMetodologia;

  /// Perfiles a los que se puede asignar el plan.
  final List<Nadador> nadadores;

  /// Quiénes tienen consentimiento vigente y por tanto pueden recibir un plan
  /// (FR-013: el consentimiento es puerta de publicación).
  ///
  /// Vacío por omisión: **no se publica a nadie mientras no conste que puede**.
  /// Si el valor por omisión fuera «todos», olvidar pasarlo abriría la puerta
  /// en silencio, que es la peor forma de equivocarse en esto.
  final Set<String> conConsentimiento;

  /// A quiénes ya se les entregó este plan, para que la pantalla los muestre
  /// marcados. Viene de las asignaciones, que desde la feature 004 son
  /// documentos propios y no una lista dentro del plan.
  final List<String> yaAsignados;

  /// Qué hacer con el plan publicado y con a quiénes se entrega.
  ///
  /// Es el puente que faltaba: sin él, lo aprobado se quedaba en la pantalla
  /// del entrenador y el nadador nunca recibía nada (tarea T006).
  ///
  /// Recibe las dos cosas por separado porque son dos escrituras: el plan
  /// cambia de estado, y cada entrega es una asignación que pasa por la puerta
  /// de consentimiento de ese nadador.
  final void Function(Plan publicado, List<String> nadadoresIds)? alEntregar;

  /// Qué hacer con el plan **ya firmado**.
  ///
  /// ## El hallazgo 6 de su recorrido del 2026-12-15
  ///
  /// Hasta aquí esta pantalla aprobaba en memoria: cambiaba `_plan`, sacaba un
  /// mensaje diciendo que el plan quedaba «bloqueado contra edición», y **no
  /// escribía nada**. El entrenador volvía al día siguiente y el plan seguía
  /// en borrador. Sus palabras: «Los planes aprobados actualmente no están
  /// cambiando el estado, siguen en "borrador"».
  ///
  /// Aprobó desde «Ver Planes» y desde el «Generador», y las dos rutas
  /// construyen esta misma pantalla —`hub.dart` y `planes_del_entrenador.dart`
  /// la montaban con `alEntregar` y sin nada para aprobar—. La cola del
  /// entrenador sí persiste, y por eso el recorrido de la feature 018 no lo
  /// cazó: aquel aprobaba desde la cola.
  ///
  /// **Lo peor no era que fallara, sino que dijera lo contrario.** Un fallo
  /// silencioso se descubre; un mensaje que afirma lo que no pasó se cree.
  ///
  /// Recibe las dos cosas que la feature 001 guarda juntas: el plan firmado y
  /// la instantánea de qué criterios cumplía el día de la firma.
  final Future<void> Function(Plan firmado, Map<String, dynamic> auditoria)?
  alAprobar;

  @override
  State<PantallaPlan> createState() => _PantallaPlanState();
}

class _PantallaPlanState extends State<PantallaPlan> {
  late Plan _plan = widget.plan;

  final Auditoria _auditoria = Auditoria();

  late final CicloVidaPlan _ciclo = CicloVidaPlan(
    auditoria: _auditoria,
    versionMetodologia: widget.versionMetodologia,
  );

  /// Hay una firma en camino.
  ///
  /// **Segunda mitad de A4** (su hallazgo 6). Arreglado el identificador, dos
  /// toques ya no crean dos planes, pero sí dos firmas sobre el mismo: medido,
  /// `escrituras=2`. El botón sigue vivo mientras la escritura va en camino, y
  /// en su teléfono eso son segundos. Contra Firestore la segunda llega a un
  /// plan ya inmutable y la regla la rechaza, así que vería un error **después**
  /// de que la pantalla le dijera que todo fue bien.
  bool _firmando = false;

  /// Si ha abierto alguna sesión de este plan.
  ///
  /// **No apaga la firma, y eso es el FR-009 entero.** Firmar sin haber
  /// mirado sigue siendo posible: la decisión es suya y el principio IV se
  /// la reserva. Lo que no puede pasar es que la pantalla se lo calle, que
  /// es exactamente lo que pasó el 2026-12-16 —firmó un macrociclo y lo
  /// entregó sin haber visto una sola sesión—.
  bool _haVistoUnaSesion = false;

  Future<void> _aprobar() async {
    // Un segundo toque mientras la primera firma va en camino no abre otro
    // diálogo. No es cosmético: es lo que impide la segunda escritura.
    if (_firmando) return;
    final justificaciones = await showDialog<List<Justificacion>>(
      context: context,
      builder: (_) => DialogoAprobacion(plan: _plan, auditoria: _auditoria),
    );
    if (justificaciones == null) return;

    final conJustificaciones = _plan.copiarCon(
      justificaciones: justificaciones,
    );
    final resultado = _ciclo.aprobar(conJustificaciones);

    if (!mounted) return;

    switch (resultado) {
      case TransicionHecha(:final plan):
        // **Primero se guarda, y solo después se dice.** El orden es el
        // hallazgo 6: antes se decía y no se guardaba, y el mensaje afirmaba
        // algo que no había pasado.
        final revisado = _auditoria.evaluar(plan);
        setState(() => _firmando = true);
        try {
          await widget.alAprobar?.call(plan, <String, dynamic>{
            'cumpleTodo': revisado.apruebaSinBloqueos,
            'criterios': {
              for (final criterio in revisado.criterios)
                criterio.id: criterio.cumple,
            },
          });
        } catch (problema) {
          // El cerrojo se baja también cuando falla: si no, un fallo de red
          // dejaría el botón apagado para siempre y él no podría reintentar.
          if (mounted) setState(() => _firmando = false);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('No se pudo guardar la firma: $problema')),
          );
          return;
        }

        if (!mounted) return;
        setState(() {
          _plan = plan;
          _firmando = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Plan aprobado bajo la metodología '
              '${plan.versionMetodologia}. Queda bloqueado contra edición.',
            ),
          ),
        );
      case TransicionRechazada(:final impedimentos):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(impedimentos.first.toString())));
    }
  }

  /// Publica el plan y se lo asigna a los nadadores que el entrenador elija.
  ///
  /// Las dos cosas van juntas a propósito: un plan publicado que no es de nadie
  /// no se lo encuentra nadie, y asignar sin publicar no lo haría visible. La
  /// firma del entrenador es este paso, no el anterior.
  Future<void> _entregar() async {
    final elegidos = await showDialog<List<String>>(
      context: context,
      builder: (_) => _DialogoEntrega(
        nadadores: widget.nadadores,
        yaAsignados: widget.yaAsignados,
        conConsentimiento: widget.conConsentimiento,
      ),
    );
    if (elegidos == null) return;

    // Segunda comprobación, por si alguien llegó aquí con un identificador que
    // la pantalla no ofreció. No sustituye a la del servidor: la acompaña.
    final sinPermiso = elegidos
        .where((id) => !widget.conConsentimiento.contains(id))
        .toList();
    if (sinPermiso.isNotEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${sinPermiso.length} nadador'
            '${sinPermiso.length == 1 ? '' : 'es'} sin consentimiento del '
            'acudiente. Pídelo antes de entregarle el plan.',
          ),
        ),
      );
      return;
    }

    // Publicar y asignar son **dos escrituras distintas**, y tienen que serlo:
    // el plan cambia de estado y nada más, y cada entrega es un documento
    // propio que pasa por la puerta de consentimiento de ese nadador.
    final resultado = _ciclo.publicar(_plan, para: elegidos);

    if (!mounted) return;

    switch (resultado) {
      case TransicionHecha(:final plan):
        setState(() => _plan = plan);
        widget.alEntregar?.call(plan, elegidos);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            // Ya no hay rama para «todavía no es de nadie»: entregar sin
            // nadie dejó de ser posible (su hallazgo 5).
            content: Text(
              'Entregado a ${elegidos.length} nadador'
              '${elegidos.length == 1 ? '' : 'es'}. Ya lo ven en su app.',
            ),
          ),
        );
      case TransicionRechazada(:final impedimentos):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(impedimentos.first.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final resultado = _auditoria.evaluar(_plan);
    final fase = const ValidacionFase().admiteFase(_plan);
    final duracion = const ValidacionFase().duracionDelBloque(_plan);
    final alternancia = const ReglaAlternanciaTecnificacion().comprobar(_plan);

    return Scaffold(
      key: const Key('pantalla-plan'),
      appBar: AppBar(
        title: Text(_plan.nombre),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            // Con su color y su icono, no un `Chip` gris igual para los tres.
            // Aprobar no es entregar, y la barra de arriba es donde el
            // entrenador mira para saber en qué punto está.
            child: Center(child: EtiquetaDeEstado(estado: _plan.estado)),
          ),
        ],
      ),
      floatingActionButton: switch (_plan.estado) {
        EstadoPlan.borrador => FloatingActionButton.extended(
          // **Etiqueta propia, o choca con el botón del HUB.** Dos
          // `FloatingActionButton` sin `heroTag` comparten la etiqueta por
          // defecto, y durante la transición los dos viven en el árbol a la
          // vez. Estuvo latente hasta el 2026-12-16 porque ninguna prueba
          // había abierto esta pantalla desde la lista.
          heroTag: 'aprobar-el-plan',
          // Apagado mientras la firma va en camino, y diciéndolo: un botón que
          // deja de responder sin explicar por qué se vuelve a pulsar.
          onPressed: _firmando ? null : _aprobar,
          icon: _firmando
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.verified_outlined),
          label: Text(_firmando ? 'Firmando…' : 'Aprobar'),
        ),
        // Un plan aprobado todavía no es de nadie. Publicarlo y asignarlo es lo
        // que lo convierte en el entrenamiento de alguien.
        EstadoPlan.aprobado => FloatingActionButton.extended(
          heroTag: 'entregar-el-plan',
          onPressed: _entregar,
          icon: const Icon(Icons.send_outlined),
          label: const Text('Entregar al nadador'),
        ),
        EstadoPlan.publicado => null,
      },
      body: AnchoDeLectura(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Cabecera(plan: _plan),
            if (!fase.valida) _Advertencia(texto: fase.motivo),
            if (!alternancia.valida) _Advertencia(texto: alternancia.motivo),
            // La duración de bloque avisa en tono neutro, no en rojo: los rangos
            // de Issurin son de otros deportes y la literatura de natación usa
            // fases más largas.
            if (!duracion.valida) _Aviso(texto: duracion.motivo),
            const SizedBox(height: 12),
            PanelDistribucion(plan: _plan),
            const SizedBox(height: 12),
            if (!_haVistoUnaSesion && _plan.sesiones.isNotEmpty) ...[
              Aviso(
                key: const Key('no-ha-visto-las-sesiones'),
                tono: TonoDeAviso.cuidado,
                icono: Icons.visibility_off_outlined,
                mensaje:
                    'No ha abierto ninguna sesión de este plan. Puede '
                    'firmarlo igual, pero estaría firmando lo que no ha '
                    'leído.',
              ),
              const SizedBox(height: 12),
            ],
            _Microciclos(
              plan: _plan,
              alAbrirUnaSesion: (_) {
                if (_haVistoUnaSesion) return;
                setState(() => _haVistoUnaSesion = true);
              },
            ),
            const SizedBox(height: 12),
            TablaAuditoria(resultado: resultado),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.plan});

  final Plan plan;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 24,
          runSpacing: 8,
          children: [
            _Dato(etiqueta: 'Categoría', valor: plan.categoria.nombre),
            _Dato(
              etiqueta: 'Estilo objetivo',
              valor: plan.estiloObjetivo.nombre,
            ),
            if (plan.pruebaObjetivo.isNotEmpty)
              _Dato(etiqueta: 'Prueba', valor: plan.pruebaObjetivo),
            _Dato(etiqueta: 'Piscina', valor: '${plan.longitudPiscina} m'),
            if (plan.faseAtr != null)
              _Dato(etiqueta: 'Fase ATR', valor: plan.faseAtr!.nombre),
            _Dato(etiqueta: 'Sesiones', valor: '${plan.sesiones.length}'),
            // El entrenador debe saber si lo que va a firmar lo escribió él o
            // lo compuso la app (principio IV).
            _Dato(etiqueta: 'Origen', valor: plan.origen.nombre),
            if (plan.versionMetodologia != null)
              _Dato(
                etiqueta: 'Metodología',
                valor: 'v${plan.versionMetodologia}',
              ),
          ],
        ),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(etiqueta, style: Theme.of(context).textTheme.labelSmall),
        Text(valor, style: Theme.of(context).textTheme.bodyLarge),
      ],
    );
  }
}

/// Los microciclos del plan, y **sus sesiones, que se pueden abrir**.
///
/// **Hallazgo 11 del recorrido del 2026-12-16.** Antes esto decía «N
/// sesiones» por microciclo y ahí se acababa: la cuenta era una promesa que
/// la pantalla no dejaba comprobar, y él firmó un macrociclo entero sin
/// haber visto una sola sesión.
///
/// Las sesiones salen de [Plan.sesionesDe], que es la regla única de
/// microciclo a sesión. Filtrar `plan.sesiones` aquí a mano habría dejado
/// dos respuestas a la misma pregunta.
class _Microciclos extends StatelessWidget {
  const _Microciclos({required this.plan, required this.alAbrirUnaSesion});

  final Plan plan;

  /// Qué hacer cuando él abre una. La pantalla lo necesita saber para el
  /// aviso del FR-009, así que la decisión no vive aquí.
  final void Function(Sesion sesion) alAbrirUnaSesion;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Microciclos', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            if (plan.microciclos.isEmpty)
              const Text('El plan no tiene microciclos'),
            for (final microciclo in plan.microciclos) ...[
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  microciclo.nombraElObjetivoReal
                      ? Icons.label_outline
                      : Icons.warning_amber_outlined,
                ),
                title: Text(microciclo.nombre),
                subtitle: Text(
                  microciclo.objetivo.isEmpty
                      ? 'Sin objetivo declarado'
                      : microciclo.objetivo,
                ),
                trailing: Text(
                  '${plan.sesionesDe(microciclo.id).length} sesiones',
                ),
              ),
              if (plan.sesionesDe(microciclo.id).isEmpty)
                Padding(
                  key: Key('microciclo-sin-sesiones-${microciclo.id}'),
                  padding: const EdgeInsets.only(left: 56, bottom: 8),
                  child: Text(
                    'Este microciclo no tiene sesiones',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              for (var k = 0; k < plan.sesionesDe(microciclo.id).length; k++)
                _UnaSesionDelMicrociclo(
                  clave: Key('sesion-de-microciclo-${microciclo.id}-$k'),
                  sesion: plan.sesionesDe(microciclo.id)[k],
                  fase: plan.faseAtr,
                  alAbrir: alAbrirUnaSesion,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Una sesión dentro de su microciclo, que se abre al tocarla.
class _UnaSesionDelMicrociclo extends StatelessWidget {
  const _UnaSesionDelMicrociclo({
    required this.clave,
    required this.sesion,
    required this.fase,
    required this.alAbrir,
  });

  final Key clave;
  final Sesion sesion;
  final FaseAtr? fase;
  final void Function(Sesion sesion) alAbrir;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 40),
    child: ListTile(
      key: clave,
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.pool_outlined),
      title: Text(
        sesion.objetivoTecnico.isEmpty
            ? 'Sesión sin objetivo declarado'
            : sesion.objetivoTecnico,
      ),
      subtitle: Text('${sesion.metros} m'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        alAbrir(sesion);
        SesionEnLectura.abrirSuperpuesta(context, sesion: sesion, fase: fase);
      },
    ),
  );
}

class _Advertencia extends StatelessWidget {
  const _Advertencia({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    // **Cuidado, no error.** Lo que la auditoría señala es algo que el
    // entrenador tiene que mirar antes de aprobar, y que puede justificar: ese
    // es justamente el mecanismo de las justificaciones. Decirle que está roto
    // sería la app opinando sobre su criterio (principio IV).
    return Aviso(
      tono: TonoDeAviso.cuidado,
      icono: Icons.report_problem_outlined,
      mensaje: texto,
    );
  }
}

/// Aviso en tono neutro, para lo que no es un incumplimiento.
///
/// Se distingue de `_Advertencia`, que va en rojo: un bloque más largo que el
/// rango de Issurin no es un error del plan, porque la literatura de natación
/// usa fases más largas y el macrociclo del entrenador coincide con ella.
class _Aviso extends StatelessWidget {
  const _Aviso({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;

    return Card(
      color: esquema.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: esquema.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                texto,
                style: TextStyle(color: esquema.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A quién se le entrega el plan.
///
/// Permite entregar a nadie —publicar sin asignar— porque es un estado
/// legítimo: un plan publicado que todavía no es de nadie. Lo que no hace es
/// esconder esa consecuencia: el aviso lo dice.
class _DialogoEntrega extends StatefulWidget {
  const _DialogoEntrega({
    required this.nadadores,
    required this.yaAsignados,
    required this.conConsentimiento,
  });

  final List<Nadador> nadadores;
  final List<String> yaAsignados;

  /// Quiénes pueden recibir un plan. Sin consentimiento vigente no se le
  /// publica un plan a alguien (FR-013), y el servidor lo deniega igual.
  final Set<String> conConsentimiento;

  @override
  State<_DialogoEntrega> createState() => _DialogoEntregaState();
}

class _DialogoEntregaState extends State<_DialogoEntrega> {
  late final Set<String> _elegidos = widget.yaAsignados.toSet();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Entregar el plan'),
      content: SizedBox(
        width: 400,
        child: widget.nadadores.isEmpty
            ? const Text(
                'Todavía no hay perfiles de nadador. Crea uno en la pestaña '
                'Nadadores y vuelve aquí.',
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Al publicarlo queda bloqueado contra edición. Quien lo '
                    'reciba lo verá en su app, también sin conexión.',
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final nadador in widget.nadadores)
                          Builder(
                            builder: (context) {
                              // La puerta de publicación, vista desde la
                              // pantalla. Quien la hace cumplir es el
                              // servidor; esto evita ofrecer una casilla que
                              // va a rebotar, y dice **qué falta** en lugar de
                              // dejar un error genérico después.
                              final puede = widget.conConsentimiento.contains(
                                nadador.id,
                              );

                              return CheckboxListTile(
                                value: puede && _elegidos.contains(nadador.id),
                                enabled: puede,
                                title: Text(nadador.nombre),
                                subtitle: Text(
                                  puede
                                      ? (nadador.categoria?.nombre ??
                                            'Sin categoría')
                                      // **Qué falta, no «no puedes»** (A7).
                                      // Sin fecha de nacimiento la regla de
                                      // edad contesta «menor» por su tercer
                                      // caso, y decirle que pida el
                                      // consentimiento de un acudiente que
                                      // quizá no exista lo manda a buscar lo
                                      // que no le falta. Lo que le falta es un
                                      // dato de la ficha, y se dice así.
                                      : nadador.fechaNacimiento == null
                                      ? 'Falta su fecha de nacimiento. Ponla '
                                            'en su ficha, en la pestaña '
                                            'Nadadores, y podrás entregarle '
                                            'el plan.'
                                      : 'Sin consentimiento del acudiente: '
                                            'pídelo antes de entregarle un plan',
                                ),
                                onChanged: !puede
                                    ? null
                                    : (marcado) => setState(() {
                                        final id = nadador.id;
                                        if (id == null) return;
                                        if (marcado ?? false) {
                                          _elegidos.add(id);
                                        } else {
                                          _elegidos.remove(id);
                                        }
                                      }),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_elegidos.toList()),
          child: const Text('Publicar y entregar'),
        ),
      ],
    );
  }
}
