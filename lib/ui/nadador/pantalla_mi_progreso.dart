/// Mi progreso: historial de sesiones y adherencia.
///
/// El entrenador eligió el alcance al aclarar la especificación: historial más
/// adherencia **como recuento**, sin gráficas (FR-005a, FR-005b).
///
/// **Funciona sin conexión**, como todo lo que el nadador lee (FR-005).
///
/// Lo que aquí no hay, y es deliberado: ningún número que mezcle lo programado
/// con lo percibido. La adherencia cuenta sesiones; el RPE se muestra al lado,
/// sesión por sesión. El principio VIII prohíbe combinarlos en un mismo
/// indicador.
///
/// **Y desde el hallazgo 9 de la PWA, cada fila del historial se abre.** La
/// fila enseña el objetivo, el día, los metros y el RPE; las series —lo que de
/// verdad nadó— están detrás, en `SesionEnLectura`. Antes no estaban en
/// ninguna parte accesible desde aquí: había que volver a `Ver Plan` y
/// buscarla, y con un mes de prueba, que no tiene macrociclo, ni eso.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/componentes/cifra_protagonista.dart';
import 'package:natacion_app/ui/componentes/ancho_de_lectura.dart';
import 'package:natacion_app/dominio/lectura/lectura.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:natacion_app/dominio/analisis/peticion_de_feedback.dart';
import 'package:natacion_app/dominio/calculo/progreso_nadador.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/macrociclo/puede_marcarse.dart';
import 'package:natacion_app/ui/componentes/estado_vacio.dart';
import 'package:natacion_app/ui/nadador/aviso_del_mes.dart';
import 'package:natacion_app/ui/nadador/aviso_sincronizacion.dart';
import 'package:natacion_app/ui/nadador/sesion_en_lectura.dart';
import 'package:natacion_app/ui/nadador/sin_plan_todavia.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:provider/provider.dart';

class PantallaMiProgreso extends StatelessWidget {
  const PantallaMiProgreso({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<EstadoNadador>();
    final progreso = estado.progreso;

    return Scaffold(
      appBar: AppBar(title: const Text('Mi progreso')),
      // **Los cuatro casos, y el compilador obliga a atenderlos todos.**
      //
      // Esto era `progreso == null ? elVacío : laLista`, y el nulo significaba
      // a la vez «todavía no ha llegado» y «no hay». La nadadora leía que no
      // tenía plan asignado durante los veinte segundos que tardaba en cargar
      // el que sí tiene (feature 011, D4).
      body: AnchoDeLectura(
        child: switch (progreso) {
          Cargando() => const Center(child: CircularProgressIndicator()),
          NoSePudo() => const Padding(
            padding: EdgeInsets.all(Espaciado.amplio),
            // **No dice que no haya**: dice que no se pudo mirar. Y no enseña
            // el motivo, que habla de red y de servidores (FR-008).
            child: EstadoVacio(
              icono: Icons.cloud_off_outlined,
              titulo: 'No se pudo cargar tu progreso',
              queHacer:
                  'Vuelve a entrar en un momento. Lo que anotaste sigue '
                  'guardado en el teléfono.',
            ),
          ),
          // **No hay plan, y por qué no lo hay son dos cosas** (feature 012).
          // La respuesta depende de si pertenece a alguna comunidad, y decidirlo
          // aquí dentro habría dejado la misma frase copiada en las tres
          // pantallas que la cargan.
          // **Y desde la feature 013, aquí también se le ofrece un mes.** La
          // decisión sigue siendo una y en el mismo sitio; lo que cambia es que
          // una de las cuatro respuestas ya no es un cartel, es la oferta.
          //
          // Desplazable, y no un `Padding`: el selector de las tres estructuras
          // no cabe en una pantalla de teléfono, y un `Column` que no cabe es un
          // desbordamiento con contenido que ella no puede ver.
          NoHay() => SingleChildScrollView(
            padding: const EdgeInsets.all(Espaciado.amplio),
            child: SinPlanTodavia(
              dondeEsta: estado.dondeEsta,
              terminadaEn: estado.pertenenciaTerminadaEn,
              ofrecerElMes: estado.sePuedeOfrecerElMes,
            ),
          ),
          Hay(valor: final progreso) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Lo que se le dice de su mes de prueba: se va a acabar, o ya se
              // acabó y esto puede hacer (FR-032). Calla el resto del mes.
              const AvisoDelMesDePrueba(),
              AvisoSincronizacion(estado: estado),
              const SizedBox(height: 8),
              _Adherencia(progreso: progreso),
              const SizedBox(height: 16),
              Text('Historial', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final entrada in progreso.historial)
                _Entrada(entrada: entrada, plan: progreso.plan),
              const SizedBox(height: 60),
            ],
          ),
        },
      ),
    );
  }
}

class _Adherencia extends StatelessWidget {
  const _Adherencia({required this.progreso});

  final ProgresoDelNadador progreso;

  @override
  Widget build(BuildContext context) {
    final delPlan = progreso.adherenciaDelPlan;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // **La cifra que es el sujeto de la pantalla** (016). Esto ya
            // tenía la forma —etiqueta encima, número grande, nota debajo— y
            // la traía escrita a mano con un `headlineMedium` de 28 que no
            // usaba ninguna otra pantalla. Era el sexto tamaño de letra de
            // `mi progreso`, la pantalla que peor medía del banco.
            CifraProtagonista(
              etiqueta: 'Sesiones completadas',
              cifra: delPlan.descripcion,
              alPie: 'en todo el plan',
            ),
            if (progreso.adherenciaPorSemana.isNotEmpty) ...[
              const Divider(height: 24),
              for (final microciclo in progreso.plan.microciclos)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(microciclo.nombre)),
                      Text(
                        progreso
                                .adherenciaPorSemana[microciclo.id]
                                ?.descripcion ??
                            '',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Entrada extends StatelessWidget {
  const _Entrada({required this.entrada, required this.plan});

  final SesionConRegistro entrada;

  /// El plan del que sale la sesión. Hace falta para que la pantalla de
  /// lectura pueda explicar cada parte: la fase y el componente acentuado son
  /// del plan y del microciclo, no de la sesión.
  final Plan plan;

  /// Lo que acentúa el microciclo de esta sesión, si se puede saber.
  String get _loQueAcentua {
    for (final microciclo in plan.microciclos) {
      if (microciclo.id == entrada.sesion.microcicloId) {
        return microciclo.nombre;
      }
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final registro = entrada.registro;
    final esquema = Theme.of(context).colorScheme;
    final fecha = entrada.sesion.fecha;
    final sesionId = entrada.sesion.id ?? '';

    return Card(
      child: ListTile(
        // **Se abre, y por eso se dice que se abre** (hallazgo 9 de la PWA).
        //
        // El historial enseñaba el objetivo, el día, los metros y el RPE, y
        // las series —lo que de verdad nadó— no se podían ver desde aquí. Con
        // un mes de prueba, que no tiene macrociclo, no había ningún otro
        // sitio donde leer una sesión pasada.
        //
        // La flecha no es decoración: una fila que se abre sin decirlo es una
        // fila que nadie toca.
        key: Key('abrir-sesion-$sesionId'),
        onTap: () => SesionEnLectura.abrir(
          context,
          sesion: entrada.sesion,
          registro: registro,
          // La fase y lo que la semana acentúa son del plan, y hacen falta
          // para que cada parte pueda explicarse (hallazgo 5).
          fase: plan.faseAtr,
          componenteAcentuado: _loQueAcentua,
        ),
        trailing: const Icon(Icons.chevron_right),
        leading: Icon(
          entrada.realizada
              ? Icons.check_circle_outline
              : entrada.tieneRespuesta
              ? Icons.cancel_outlined
              : Icons.radio_button_unchecked,
          color: entrada.realizada ? esquema.primary : esquema.outline,
        ),
        title: Text(entrada.sesion.objetivoTecnico),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [
                if (fecha != null)
                  '${fecha.day.toString().padLeft(2, '0')}/'
                      '${fecha.month.toString().padLeft(2, '0')}',
                // Carga externa y carga interna, una al lado de la otra pero
                // **nunca combinadas en un mismo número** (principio VIII).
                '${entrada.sesion.metros} m',
                if (registro?.rpePercibido != null)
                  'RPE ${registro!.rpePercibido}',
              ].join(' · '),
            ),
            if (registro != null && registro.observaciones.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  registro.observaciones,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (entrada.tieneMolestia)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.healing_outlined,
                      size: 16,
                      color: context.colores.cuidado,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        registro!.molestia!.descripcion,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.colores.cuidado,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            _Feedback(sesion: entrada.sesion, sesionId: sesionId),
          ],
        ),
        isThreeLine: registro != null,
      ),
    );
  }
}

/// Pedirle a su entrenador que mire esta sesión, y saber si la vio.
///
/// **Solo de una sesión que ya pasó**, y cuando no se puede el control no se
/// ofrece en absoluto: no se ofrece deshabilitado. La feature 007 lo prohibió
/// —un control que no lleva a ninguna parte es un señuelo (H12)— y aquí el
/// motivo es más concreto todavía: preguntar «¿cómo me salió?» de una sesión
/// que no ha ocurrido no es una operación que falle, es una frase sin sentido.
///
/// El cerrojo de verdad vive en `EstadoNadador.pedirFeedback`, donde se
/// construye la petición. Esto es la pantalla no ofreciendo lo que el dominio
/// va a rechazar.
///
/// **No hay respuesta escrita** (aclaración Q2). Lo que ella puede saber es si
/// él la vio; lo que él le diga, lo dice en la piscina. Un canal de mensajes
/// prometido es un canal que alguien tiene que atender, y nadie va a atenderlo
/// a las once de la noche.
class _Feedback extends StatefulWidget {
  const _Feedback({required this.sesion, required this.sesionId});

  final Sesion sesion;
  final String sesionId;

  @override
  State<_Feedback> createState() => _FeedbackState();
}

class _FeedbackState extends State<_Feedback> {
  SePudoPedir? _loQuePaso;

  Future<void> _preguntar(EstadoNadador estado) async {
    final pregunta = await showDialog<String>(
      context: context,
      builder: (_) => const _DialogoDeLaPregunta(),
    );

    if (pregunta == null || !mounted) return;

    final resultado = await estado.pedirFeedback(
      sesion: widget.sesion,
      pregunta: pregunta,
    );

    if (!mounted) return;
    setState(() => _loQuePaso = resultado);
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<EstadoNadador>();
    final peticion = estado.peticionDe(widget.sesionId);
    final texto = Theme.of(context).textTheme;
    final paso = _loQuePaso;

    // Sin repositorio no hay dónde guardarla, y sin día cumplido no hay nada
    // que preguntar.
    //
    // **Y si ya la vio, tampoco se ofrece cambiarla.** La regla del servidor
    // lo dejaría —el documento es suyo—, pero cambiarle la pregunta a alguien
    // que ya la leyó no es editar: es dejarle respondida otra cosa.
    final puedePreguntar =
        estado.puedePedirFeedback &&
        puedeMarcarse(sesion: widget.sesion, hoy: estado.ahora).si &&
        !(peticion?.laVio ?? false);

    if (peticion == null && !puedePreguntar) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: Espaciado.corto),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ya preguntó: su pregunta, y si él la vio.
          if (peticion != null) ...[
            Text(peticion.pregunta, style: texto.bodySmall),
            const SizedBox(height: Espaciado.minimo),
            if (peticion.laVio)
              Row(
                children: [
                  Icon(
                    Icons.visibility_outlined,
                    size: Espaciado.iconoEnLinea,
                    color: context.colores.exito,
                  ),
                  const SizedBox(width: Espaciado.minimo),
                  Flexible(
                    child: Text(
                      key: Key('ya-la-vio-${widget.sesionId}'),
                      'Tu entrenador la vio',
                      style: texto.bodySmall?.copyWith(
                        color: context.colores.exito,
                      ),
                    ),
                  ),
                ],
              )
            else
              Text(
                key: Key('esperando-que-la-vea-${widget.sesionId}'),
                'Tu entrenador todavía no la ha visto',
                style: texto.bodySmall,
              ),
          ],

          if (puedePreguntar)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: Key('pedir-feedback-${widget.sesionId}'),
                onPressed: () => _preguntar(estado),
                icon: const Icon(Icons.help_outline),
                label: Text(
                  peticion == null
                      ? 'Preguntarle a mi entrenador'
                      : 'Cambiar mi pregunta',
                ),
              ),
            ),

          // **Guardada, que no es enviada.** Es lo que la garantía G1 compra:
          // su pregunta está a salvo en el teléfono y sube cuando haya señal.
          if (paso is SePidio)
            Text(
              key: const Key('pregunta-guardada'),
              'Guardada. Se la mandaremos cuando tengas internet.',
              style: texto.bodySmall?.copyWith(color: context.colores.exito),
            )
          else if (paso != null)
            Text(
              key: const Key('no-se-pudo-preguntar'),
              paso.comoSeLeExplica,
              style: texto.bodySmall?.copyWith(color: context.colores.cuidado),
            ),
        ],
      ),
    );
  }
}

/// Donde escribe la pregunta. Un campo y nada más.
class _DialogoDeLaPregunta extends StatefulWidget {
  const _DialogoDeLaPregunta();

  @override
  State<_DialogoDeLaPregunta> createState() => _DialogoDeLaPreguntaState();
}

class _DialogoDeLaPreguntaState extends State<_DialogoDeLaPregunta> {
  final _controlador = TextEditingController();

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Preguntarle a mi entrenador'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Él la verá junto a esta sesión. Te contesta en la piscina: aquí '
            'solo verás que la leyó.',
          ),
          const SizedBox(height: Espaciado.normal),
          TextField(
            key: const Key('campo-de-la-pregunta'),
            controller: _controlador,
            autofocus: true,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Tu pregunta',
              hintText: '¿El viraje del tercer 50 lo hice bien?',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('dejarlo'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Dejarlo'),
        ),
        FilledButton(
          key: const Key('mandar-la-pregunta'),
          onPressed: () => Navigator.of(context).pop(_controlador.text),
          child: const Text('Mandarla'),
        ),
      ],
    );
  }
}
