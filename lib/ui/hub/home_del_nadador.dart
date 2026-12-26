/// La portada del nadador: cómo va.
///
/// **Lo primero es su sesión de hoy, no un gráfico.** `Home` al centro le
/// cuesta un toque: hasta la feature 007 abría la app y caía directamente en su
/// sesión. La decisión D3 acepta ese toque porque el resumen contesta lo que
/// uno se pregunta al abrir —cómo voy, qué me falta—, y esto es lo que hace que
/// el toque no se pague dos veces.
///
/// No lleva nada que la app no calcule de verdad. Lo que no lleva está fijado
/// en la prueba de `ResumenDelNadador`, leyendo su fuente.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/calculo/sesion_del_dia.dart';
import 'package:natacion_app/dominio/hub/resumen_del_nadador.dart';
import 'package:natacion_app/ui/presencial/aviso_de_mi_cita.dart';
import 'package:natacion_app/ui/componentes/cabecera_seccion.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/ui/nadador/aviso_del_mes.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/nadador/marca_del_mes.dart';
import 'package:natacion_app/ui/nadador/sin_plan_todavia.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:provider/provider.dart';

class HomeDelNadador extends StatelessWidget {
  const HomeDelNadador({super.key, required this.irAVerPlan});

  /// El camino a su sesión, desde aquí.
  final VoidCallback irAVerPlan;

  @override
  Widget build(BuildContext context) {
    return Consumer<EstadoNadador>(
      builder: (context, estado, _) {
        final resumen = ResumenDelNadador.de(
          plan: estado.plan,
          registros: estado.registros,
          hoy: estado.hoy,
          ultimaSincronizacion: estado.ultimaSincronizacion,
          hayPendientes: estado.hayPendientes,
        );

        return ListView(
          key: const Key('home-nadador'),
          padding: const EdgeInsets.all(Espaciado.amplio),
          children: [
            // La primera pantalla que ve al abrir, así que aquí también
            // (FR-032). Es la cuarta pantalla de la feature 012: la que las
            // pruebas no montaban.
            // **El aviso donde ella entra** (029, D4). Lee el MISMO
            // `EstadoNadador` que lee el calendario, y un recorrido de fuente
            // cuenta los lectores para que algo falle si aparece un segundo.
            AvisoDeMiCita(
              tieneCita: estado.miCita != null,
              horaConPagoEnCamino: estado.horaConPagoEnCamino,
              horaQueSePerdio: estado.horaQueSePerdio,
            ),
            const AvisoDelMesDePrueba(),
            // Y aquí también, porque es la primera pantalla que ve al abrir
            // (FR-003, el mismo motivo que FR-032 tuvo para el aviso).
            const MarcaDelMesDePrueba(),
            // **La cuarta pantalla que decía esto, y la encontró el
            // recorrido** (feature 012). Las pruebas de US4 montaban las dos
            // que la spec nombra —`Mi progreso` y la sesión del día— y esta
            // no, así que a quien espera a que la acepten la portada le seguía
            // diciendo que esperara un plan de un entrenador que todavía no es
            // suyo. Es exactamente la frase que FR-020 existe para impedir, y
            // es la primera que ella ve al abrir la app.
            //
            // Ahora decide lo mismo que las otras tres y en el mismo sitio.
            if (!resumen.tienePlan)
              SinPlanTodavia(
                key: const Key('home-sin-plan'),
                dondeEsta: estado.dondeEsta,
                terminadaEn: estado.pertenenciaTerminadaEn,
                corta: true,
                // **Y es la primera pantalla que ella ve al abrir la app**,
                // así que es donde más vale que la oferta esté. Ya va dentro
                // de un `ListView`: no hace falta envolverla.
                ofrecerElMes: estado.sePuedeOfrecerElMes,
              )
            else ...[
              _Hoy(
                resumen: resumen,
                irAVerPlan: irAVerPlan,
                yaLaHizo: switch (estado.hoy) {
                  SesionDeHoy(sesion: final sesion) =>
                    estado.registroDe(sesion.id) != null,
                  _ => false,
                },
              ),
              const SizedBox(height: Espaciado.amplio),
              Tarjeta(
                child: CabeceraSeccion(
                  titulo: 'Sesiones cumplidas',
                  cifra: '${resumen.cumplidas} de ${resumen.entregadas}',
                ),
              ),
              const SizedBox(height: Espaciado.amplio),
              _UltimaRespuesta(resumen: resumen),
            ],
            const SizedBox(height: Espaciado.amplio),
            _DeCuandoSonLosDatos(
              resumen: resumen,
              esperaASuAcudiente: estado.esperaASuAcudiente,
            ),
          ],
        );
      },
    );
  }
}

class _Hoy extends StatelessWidget {
  const _Hoy({
    required this.resumen,
    required this.irAVerPlan,
    required this.yaLaHizo,
  });

  final ResumenDelNadador resumen;
  final VoidCallback irAVerPlan;

  /// Si ya marcó la sesión de hoy.
  final bool yaLaHizo;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;

    final (titulo, detalle) = switch (resumen.hoy) {
      // **Y si ya la marcó, se le dice.** Seguía diciendo «hoy te toca
      // entrenar» con la sesión hecha: la información correcta estaba abajo,
      // en «lo último que anotaste», y el titular no se enteraba.
      SesionDeHoy(sesion: final sesion) => (
        yaLaHizo ? 'La de hoy, hecha' : 'Hoy te toca entrenar',
        sesion.objetivoTecnico,
      ),
      SinSesionHoy() => (
        'Hoy no hay sesión',
        'Tu siguiente sesión está en el plan.',
      ),
      SinSesionesPorDelante() => (
        'No hay sesiones por delante',
        'Tu plan no tiene más sesiones con fecha.',
      ),
    };

    return Tarjeta(
      holgada: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: textos.titleMedium),
          const SizedBox(height: Espaciado.corto),
          Text(detalle, style: textos.bodyMedium),
          const SizedBox(height: Espaciado.amplio),
          // El camino a `Ver Plan`: lo que compensa el toque de la decisión D3.
          FilledButton.icon(
            key: const Key('home-ir-a-ver-plan'),
            onPressed: irAVerPlan,
            icon: const Icon(Icons.pool_outlined),
            label: Text(yaLaHizo ? 'Repasar la sesión' : 'Ver mi sesión'),
          ),
        ],
      ),
    );
  }
}

class _UltimaRespuesta extends StatelessWidget {
  const _UltimaRespuesta({required this.resumen});

  final ResumenDelNadador resumen;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;
    final ultima = resumen.ultimaRespuesta;

    // **Que falte no es un problema.** Anotar no es obligatorio (principio
    // VIII): quien no anota nada sigue viendo su plan, y su portada no puede
    // tratarlo como algo que arreglar.
    if (ultima == null) {
      return Tarjeta(
        child: Text(
          'Todavía no has anotado nada. Cuando quieras, puedes decir cómo te '
          'sentiste en cada sesión.',
          style: textos.bodyMedium?.copyWith(color: esquema.onSurfaceVariant),
        ),
      );
    }

    final rpe = ultima.rpePercibido;

    return Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CabeceraSeccion(
            titulo: 'Lo último que anotaste',
            cifra: rpe == null ? null : 'RPE $rpe',
          ),
          const SizedBox(height: Espaciado.corto),
          Text(
            ultima.realizada
                ? 'Marcaste la sesión como hecha.'
                : 'Marcaste que no pudiste hacerla.',
            style: textos.bodyMedium,
          ),
          if (ultima.observaciones.isNotEmpty) ...[
            const SizedBox(height: Espaciado.corto),
            Text(ultima.observaciones, style: textos.bodySmall),
          ],
        ],
      ),
    );
  }
}

/// H14 — de cuándo son los datos que se están mostrando.
///
/// La lectura sin conexión solo cubre lo ya descargado, así que el nadador
/// tiene derecho a saber si lo que lee está al día. Es la misma razón por la
/// que la feature 003 guardó `ultimaSincronizacion`.
class _DeCuandoSonLosDatos extends StatelessWidget {
  const _DeCuandoSonLosDatos({
    required this.resumen,
    required this.esperaASuAcudiente,
  });

  final ResumenDelNadador resumen;

  /// Si lo pendiente espera a su acudiente y no a la red (feature 004).
  final bool esperaASuAcudiente;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final textos = Theme.of(context).textTheme;
    final cuando = resumen.ultimaSincronizacion;

    // **Tres frases, y el recorrido en el Pixel 7 enseñó por qué no bastaba
    // con dos.**
    //
    // Antes decía «Sin conexión todavía» siempre que no se hubiera enviado
    // nada, y eso no es lo mismo: quien acaba de entrar y no ha anotado nada
    // **no tiene nada que enviar**, y leía que no tiene red teniéndola. Y a
    // una menor sin autorización de su acudiente le decía «queda algo tuyo por
    // enviar» para siempre, sin decirle nunca de qué dependía.
    //
    // Lo que cada una tiene que contestar es distinto: nada que enviar, algo
    // esperando a la red, o algo esperando a una persona.
    final mensaje = switch ((cuando, resumen.hayPendientes)) {
      (final DateTime fecha, _) =>
        'Al día del ${fecha.day}/${fecha.month} a las '
            '${fecha.hour.toString().padLeft(2, '0')}:'
            '${fecha.minute.toString().padLeft(2, '0')}.',
      (null, false) =>
        'Lo que anotes se guarda en el teléfono y sale solo cuando haya '
            'conexión.',
      (null, true) =>
        esperaASuAcudiente
            ? 'Lo que anotaste está guardado aquí. Le pedimos permiso a tu '
                  'acudiente por correo: hasta que lo dé, no sale de este '
                  'teléfono.'
            : 'Lo que anotaste está guardado aquí y saldrá cuando haya '
                  'conexión.',
    };

    return Row(
      key: const Key('home-de-cuando'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          switch ((resumen.hayPendientes, esperaASuAcudiente)) {
            // Esperando a una persona, no a la red: la nube de subida diría
            // que está a punto de salir.
            (true, true) => Icons.lock_clock_outlined,
            (true, false) => Icons.cloud_upload_outlined,
            (false, _) => Icons.cloud_done_outlined,
          },
          size: 16,
          color: esquema.outline,
        ),
        const SizedBox(width: Espaciado.corto),
        Expanded(
          child: Text(
            mensaje,
            key: const Key('home-de-cuando-texto'),
            style: textos.bodySmall?.copyWith(color: esquema.outline),
          ),
        ),
      ],
    );
  }
}
