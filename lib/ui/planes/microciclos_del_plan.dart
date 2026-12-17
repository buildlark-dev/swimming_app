/// Los microciclos de un plan, con sus sesiones, que se pueden abrir.
///
/// **Vive en su propio archivo porque lo leen dos pantallas.** La del plan y
/// la cola de peticiones enseñaban las dos un plan antes de que él lo firmara
/// o lo contestara, y la cola enseñaba menos. Su propio comentario ya decía la
/// regla —«si aquí se enseñara una versión reducida, aprobar desde la cola
/// sería aprobar con menos información que aprobar desde el editor»— y esa
/// regla se había aplicado a la tabla de auditoría y nunca al contenido del
/// plan, que es el hallazgo 5 de su recorrido del 2026-12-16.
///
/// Copiarlo habría dejado dos sitios donde el plan puede empezar a leerse
/// distinto, que es el defecto que este proyecto lleva doce veces cerrando.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/ui/nadador/sesion_en_lectura.dart';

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
class MicrociclosDelPlan extends StatelessWidget {
  const MicrociclosDelPlan({
    super.key,
    required this.plan,
    required this.alAbrirUnaSesion,
  });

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
