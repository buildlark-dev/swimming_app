/// Lo que el nadador ve al abrir la app.
///
/// Su sesión del día, con los objetivos y las tres partes, y debajo el sitio
/// donde responder. Funciona **sin señal**: todo lo que pinta sale de lo que ya
/// está en el dispositivo (FR-005).
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/calculo/sesion_del_dia.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/lectura/lectura.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/ui/componentes/ancho_de_lectura.dart';
import 'package:natacion_app/ui/componentes/estado_vacio.dart';
import 'package:natacion_app/ui/presencial/calendario_de_citas.dart';
import 'package:natacion_app/ui/encuentro/reservar_un_encuentro.dart';
import 'package:natacion_app/ui/nadador/aviso_del_mes.dart';
import 'package:natacion_app/ui/nadador/aviso_sincronizacion.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/nadador/formulario_registro.dart';
import 'package:natacion_app/ui/nadador/marca_del_mes.dart';
import 'package:natacion_app/ui/nadador/sesion_en_lectura.dart';
import 'package:natacion_app/ui/nadador/sin_plan_todavia.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:natacion_app/ui/video/mandar_un_video.dart';
import 'package:provider/provider.dart';

class PantallaSesionDelDia extends StatelessWidget {
  const PantallaSesionDelDia({super.key, this.selector});

  /// Quién está usando la app como nadador.
  ///
  /// Se inyecta en lugar de construirse aquí para que esta pantalla no sepa de
  /// dónde salen los perfiles. Nulo en las pruebas, que abren el estado
  /// directamente.
  final Widget? selector;

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<EstadoNadador>();

    return Scaffold(
      // «Al día hasta el 20/10 a las 07:00» **no cabe en la barra**.
      //
      // Con la letra del sistema al 200% se salía 279 píxeles por la derecha, y
      // quien agranda la letra es precisamente quien necesita leer eso. Baja al
      // cuerpo, junto al aviso de sincronización, que es de lo que habla.
      appBar: AppBar(title: const Text('Mi entrenamiento')),
      body: AnchoDeLectura(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (selector != null) ...[selector!, const SizedBox(height: 12)],
            // FR-032, y aquí es donde más vale: es la pantalla a la que viene
            // a ver qué le toca hoy, así que es donde se entera de que mañana
            // ya no le toca nada.
            const AvisoDelMesDePrueba(),
            // Lo que entrena dice lo que es, también a mitad de mes, que es
            // cuando el aviso de arriba se calla a propósito (FR-003).
            const MarcaDelMesDePrueba(),
            AvisoSincronizacion(estado: estado),
            // **Mandar un vídeo de lo que nadó.**
            //
            // Está aquí, en la pantalla de su sesión, por lo mismo que el
            // vídeo del entrenador está junto a la sesión y no en una pantalla
            // aparte (FR-017): un vídeo de una sesión se entiende al lado de
            // la sesión.
            //
            // Y nulo significa que no se pinta. Un control apagado como
            // señuelo está prohibido desde la 007 (H12), y aquí invitaría a
            // elegir un archivo que no se va a poder subir.
            // **El encuentro virtual (021)**, la mitad en vivo de Premium.
            // `encuentrosAlMes` llevaba desde la 020 vendiendose y
            // ensenandose, con nada que lo entregara.
            if (estado.alReservarElEncuentro != null) ...[
              const SizedBox(height: Espaciado.corto),
              ReservarUnEncuentro(
                plazas: estado.plazasDeEncuentro,
                miReserva: estado.miEncuentro,
                negativa: estado.porQueNoPuedeReservar,
                alReservar: estado.alReservarElEncuentro,
                alSoltar: estado.alSoltarLaPlaza,
              ),
            ],
            // **La sesion presencial (022).** Es una COMPRA, no una prestacion
            // del nivel: no se acumula ni se agota, y sobrevive a una
            // suscripcion vencida.
            if (estado.alPedirLaHora != null) ...[
              const SizedBox(height: Espaciado.corto),
              CalendarioDeCitas(
                horas: estado.horasAbiertas,
                ahora: estado.ahora,
                alPedirLaHora: estado.alPedirLaHora!,
                miCita: estado.miCita,
                alTrasladarLaCita: estado.alTrasladarLaCita,
                noSePudoLeer: estado.noSePudoLeerLasHoras,
                miCuentaId: estado.miCuentaId,
                // **La MISMA fuente que lee el aviso donde ella entra**
                // (FR-011). Un recorrido de fuente cuenta los lectores y falla
                // si aparece un segundo.
                horaConPagoEnCamino: estado.horaConPagoEnCamino,
                horaQueSePerdio: estado.horaQueSePerdio,
                horaQueOtraPersonaTomo: estado.horaQueOtraPersonaTomo,
                alEscogerOtroHorario: estado.alEscogerOtroHorario,
                alPedirLaDevolucion: estado.alPedirLaDevolucion,
                devolucionPedida: estado.devolucionPedida,
              ),
            ],
            if (estado.mandarUnVideo != null) ...[
              const SizedBox(height: 12),
              MandarUnVideo(
                alMandar: estado.mandarUnVideo!,
                alRecuperarLoPerdido: estado.recuperarElVideoPerdido,
              ),
            ],
            const SizedBox(height: Espaciado.minimo),
            UltimaSincronizacion(estado: estado),
            const SizedBox(height: 8),
            _Hoy(estado: estado),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

class _Hoy extends StatelessWidget {
  const _Hoy({required this.estado});

  final EstadoNadador estado;

  @override
  Widget build(BuildContext context) {
    // **La misma frase vivía aquí y en `Mi progreso`**, y las dos la sacaban
    // de un `plan == null` que significaba dos cosas. Arreglar una y dejar la
    // otra es dejársela al siguiente recorrido (feature 011, D4).
    switch (estado.progreso) {
      case Cargando():
        return const Center(child: CircularProgressIndicator());
      case NoSePudo():
        return const EstadoVacio(
          icono: Icons.cloud_off_outlined,
          titulo: 'No se pudo cargar tu plan',
          queHacer:
              'Vuelve a entrar en un momento. Lo que anotaste sigue '
              'guardado en el teléfono.',
        );
      case NoHay():
        // La misma decisión que en `Mi progreso`, tomada en el mismo sitio
        // (feature 012). Aquí hay menos espacio, así que el apoyo va corto;
        // el titular es el mismo en las tres pantallas.
        return SingleChildScrollView(
          child: SinPlanTodavia(
            dondeEsta: estado.dondeEsta,
            terminadaEn: estado.pertenenciaTerminadaEn,
            corta: true,
            ofrecerElMes: estado.sePuedeOfrecerElMes,
          ),
        );
      case Hay():
        break;
    }

    return switch (estado.hoy) {
      SesionDeHoy(:final sesion) => _Sesion(sesion: sesion, estado: estado),
      SinSesionHoy(:final siguiente, :final cuando) => EstadoVacio(
        icono: Icons.event_available_outlined,
        titulo: 'Hoy descansas',
        queHacer:
            'Tu próxima sesión es el '
            '${cuando.day.toString().padLeft(2, '0')}/'
            '${cuando.month.toString().padLeft(2, '0')}: '
            '${siguiente.objetivoTecnico}',
      ),
      SinSesionesPorDelante() => const EstadoVacio(
        icono: Icons.flag_outlined,
        titulo: 'No quedan sesiones por delante',
        queHacer: 'Habla con tu entrenador para el siguiente ciclo.',
      ),
    };
  }
}

/// La sesión de hoy, y lo que viene después de contestarla.
///
/// **Hallazgo 8 del recorrido de la PWA.** Marcar la sesión dejaba la pantalla
/// exactamente igual: el formulario entero otra vez, con su botón «Marcar como
/// realizada», y ninguna señal de haber avanzado más que un chip pequeño
/// arriba. Lo que ella necesita después de marcar es saber que quedó y cuándo
/// es la siguiente.
///
/// Así que una vez contestada:
///
/// - el formulario se va y en su sitio queda **lo que contestó**, con un botón
///   para cambiarlo. Quitarlo del todo le quitaría el RPE y las observaciones
///   que todavía puede querer anotar al salir del agua;
/// - debajo aparece **la siguiente sesión, en texto y nada más**. No se marca
///   desde aquí, y no es un olvido: `puedeMarcarse` niega una sesión cuyo día
///   no ha llegado, y ofrecer un control que el dominio va a rechazar es el
///   señuelo que la feature 007 prohibió (H12). Se le dice cuándo podrá.
///
/// Las partes de la sesión **siguen a la vista**. Lo que se le ofrece cambia;
/// lo que nadó no se le esconde por haberlo marcado.
class _Sesion extends StatefulWidget {
  const _Sesion({required this.sesion, required this.estado});

  final Sesion sesion;
  final EstadoNadador estado;

  @override
  State<_Sesion> createState() => _SesionState();
}

class _SesionState extends State<_Sesion> {
  /// Si pidió volver al formulario para cambiar lo que anotó.
  bool _cambiando = false;

  @override
  Widget build(BuildContext context) {
    final estado = widget.estado;
    final sesion = widget.sesion;
    final registro = estado.registroDe(sesion.id);
    final yaContesto = registro != null && !_cambiando;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        sesion.objetivoTecnico,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      '${sesion.metros} m',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(sesion.objetivoFisiologico),
                // **Las dos respuestas se leen distintas.** «No pude hacerla»
                // también es una respuesta que ella escribió (escenario R3), y
                // antes no se veía en ninguna parte: la pantalla solo contaba
                // el caso de haberla hecho, así que decir que no la hizo
                // dejaba la pantalla idéntica a no haber contestado.
                if (registro != null) ...[
                  const SizedBox(height: 8),
                  Chip(
                    key: Key(
                      registro.realizada
                          ? 'ya-la-marcaste'
                          : 'dijiste-que-no-pudiste',
                    ),
                    avatar: Icon(
                      registro.realizada
                          ? Icons.check_circle_outline
                          : Icons.cancel_outlined,
                      size: Espaciado.iconoEnLinea,
                    ),
                    label: Text(
                      registro.realizada
                          ? 'Ya la marcaste como realizada'
                          : 'Dijiste que no pudiste hacerla',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final tipo in TipoParte.values)
          ParteDeSesion(
            sesion: sesion,
            tipo: tipo,
            // La fase y lo que acentúa la semana vienen del plan que manda
            // hoy, para que cada parte pueda explicarse (hallazgo 5).
            fase: estado.plan?.faseAtr,
            componenteAcentuado: _loQueAcentua(estado, sesion),
          ),
        const SizedBox(height: 12),

        if (yaContesto)
          _LoQueAnoto(
            registro: registro,
            alCambiar: () => setState(() => _cambiando = true),
          )
        else
          FormularioRegistro(sesion: sesion, estado: estado),

        if (yaContesto) ...[
          const SizedBox(height: 12),
          _LaQueViene(estado: estado),
        ],
      ],
    );
  }
}

/// Lo que acentúa el microciclo de esta sesión, si se puede saber.
String _loQueAcentua(EstadoNadador estado, Sesion sesion) {
  for (final microciclo in estado.plan?.microciclos ?? const <Microciclo>[]) {
    if (microciclo.id == sesion.microcicloId) return microciclo.nombre;
  }
  return '';
}

/// Lo que anotó, en lectura, y la puerta de vuelta al formulario.
class _LoQueAnoto extends StatelessWidget {
  const _LoQueAnoto({required this.registro, required this.alCambiar});

  final RegistroDeSesion registro;
  final VoidCallback alCambiar;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;
    final observaciones = registro.observaciones.trim();

    return Card(
      key: const Key('lo-que-anote'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Lo que anotaste', style: textos.titleMedium),
            const SizedBox(height: Espaciado.minimo),
            Text(
              registro.rpePercibido == null
                  // **No se rellena con un cero.** Dejar el RPE sin contestar
                  // es válido (FR-010), y un cero sería una respuesta que ella
                  // no dio.
                  ? 'No anotaste el esfuerzo percibido.'
                  : 'Esfuerzo percibido: ${registro.rpePercibido} de 10.',
              style: textos.bodyMedium,
            ),
            if (observaciones.isNotEmpty) ...[
              const SizedBox(height: Espaciado.corto),
              Text(observaciones, style: textos.bodySmall),
            ],
            if (registro.tieneMolestia) ...[
              const SizedBox(height: Espaciado.corto),
              Text(
                key: const Key('la-molestia-que-conte'),
                'Contaste una molestia: ${registro.molestia!.descripcion}',
                style: textos.bodySmall?.copyWith(
                  color: esquema.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: Espaciado.corto),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('cambiar-lo-que-anote'),
                onPressed: alCambiar,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Cambiar lo que anoté'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La siguiente sesión, en texto. **Sin nada que pulsar** (hallazgo 8).
class _LaQueViene extends StatelessWidget {
  const _LaQueViene({required this.estado});

  final EstadoNadador estado;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;
    final siguiente = estado.laQueViene;

    if (siguiente == null) {
      return Text(
        key: const Key('no-queda-ninguna-mas'),
        'No te queda ninguna sesión más en este plan.',
        style: textos.bodyMedium,
      );
    }

    final cuando = siguiente.fecha!;
    final dia = cuando.day.toString().padLeft(2, '0');
    final mes = cuando.month.toString().padLeft(2, '0');

    return Card(
      key: const Key('la-que-viene'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tu próxima sesión', style: textos.titleSmall),
            const SizedBox(height: Espaciado.minimo),
            Text(
              '$dia/$mes: ${siguiente.objetivoTecnico} · '
              '${siguiente.metros} m',
              style: textos.bodyMedium,
            ),
            const SizedBox(height: Espaciado.minimo),
            // Que no se pueda marcar hoy se dice, en lugar de dejarle un
            // control apagado delante.
            Text(
              'La podrás marcar el $dia/$mes.',
              style: textos.bodySmall?.copyWith(
                color: esquema.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
