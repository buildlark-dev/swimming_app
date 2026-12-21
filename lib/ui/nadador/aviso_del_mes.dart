/// Lo que se le dice de su mes de prueba: antes de acabarse, y después.
///
/// **FR-032, y es la mitad del principio VI que es cara de hacer mal.** Un mes
/// gratuito que se apaga sin avisar es la escasez inventada que ese principio
/// prohíbe por su nombre: ella se queda un lunes sin sesión y sin saber por
/// qué, y lo que aprende es que la app se rompió.
///
/// ## Los dos mensajes son dos, y no uno con un adjetivo
///
/// | cuándo | qué se le dice | por qué |
/// |---|---|---|
/// | la última semana | se va a acabar, y cuántos días quedan | para que se organice |
/// | ya acabado | se acabó, **y qué puede hacer** | un cartel la deja donde estaba |
///
/// El segundo es el que importa. «Se acabó tu mes de prueba» y nada más la
/// devuelve exactamente al callejón que esta feature existe para quitar, con el
/// agravante de que ahora ya sabe lo que se está perdiendo. Así que lleva las
/// dos cosas que son verdad: **lo suyo sigue siendo suyo** —el plan y todo lo
/// que anotó, FR-030— y el siguiente paso real, que es pedir entrar en la
/// comunidad de un entrenador.
///
/// ## Sin bandera
///
/// Todo sale de `haTerminado(hoy)` y `convieneAvisar(hoy)`, que son
/// comparaciones de fechas sobre el único dato guardado, `empieza`. **No hay
/// nada que nadie tenga que poner el día 29** (FR-029): mover el reloj cambia
/// esta pantalla sin que se escriba un solo campo, y `mes_vencido_test.dart`
/// lo comprueba por ese lado.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/que_toca_hoy.dart';
import 'package:natacion_app/ui/componentes/aviso.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:provider/provider.dart';

class AvisoDelMesDePrueba extends StatelessWidget {
  const AvisoDelMesDePrueba({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<EstadoNadador>(
      builder: (context, estado, _) {
        final mes = estado.miMes;
        // Quien no tiene mes de prueba no ve nada: este aviso habla de este
        // mes, no de su plan.
        if (mes == null) return const SizedBox.shrink();

        final hoy = estado.ahora;

        if (mes.haTerminado(hoy)) {
          return _SeAcabo(
            mes: mes,
            // **Si ya tiene entrenador, el siguiente paso es otro.**
            //
            // Decirle «puedes pedir entrar en la comunidad de un entrenador» a
            // quien ya está en una es falso, y hasta que la revisión arregló
            // la lectura del mes no se podía ver: a ella su mes no se le leía
            // nunca. Al arreglarlo, este texto pasó a ser alcanzable y a estar
            // mal.
            yaTieneEntrenador: estado.queLeTocaHoy is ElDelEntrenador,
          );
        }
        if (mes.convieneAvisar(hoy)) return _SeVaAAcabar(mes: mes, hoy: hoy);

        // A mitad del mes no estorba. Un aviso pegado para siempre deja de
        // leerse justo cuando empieza a importar.
        //
        // **Y la feature 027 no lo cambió, aunque su FR-003 pedía justo que a
        // mitad de mes se supiera que es el mes de prueba.** La tentación era
        // hablar aquí siempre; eso habría sido el mismo defecto con otro
        // nombre. Lo que falta no es un aviso más: es que lo que se le enseña
        // diga lo que es, y eso lo hace `MarcaDelMesDePrueba` —una marca al
        // lado de lo que califica, no un cartel encima—.
        return const SizedBox.shrink();
      },
    );
  }
}

class _SeVaAAcabar extends StatelessWidget {
  const _SeVaAAcabar({required this.mes, required this.hoy});

  final MesDeDemostracion mes;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final quedan = mes.diasQueQuedan(hoy);

    // **Con su número**, porque «se acaba pronto» no le sirve para
    // organizarse. Y el último día se nombra como lo que es: el día de
    // `termina` todavía cuenta, se acaba *después*.
    final cuanto = quedan == 0
        ? 'hoy es el último día'
        : quedan == 1
        ? 'queda 1 día'
        : 'quedan $quedan días';

    return Aviso(
      // De cuidado y no de error: no se ha perdido nada y no hay nada roto.
      // El rojo está reservado a dos pantallas desde la feature 005.
      tono: TonoDeAviso.cuidado,
      icono: Icons.hourglass_bottom_outlined,
      claveDelMensaje: const Key('se-acaba-tu-mes'),
      mensaje:
          'Tu mes de prueba se está acabando: $cuanto. '
          'Cuando termine podrás seguir viendo todo lo que hiciste.',
    );
  }
}

class _SeAcabo extends StatelessWidget {
  const _SeAcabo({required this.mes, required this.yaTieneEntrenador});

  final MesDeDemostracion mes;

  /// Si el plan que sigue ahora es el de su entrenador.
  final bool yaTieneEntrenador;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;

    return Aviso(
      tono: TonoDeAviso.informativo,
      icono: Icons.flag_outlined,
      claveDelMensaje: const Key('tu-mes-se-acabo'),
      mensaje:
          'Tu mes de prueba terminó el '
          '${mes.termina.day}/${mes.termina.month}/${mes.termina.year}.',
      detalles: [
        // **La parte que no es un cartel.** Las dos cosas que son verdad: lo
        // que hizo sigue siendo suyo (FR-030), y hay un paso siguiente de
        // verdad.
        Text(
          key: const Key('que-puedes-hacer-ahora'),
          yaTieneEntrenador
              // Lo primero sigue siendo verdad; lo segundo, no: ya tiene uno.
              ? 'Tu mes de prueba y todo lo que anotaste sigue siendo tuyo y '
                    'lo sigues viendo aquí. Lo que entrenas ahora es el plan '
                    'de tu entrenador.'
              : 'Tu plan y todo lo que anotaste sigue siendo tuyo y lo sigues '
                    'viendo aquí. Para seguir entrenando con un plan hecho '
                    'para ti, puedes pedir entrar en la comunidad de un '
                    'entrenador.',
          style: textos.bodySmall,
        ),
      ],
    );
  }
}
