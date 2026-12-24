/// Lo que se le ofrece a quien no es de nadie: un mes, y lo elige ella.
///
/// **Esta es la pantalla por la que existe la feature.** Hasta hoy, a una
/// desconocida que instalaba la app se le decía «todavía no te has unido a
/// ningún entrenador» y ahí se acababa el producto: la frase era cierta y el
/// camino no llevaba a ninguna parte. El nivel gratuito era útil para quien ya
/// nadaba y no tenía entrada al núcleo de lo que la app hace.
///
/// ## Cuatro estados, y cada uno es una pantalla distinta
///
/// | | qué ve | por qué |
/// |---|---|---|
/// | nadie ha mirado | «buscando» | «todavía no sé» no es «no hay» (feature 011) |
/// | hay tres | las tres, y elige | FR-019 |
/// | no hay tres | se le dice en palabras | FR-004: ni selector corto ni vacío |
/// | no se pudo leer | otra cosa, y se puede reintentar | FR-005 |
///
/// Los dos últimos son **dos tipos** y no un número, y por eso el compilador no
/// deja pintar uno como el otro. Es el defecto que este proyecto ya pagó cuatro
/// veces: *lo que no se pudo leer no es lo que no hay*.
///
/// ## Lo que se dice antes de elegir, y no después
///
/// Cuánto dura, qué pasa al acabar, de quién es el diseño, y que el plan es
/// **para su categoría y no para ella** (FR-013, FR-020, FR-009a). Las cuatro
/// cosas son promesas que se pueden romper sin que nada falle, así que las
/// cuatro tienen prueba propia.
///
/// ## Y lo que se le pregunta antes de elegir
///
/// Su piscina y **qué días entrena**. Las dos van aquí porque es el último
/// momento en que sirven: el mes se compone al tocar «Elegir este», es
/// inmutable y es uno por cuenta.
///
/// Los días los puso el hallazgo 10 del recorrido de la PWA. El mes fechaba
/// las sesiones en días consecutivos desde el día en que ella elegía —lunes,
/// martes, miércoles y luego cuatro de nada—, sin preguntárselo nunca. Cuántos
/// marcar lo dice la estructura, que lleva las sesiones por semana de su
/// categoría; cuáles, ella.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/comunidad/membresia.dart';
import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/demostracion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/ui/componentes/aviso.dart';
import 'package:natacion_app/ui/componentes/dias_de_entrenamiento.dart';
import 'package:natacion_app/ui/componentes/estado_vacio.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/nadador/resultado_de_elegir.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:provider/provider.dart';

export 'package:natacion_app/ui/nadador/resultado_de_elegir.dart';

/// **Sin estado propio, y lo decidió la revisión.**
///
/// Era un `StatefulWidget` con la longitud de la piscina dentro y la primera
/// lectura en su `initState`. Las dos cosas estaban mal por la misma causa: el
/// HUB mantiene los cinco destinos vivos en un `IndexedStack`, así que de esta
/// pantalla hay **tres instancias montadas a la vez** y ninguna se vuelve a
/// montar al cambiar de pestaña.
///
/// - Tres copias de la piscina: marcar «50 metros» en una y elegir en otra
///   componía su mes a 25 sin decir nada, y es el único campo de su perfil que
///   puede variar el plan (FR-015).
/// - Tres `initState` que corren una vez por sesión y nunca más: una lectura
///   fallida la dejaba encerrada en «no pudimos mirar» hasta matar la app, con
///   un texto que le prometía que la app lo miraría otra vez.
///
/// Las dos viven ahora en `EstadoNadador`, que es lo que las tres leen: la
/// piscina en [EstadoNadador.laPiscina] y la lectura en `hub.dart`, al abrir su
/// perfil, con el reintento en `sincronizar`.
class ElegirElMes extends StatelessWidget {
  const ElegirElMes({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<EstadoNadador>(
      builder: (context, estado, _) {
        if (!estado.sePuedeOfrecerElMes) return const SizedBox.shrink();

        // **FR-025: a quien ya tiene entrenador no se le ofrece.** Su
        // entrenador le va a dar un plan hecho para ella, y una demostración
        // ahora sería ofrecerle menos. Y mientras espera, tampoco: ya pidió.
        //
        // `null` —modo local, o nadie lo averiguó— también se queda fuera:
        // inventarse una no-pertenencia que nadie comprobó es justo lo que
        // `SinPlanTodavia` se niega a hacer.
        //
        // **`LeDijeronQueNo` sí entra**, y no estaba en la lista de tareas. No
        // pertenece a ninguna comunidad —FR-018 dice exactamente eso—, y
        // dejarla fuera la devolvería al callejón sin salida que esta feature
        // existe para quitar, con el agravante de que a ella ya le dijeron que
        // no una vez.
        final leToca = switch (estado.dondeEsta) {
          NoHaPedido() => estado.pertenenciaTerminadaEn == null,
          LeDijeronQueNo() => true,
          _ => false,
        };
        if (!leToca) return const SizedBox.shrink();

        final mes = estado.miMes;
        if (mes != null) {
          return _YaEsTuyo(
            mes: mes,
            // La negativa de FR-021 se cuenta **aquí** y no en la lista de
            // tres: cuando el servidor dice que ya tenía uno, se vuelve a
            // mirar y entonces hay mes, así que la lista ya no se pinta. La
            // revisión encontró ese aviso inalcanzable.
            laNegativa: switch (estado.ultimoIntentoDeElegir) {
              final YaHabiasElegido cual => cual,
              _ => null,
            },
          );
        }

        // No se pudo averiguar si tiene mes: no se le ofrece elegir sobre una
        // duda (garantía D4). Y se dice como lo que es.
        if (estado.noSeSupoDelMes != null) {
          return const _NoSePudoLeer();
        }

        return switch (estado.catalogoDelMes) {
          null => const _Buscando(),
          NoSePudoLeer() => const _NoSePudoLeer(),
          NoHaySuficientes() => const _SinMesParaTuCategoria(),
          HayTres(estructuras: final tres) => _LasTres(
            estructuras: tres,
            estado: estado,
          ),
        };
      },
    );
  }
}

/// Nadie ha mirado todavía. **No se afirma nada.**
///
/// Sin reloj girando a propósito: lo que hace falta es una frase, no una
/// animación, y una animación en una pantalla que puede tardar cinco segundos
/// se convierte en la pantalla de la feature 003 dando vueltas.
class _Buscando extends StatelessWidget {
  const _Buscando();

  @override
  Widget build(BuildContext context) => const EstadoVacio(
    key: Key('buscando-el-mes'),
    icono: Icons.hourglass_empty_outlined,
    titulo: 'Buscando qué te podemos ofrecer',
    queHacer: 'Un momento.',
  );
}

/// FR-004. **En palabras**, y sin un selector a medias.
class _SinMesParaTuCategoria extends StatelessWidget {
  const _SinMesParaTuCategoria();

  @override
  Widget build(BuildContext context) => const EstadoVacio(
    key: Key('sin-mes-para-tu-categoria'),
    icono: Icons.event_busy_outlined,
    titulo: 'Todavía no hay un mes de prueba para tu categoría',
    queHacer:
        'Para recibir un plan puedes pedir entrar en la comunidad de tu '
        'entrenador.',
  );
}

/// FR-005. **Lo que no se pudo leer no es lo que no hay.**
///
/// Y **sin botón de reintentar**, que es lo que tenía al principio: el
/// contrato de la feature 003 lo prohíbe en todo lo que una nadadora lee
/// —«el reintento es trabajo de la app»— y su cerrojo lo cazó en el acto.
/// Tenía razón: alguien mojado al borde de una piscina no está ahí para
/// insistirle a la red.
///
/// Así que el reintento es de la app, y ocurre donde toca: la pantalla vuelve
/// a mirar cada vez que ella entra, mientras no haya un catálogo completo. Lo
/// que se le dice aquí es lo que sí es asunto suyo —que vuelva en un momento—.
class _NoSePudoLeer extends StatelessWidget {
  const _NoSePudoLeer();

  @override
  Widget build(BuildContext context) => const EstadoVacio(
    key: Key('no-se-pudo-leer-el-mes'),
    icono: Icons.cloud_off_outlined,
    titulo: 'No pudimos mirar qué te podemos ofrecer',
    // Ni el código ni el motivo técnico: eso es para quien lee el registro.
    queHacer:
        'Puede ser la conexión. Vuelve a entrar en un momento y lo miramos '
        'otra vez.',
  );
}

/// Las tres, legibles sin abrir ninguna (FR-019).
class _LasTres extends StatelessWidget {
  const _LasTres({required this.estructuras, required this.estado});

  final List<EstructuraDeDemostracion> estructuras;
  final EstadoNadador estado;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;
    final categoria = estructuras.first.categoria;
    final quien = estructuras.first.confirmadaPor;

    // Las tres piden los mismos días: `diasPorSemana` de una estructura de
    // demostración es, por invariante, el de su categoría.
    final sesiones = estructuras.first.diasPorSemana;
    final cuantosDias = diasQueHacenFalta(sesiones);
    final porSemana = sesiones == 1 ? '1 vez' : '$sesiones veces';
    final cuantos = cuantosDias == 1 ? '1 día' : '$cuantosDias días';

    return Column(
      key: const Key('elige-tu-mes'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Empieza con un mes de prueba', style: textos.titleLarge),
        const SizedBox(height: Espaciado.corto),

        // FR-020. Cuánto dura y qué pasa al acabar, **antes de elegir**.
        Text(
          key: const Key('lo-que-dura-y-como-acaba'),
          'Son $diasDeUnMesDeDemostracion días de entrenamiento, cuatro '
          'semanas. Cuando se acaben, podrás seguir viendo todo lo que hiciste '
          'y lo que anotaste: no se borra nada.',
          style: textos.bodyMedium,
        ),
        const SizedBox(height: Espaciado.corto),

        // FR-013 y SC-006. La frase que hace honesto todo lo demás.
        Text(
          key: const Key('es-para-tu-categoria'),
          'Es un plan para ${categoria.nombre}, diseñado por $quien. '
          'No está hecho para ti en particular: nadie te ha visto nadar '
          'todavía.',
          style: textos.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
        ),
        const SizedBox(height: Espaciado.amplio),

        // Lo único suyo que entra, y se le pregunta en lugar de adivinarlo.
        Text('¿En qué piscina entrenas?', style: textos.titleSmall),
        const SizedBox(height: Espaciado.corto),
        Wrap(
          spacing: Espaciado.corto,
          children: [
            for (final metros in piscinasQueHay)
              ChoiceChip(
                key: Key('piscina-del-mes-$metros'),
                label: Text('$metros metros'),
                selected: estado.laPiscina == metros,
                onSelected: (_) => estado.elegirLaPiscina(metros),
              ),
          ],
        ),
        const SizedBox(height: Espaciado.amplio),

        // **Hallazgo 10 del recorrido de la PWA, y va aquí a propósito.** Es
        // el último momento antes de fabricar veintiocho fechas, y la
        // pregunta de la piscina ya estaba en esta misma pantalla: las dos son
        // lo que ella aporta y ninguna se le puede preguntar después, porque
        // el mes es inmutable y uno por cuenta.
        Text('¿Qué días entrenas?', style: textos.titleSmall),
        const SizedBox(height: Espaciado.minimo),
        Text(
          key: const Key('cuantos-dias-marcar'),
          'Tu categoría entrena $porSemana por semana. Marca $cuantos: tus '
          'sesiones caen en esos días, y no en los primeros días seguidos a '
          'partir de hoy.',
          style: textos.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
        ),
        const SizedBox(height: Espaciado.corto),
        DiasDeEntrenamiento(
          marcados: estado.susDias,
          alMarcar: estado.marcarDia,
        ),
        const SizedBox(height: Espaciado.amplio),

        Text('Elige uno de los tres', style: textos.titleSmall),
        const SizedBox(height: Espaciado.corto),

        for (final estructura in estructuras) ...[
          _UnaDeLasTres(
            estructura: estructura,
            // Cuántos días pide **esta** estructura, no la primera de las
            // tres: son iguales por invariante de `EstructuraDeDemostracion`,
            // y aun así la que manda es la que ella va a elegir.
            diasQueLeFaltan:
                diasQueHacenFalta(estructura.diasPorSemana) -
                estado.susDias.length,
            // El doble toque no manda dos elecciones: la segunda chocaría con
            // la regla y ella leería una negativa que no le toca.
            alElegir: estado.eligiendo
                ? null
                : () => estado.elegirElMes(estructura),
          ),
          const SizedBox(height: Espaciado.corto),
        ],

        if (estado.ultimoIntentoDeElegir case final intento?)
          _ComoAcabo(intento: intento, estado: estado),
      ],
    );
  }
}

class _UnaDeLasTres extends StatelessWidget {
  const _UnaDeLasTres({
    required this.estructura,
    required this.alElegir,
    required this.diasQueLeFaltan,
  });

  final EstructuraDeDemostracion estructura;
  final VoidCallback? alElegir;

  /// Cuántos días le faltan por marcar. Negativo si marcó de más.
  ///
  /// **El botón gris que este proyecto prohíbe es el permanente**, el que no
  /// puede funcionar nunca y no dice por qué. Este dice exactamente qué falta,
  /// justo encima, y se enciende al marcarlo: es la misma forma que la
  /// pantalla de estructura del entrenador ya usa para confirmar un macrociclo
  /// incompleto.
  final int diasQueLeFaltan;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;

    return Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(estructura.titulo, style: textos.titleMedium),
          const SizedBox(height: Espaciado.corto),

          // **El acento es lo que distingue a las tres** (FR-008), así que va
          // en la tarjeta y no escondido dentro.
          Text(
            'Acentúa: ${estructura.componenteAcentuado}',
            style: textos.labelLarge?.copyWith(color: esquema.primary),
          ),
          const SizedBox(height: Espaciado.corto),

          // Lo que él escribió para ella (FR-007).
          Text(estructura.paraQueSirve, style: textos.bodyMedium),
          const SizedBox(height: Espaciado.corto),
          Text(
            '${estructura.diasPorSemana} veces por semana, '
            '${estructura.duracionSesionMinutos} minutos cada sesión.',
            style: textos.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
          ),
          const SizedBox(height: Espaciado.amplio),
          if (diasQueLeFaltan != 0) ...[
            Text(
              key: Key('faltan-dias-${estructura.id}'),
              diasQueLeFaltan > 0
                  ? (diasQueLeFaltan == 1
                        ? 'Marca 1 día más arriba para poder elegir este.'
                        : 'Marca $diasQueLeFaltan días más arriba para poder '
                              'elegir este.')
                  : (diasQueLeFaltan == -1
                        ? 'Has marcado 1 día de más: quita uno para poder '
                              'elegir este.'
                        : 'Has marcado ${-diasQueLeFaltan} días de más: quita '
                              'esos para poder elegir este.'),
              style: textos.bodySmall?.copyWith(
                color: esquema.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Espaciado.corto),
          ],
          FilledButton(
            key: Key('elegir-${estructura.id}'),
            onPressed: diasQueLeFaltan == 0 ? alElegir : null,
            child: const Text('Elegir este'),
          ),
        ],
      ),
    );
  }
}

/// Cómo acabó su elección. **Tres respuestas y no dos** (FR-024).
class _ComoAcabo extends StatelessWidget {
  const _ComoAcabo({required this.intento, required this.estado});

  final ResultadoDeElegir intento;
  final EstadoNadador estado;

  @override
  Widget build(BuildContext context) => switch (intento) {
    // Ya es suyo: lo cuenta la otra pantalla, no un aviso.
    YaEsTuyo() => const SizedBox.shrink(),

    // **Esta la cuenta `_YaEsTuyo`**, que es lo que se pinta en cuanto hay
    // mes: `elegirElMes` vuelve a mirar antes de devolver esta respuesta, así
    // que la lista de tres ya no está en pantalla cuando llega aquí. Estaba
    // escrita en este sitio y era inalcanzable.
    YaHabiasElegido() => const SizedBox.shrink(),

    // **La duda, dicha como duda.** No se le ofrece reintentar a ciegas:
    // reintentar podría ser el segundo mes que la regla niega. Se le ofrece
    // volver a mirar, que es lo que resuelve el caso.
    NoSeSupoSiLlego() => Aviso(
      tono: TonoDeAviso.cuidado,
      claveDelMensaje: const Key('no-se-supo-si-llego'),
      mensaje:
          'No sabemos si tu elección llegó: el servidor no contestó a tiempo. '
          'Vuelve a mirar en un momento y te decimos si quedó guardada.',
      acciones: [
        OutlinedButton(
          key: const Key('volver-a-mirar'),
          onPressed: estado.mirarElMesDeDemostracion,
          child: const Text('Volver a mirar'),
        ),
      ],
    ),

    // Esto sí es un fallo: el servidor contestó que no.
    NoLlego() => Aviso(
      tono: TonoDeAviso.cuidado,
      claveDelMensaje: const Key('no-se-pudo-elegir'),
      mensaje: 'No se pudo guardar tu elección. Puedes intentarlo otra vez.',
    ),

    NoSePudoComponer() => Aviso(
      tono: TonoDeAviso.cuidado,
      claveDelMensaje: const Key('no-se-pudo-componer'),
      mensaje: 'No pudimos armar ese mes. Prueba con otro de los tres.',
    ),
  };
}

/// Ya es suyo (FR-021): no se le ofrece elegir otro, y se le dice cuál tiene.
class _YaEsTuyo extends StatelessWidget {
  const _YaEsTuyo({required this.mes, this.laNegativa});

  final MesDeDemostracion mes;

  /// Si acaba de intentar elegir otro y se le negó (FR-021).
  ///
  /// **Se cuenta aquí y no en la lista de tres**, y lo decidió la revisión:
  /// cuando el servidor contesta que ya tenía uno, `elegirElMes` vuelve a
  /// mirar antes de devolver, así que a partir de ese momento hay mes y la
  /// lista ya no se pinta. El aviso que estaba allí era inalcanzable.
  final YaHabiasElegido? laNegativa;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;

    return Column(
      key: const Key('ya-es-tuyo'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Tarjeta(
          holgada: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tu mes de prueba', style: textos.titleMedium),
              const SizedBox(height: Espaciado.corto),
              Text(
                '${mes.plan.nombre}. Empezó el '
                '${mes.empieza.day}/${mes.empieza.month}/${mes.empieza.year}.',
                style: textos.bodyMedium,
              ),
              const SizedBox(height: Espaciado.corto),

              // FR-009a, y aquí es donde más vale: el plan que sigue tiene
              // nombre y apellido.
              Text(
                'Acentúa ${mes.componenteAcentuado}. Diseñado por '
                '${mes.confirmadaPor}.',
                style: textos.bodySmall?.copyWith(
                  color: esquema.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Espaciado.corto),

              // FR-013, otra vez y donde ya es suyo: un plan para su categoría
              // sigue sin ser un plan hecho para ella.
              Text(
                key: const Key('tu-mes-es-para-tu-categoria'),
                'Es un plan para ${mes.plan.categoria.nombre}. No está hecho '
                'para ti en particular.',
                style: textos.bodySmall?.copyWith(
                  color: esquema.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Espaciado.corto),

              // **Una frase y no un botón.** Había aquí un «Ver mi plan» con
              // `onPressed: null` —un botón gris permanente, que es lo que el
              // estándar de este proyecto llama defecto por escrito— porque
              // esta pantalla no tiene por dónde navegar. Y el botón no hacía
              // falta: en cuanto el mes es suyo, `plan` deja de ser nulo y las
              // tres pantallas pasan a enseñar su sesión por su cuenta. Lo que
              // sí hacía falta era decirle dónde está.
              Text(
                key: const Key('donde-esta-tu-plan'),
                'Tu sesión de hoy ya está en Ver Plan.',
                style: textos.bodyMedium,
              ),
            ],
          ),
        ),

        if (laNegativa case final negativa?) ...[
          const SizedBox(height: Espaciado.corto),
          Aviso(
            tono: TonoDeAviso.cuidado,
            claveDelMensaje: const Key('ya-habias-elegido'),
            mensaje:
                'Ya habías elegido tu mes de prueba el '
                '${negativa.cuando.day}/${negativa.cuando.month}/'
                '${negativa.cuando.year}. Es uno por cuenta, y este es el que tienes.',
          ),
        ],
      ],
    );
  }
}
