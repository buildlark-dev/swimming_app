/// Una sesión como se lee, sin nada que contestar.
///
/// **Hallazgo 9 del recorrido de la PWA.** El historial de `Análisis` enseñaba
/// de cada sesión el objetivo, el día, los metros y el RPE, y nada más: las
/// series —lo que de verdad nadó— no se podían ver desde ahí. Para leer una
/// sesión del pasado había que volver a `Ver Plan` y buscarla, y con un mes de
/// prueba, que no tiene macrociclo, ni eso.
///
/// Es **modo lectura y no un formulario**: desde aquí no se marca ni se
/// corrige nada. Marcar una sesión tiene su sitio y su regla —`puedeMarcarse`,
/// sobre el día—, y dar una segunda puerta a lo mismo es duplicar una decisión
/// que el proyecto ya tomó en un solo lugar.
///
/// [ParteDeSesion] vive aquí porque es lo que las dos pantallas comparten: era
/// privada de `pantalla_sesion_del_dia.dart` y las series se pintan igual en
/// las dos. Copiarla habría dejado dos sitios donde la notación del entrenador
/// puede empezar a leerse distinto, y la notación es una instrucción.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/generacion/explicacion_de_parte.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/generacion/descansos.dart';
import 'package:natacion_app/dominio/generacion/esfuerzo_subjetivo.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/notacion/renderizador.dart';
import 'package:natacion_app/ui/componentes/cabecera_seccion.dart';
import 'package:natacion_app/ui/componentes/margen_seguro.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:natacion_app/ui/nadador/lineas_de_parte.dart';
import 'package:natacion_app/ui/tema/tipografia.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/notacion/glosario.dart';
import 'package:natacion_app/dominio/notacion/significado_de_un_termino.dart';

class SesionEnLectura extends StatelessWidget {
  const SesionEnLectura({
    super.key,
    required this.sesion,
    this.registro,
    this.fase,
    this.componenteAcentuado = '',
    this.paraElEntrenador = false,
  });

  final Sesion sesion;

  /// Lo que ella contestó de esta sesión, si contestó algo.
  final RegistroDeSesion? registro;

  /// De qué plan viene, para que cada parte pueda explicarse. Son del plan y
  /// no de la sesión, así que llegan desde quien la abre.
  final FaseAtr? fase;
  final String componenteAcentuado;

  /// Quien mira es el entrenador, no la nadadora.
  ///
  /// **No es un segundo visor, y por eso es un parámetro.** Esta pantalla
  /// ya pinta una sesión en lectura y lo hace bien; escribir otra para él
  /// habría dejado dos sitios donde la notación puede empezar a leerse
  /// distinto, que es lo mismo que este archivo ya rechazó una vez con
  /// [ParteDeSesion].
  ///
  /// Lo que cambia no es el contenido de la sesión —esa es la misma para
  /// los dos, y tiene que serlo— sino **tres cosas escritas para ella que
  /// a él le mienten**:
  ///
  /// - El título. A él no se le dice «Tu sesión».
  /// - Lo que ella contestó. Él abre un plan para leer lo planificado, y
  ///   sin registro la frase sale «Todavía no has contestado esta sesión»,
  ///   que es falsa dicha a quien no tenía que contestar nada. Lo que ella
  ///   respondió se lee en Análisis, que es su sitio desde la 010.
  /// - La invitación al test. Invita **a ella** a medir sus tiempos; a él
  ///   no le pide nada.
  ///
  /// Falso por defecto, así que ninguna pantalla de ella cambia.
  final bool paraElEntrenador;

  /// La abre superpuesta sobre lo que haya debajo.
  ///
  /// **Él la pidió así**, con esas palabras: «un widget superpuesto». No es
  /// que empujar una pantalla pierda el sitio —no lo pierde, y [abrir] lo
  /// demuestra en el recorrido de ella—, así que esto es una decisión suya
  /// de presentación y no un arreglo. Queda escrito para que nadie lo tome
  /// por lo segundo.
  static Future<void> abrirSuperpuesta(
    BuildContext context, {
    required Sesion sesion,
    FaseAtr? fase,
    String componenteAcentuado = '',
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => Vocabulario.reinstalar(
      context,
      child: FractionallySizedBox(
        heightFactor: 0.92,
        child: SesionEnLectura(
          sesion: sesion,
          fase: fase,
          componenteAcentuado: componenteAcentuado,
          paraElEntrenador: true,
        ),
      ),
    ),
  );

  /// La abre, con su propia vuelta.
  static Future<void> abrir(
    BuildContext context, {
    required Sesion sesion,
    RegistroDeSesion? registro,
    FaseAtr? fase,
    String componenteAcentuado = '',
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Vocabulario.reinstalar(
        context,
        child: SesionEnLectura(
          sesion: sesion,
          registro: registro,
          fase: fase,
          componenteAcentuado: componenteAcentuado,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;
    final fecha = sesion.fecha;
    final suyo = registro;

    return Scaffold(
      appBar: AppBar(
        // Con su día en el título: quien llega del historial llega buscando
        // un día concreto.
        title: Text(_comoSeTitula(fecha)),
      ),
      body: MargenSeguro(
        child: ListView(
          key: const Key('sesion-en-lectura'),
          padding: const EdgeInsets.all(Espaciado.amplio),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Espaciado.normal),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            sesion.objetivoTecnico,
                            style: textos.titleMedium,
                          ),
                        ),
                        Text('${sesion.metros} m', style: textos.titleMedium),
                      ],
                    ),
                    const SizedBox(height: Espaciado.minimo),
                    Text(sesion.objetivoFisiologico),
                    const SizedBox(height: Espaciado.corto),

                    // **Las tres respuestas se leen distintas**, igual que en
                    // la pantalla del entrenador: «no la hizo» es un dato que
                    // ella escribió y «sin contestar» es la ausencia de uno.
                    if (!paraElEntrenador)
                      Text(
                        key: const Key('lo-que-contesto-en-lectura'),
                        _loQueContesto(),
                        style: textos.bodyMedium,
                      ),
                    if (!paraElEntrenador &&
                        suyo != null &&
                        suyo.observaciones.trim().isNotEmpty) ...[
                      const SizedBox(height: Espaciado.minimo),
                      Text(
                        suyo.observaciones.trim(),
                        style: textos.bodySmall?.copyWith(
                          color: esquema.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (!paraElEntrenador &&
                        suyo != null &&
                        suyo.tieneMolestia) ...[
                      const SizedBox(height: Espaciado.minimo),
                      Text(
                        key: const Key('la-molestia-en-lectura'),
                        'Contaste una molestia: '
                        '${suyo.molestia!.descripcion}',
                        style: textos.bodySmall?.copyWith(
                          color: esquema.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: Espaciado.normal),

            // **La invitación al test, una vez y arriba.**
            //
            // Aparece solo cuando ninguna serie de la sesión lleva tiempo de
            // salida, que es la señal de que no hay velocidad crítica medida.
            // Dice qué le falta y qué gana, no que algo esté incompleto: el
            // plan sirve tal como está, con sus descansos.
            if (!paraElEntrenador && _sinTiemposDeSalida()) ...[
              Card(
                key: const Key('invitacion-al-test'),
                color: esquema.surfaceContainerHighest,
                child: Padding(
                  padding: const EdgeInsets.all(Espaciado.normal),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tus tiempos', style: textos.titleSmall),
                      const SizedBox(height: Espaciado.minimo),
                      Text(invitacionAlTest, style: textos.bodyMedium),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Espaciado.normal),
            ],

            for (final tipo in TipoParte.values)
              ParteDeSesion(
                sesion: sesion,
                tipo: tipo,
                fase: fase,
                componenteAcentuado: componenteAcentuado,
              ),
            const SizedBox(height: Espaciado.generoso),
          ],
        ),
      ),
    );
  }

  /// Si ninguna serie de la sesión lleva tiempo de salida.
  ///
  /// Es la señal de que no hay velocidad crítica medida, leída de la sesión
  /// misma y no de un campo aparte que pudiera contradecirla.
  bool _sinTiemposDeSalida() => sesion.partes
      .expand((parte) => parte.series)
      .every((serie) => serie.tiempoSalida == null);

  /// Carga interna, en palabras. Solo lee el registro.
  String _loQueContesto() {
    final suyo = registro;
    if (suyo == null) return 'Todavía no has contestado esta sesión.';
    if (!suyo.realizada) return 'Dijiste que no pudiste hacerla.';

    final rpe = suyo.rpePercibido;
    return rpe == null
        ? 'La marcaste como realizada.'
        : 'La marcaste como realizada, con esfuerzo percibido $rpe de 10.';
  }

  /// Cómo se titula, según quién mire.
  String _comoSeTitula(DateTime? fecha) {
    final deQuien = paraElEntrenador ? 'La sesión' : 'Tu sesión';
    return fecha == null ? deQuien : '$deQuien del ${_dia(fecha)}';
  }

  static String _dia(DateTime fecha) =>
      '${fecha.day.toString().padLeft(2, '0')}/'
      '${fecha.month.toString().padLeft(2, '0')}';
}

/// Una parte de la sesión, con sus series en la notación del entrenador.
class ParteDeSesion extends StatelessWidget {
  const ParteDeSesion({
    super.key,
    required this.sesion,
    required this.tipo,
    this.fase,
    this.componenteAcentuado = '',
  });

  final Sesion sesion;
  final TipoParte tipo;

  /// La fase del plan y lo que la semana acentúa. **Son del plan, no de la
  /// sesión**, así que llegan desde fuera; sin ellos la explicación se compone
  /// igual, con una frase menos.
  final FaseAtr? fase;
  final String componenteAcentuado;

  @override
  Widget build(BuildContext context) {
    final parte = sesion.parteDe(tipo);
    if (parte.series.isEmpty) return const SizedBox.shrink();

    // Se reutiliza el renderizador de la feature 002: las series se muestran
    // con la notación del entrenador y los nombres exactos de la Biblioteca,
    // sin abreviar, reescribir ni corregir (FR-004).
    const renderizador = Renderizador();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // `Wrap` y no `Row`: si el nombre de la parte y los metros no caben
            // en una línea, los metros bajan a la siguiente en lugar de
            // salirse.
            CabeceraSeccion(
              titulo: tipo.nombre,
              cifra: '${parte.metros} m',
              estilo: Theme.of(context).textTheme.titleSmall,
            ),
            const Divider(),
            // Cifras de ancho fijo (FR-008). `4x100 / 1'40"` es una
            // **instrucción**: si las columnas bailan de línea a línea, se lee
            // mal, y leer mal una cifra cambia lo que el nadador hace en el
            // agua. Es el sitio de la app donde esto más importa.
            // **Con la altura mínima del tema**, y no por estética. El texto
            // es seleccionable, así que responde a la pulsación larga, y una
            // parte de una sola línea medía 44 contra los 48 que FR-006 pide.
            // No se veía hasta que el reparto por papeles dejó partes de una
            // línea: antes todas tenían dos o más.
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: Espaciado.areaPulsableMinima,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, linea) in lineasDe(parte).indexed)
                    _UnaLinea(
                      key: Key('linea-de-parte-${tipo.name}-$i'),
                      linea: linea,
                      renderizador: renderizador,
                    ),
                ],
              ),
            ),

            // **El descanso, cuando no hay salida que escribir.**
            //
            // Va debajo del bloque y no dentro de él a propósito: la
            // notación de arriba es la del entrenador y el descanso sugerido
            // no es suya, así que meterlo entre sus líneas la cambiaría. Solo
            // aparecen las zonas que esta parte tiene.
            _ElDescansoSugerido(parte: parte),

            // **Las palabras de esta parte, preguntables.**
            //
            // Van debajo y no dentro de la notación: la línea de arriba es
            // la suya y meterle controles la cambiaría. Es la misma razón
            // por la que el descanso sugerido vive aquí.
            if (Vocabulario.de(context) case final vocabulario?)
              _LasPalabrasDeLaParte(parte: parte, vocabulario: vocabulario),

            // **Qué es esta parte, para quien nunca ha tenido entrenador**
            // (hallazgo 5). La notación de arriba es una instrucción perfecta
            // para quien sabe leerla y ruido para quien no.
            //
            // Plegada: quien ya la entiende no tiene que esquivarla cada vez.
            _LaExplicacion(
              parte: parte,
              fase: fase,
              componenteAcentuado: componenteAcentuado,
            ),
          ],
        ),
      ),
    );
  }
}

/// Lo que la parte es, detrás de «¿Qué es esta parte?».
///
/// **Un diálogo sobre la pantalla, no un cajón** (016, US4). Él lo pidió así y
/// dio el motivo: «para que la atención se centre sólo en leer la explicación».
/// Un `ExpansionTile` hacía lo contrario de eso dos veces: la explicación
/// aparecía entre las demás partes, compitiendo con ellas, y la página crecía
/// debajo de quien la abría, así que al cerrarla ya no estaba donde estaba.
///
/// El FR-025 pide conservar el sitio de lectura, y un diálogo lo conserva sin
/// hacer nada: no cambia la altura de la página. Es la razón de forma, no solo
/// de atención.
class _LaExplicacion extends StatelessWidget {
  const _LaExplicacion({
    required this.parte,
    required this.fase,
    required this.componenteAcentuado,
  });

  final Parte parte;
  final FaseAtr? fase;
  final String componenteAcentuado;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;

    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: Key('explicar-${parte.tipo.name}'),
        onPressed: () => _abrir(context),
        icon: const Icon(Icons.help_outline),
        label: Text('¿Qué es esta parte?', style: textos.labelLarge),
      ),
    );
  }

  void _abrir(BuildContext context) {
    final explicacion = explicarLaParte(
      parte: parte,
      fase: fase,
      componenteAcentuado: componenteAcentuado,
    );

    showDialog<void>(
      context: context,
      builder: (context) {
        final textos = Theme.of(context).textTheme;
        final esquema = Theme.of(context).colorScheme;

        return AlertDialog(
          key: Key('dialogo-explicacion-${parte.tipo.name}'),
          title: Text(parte.tipo.nombre, style: textos.titleLarge),
          // **Desplazable.** La explicación se escribió con más detalle a
          // propósito (FR-026): hay quien lee esto sin saber qué significa un
          // término, y es aquí donde debería aprenderlo. Con más texto, un
          // diálogo de altura fija lo cortaría.
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!explicacion.seExplica)
                  Text(
                    key: Key('sin-explicacion-${parte.tipo.name}'),
                    explicacion.noSePudoExplicar!,
                    style: textos.bodyMedium,
                  )
                else ...[
                  Text(explicacion.paraQueEs, style: textos.bodyMedium),
                  if (explicacion.porQueEstaEsaSerie.isNotEmpty) ...[
                    const SizedBox(height: Espaciado.corto),
                    for (final linea in explicacion.porQueEstaEsaSerie)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: Espaciado.minimo,
                        ),
                        child: Text('· $linea', style: textos.bodySmall),
                      ),
                  ],
                  if (explicacion.comoSeSiente case final siente?) ...[
                    const SizedBox(height: Espaciado.corto),
                    Text(
                      siente,
                      style: textos.bodySmall?.copyWith(
                        color: esquema.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Entendido'),
            ),
          ],
        );
      },
    );
  }
}

/// El descanso entre repeticiones, por zona, cuando la serie no lleva salida.
///
/// **Es lo de mientras, no el destino.** Sin velocidad crítica medida no hay
/// tiempo de salida que escribir, porque escribirlo exigiría suponer a qué
/// velocidad nada; el descanso sí depende solo de la intensidad. La
/// invitación al test va una vez por sesión, arriba, no en cada parte.
class _ElDescansoSugerido extends StatelessWidget {
  const _ElDescansoSugerido({required this.parte});

  final Parte parte;

  @override
  Widget build(BuildContext context) {
    // Una zona, una entrada, en el orden de la metodología y no en el de
    // aparición: `A1 · A2 · AT` se lee; `AT · A1 · A2` no.
    final porZona = <Zona, Duration>{};
    for (final serie in parte.series) {
      final descanso = descansoSugeridoDe(serie);
      if (descanso == null) continue;

      // **Las zonas de los tramos también.** Una compuesta puede no tener zona
      // propia —`4x50 (25A3 + 25A1)` no la tiene— y con `serie.zona` sola esta
      // parte se quedaba sin su línea de descanso y esfuerzo: la nadadora leía
      // los metros y no a qué esfuerzo hacerlos, que es justo lo que él dejó en
      // pie el 2026-12-09 al cerrar los ritmos.
      for (final aporte in serie.repartoPorZona) {
        final zona = aporte.zona;
        if (zona != null) porZona[zona] = descanso;
      }
    }
    if (porZona.isEmpty) return const SizedBox.shrink();

    // **El descanso y el esfuerzo, juntos y en la misma línea.** Son las dos
    // cosas que el entrenador dejó en pie el 2026-12-09 cuando cerró los
    // ritmos por categoría: cuánto se para y a qué esfuerzo se hace. Una sin
    // la otra no dice lo bastante — treinta segundos de pausa no significan
    // nada si no se sabe de qué se descansa.
    final enOrden = Zona.values.where(porZona.containsKey);
    final lineas = enOrden.map((zona) {
      final esfuerzo = esfuerzoDe(zona);
      return '${zona.abreviatura}: ${esfuerzo.comoSeLee}, '
          'descansa ${_segundos(porZona[zona]!)}';
    });

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final linea in lineas)
            Text(linea, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  /// `20"`, `1'30"`: como él los escribe.
  static String _segundos(Duration d) {
    if (d.inSeconds < 60) return '${d.inSeconds}"';
    final resto = d.inSeconds % 60;
    return resto == 0 ? "${d.inMinutes}'" : '${d.inMinutes}\'$resto"';
  }
}

/// Una línea de la parte: la cifra, y los nombres debajo si vale por varias.
///
/// **Es como él la escribe** (016, US3): `8×50 TEC A1` y debajo los cuatro
/// ejercicios, en vez de cuatro líneas que repiten la misma cifra para decir
/// cuatro nombres.
///
/// Una línea de una sola serie se escribe **exactamente como antes**, con el
/// renderizador de la 002. Lo que esta feature cambia es qué pasa cuando hay
/// varias iguales seguidas; todo lo demás se queda igual.
class _UnaLinea extends StatelessWidget {
  const _UnaLinea({super.key, required this.linea, required this.renderizador});

  final LineaDeParte linea;
  final Renderizador renderizador;

  @override
  Widget build(BuildContext context) {
    final notacion = Tipografia.notacion(
      Theme.of(context).textTheme.bodyLarge ?? const TextStyle(),
    );

    // Una sola serie: lo de siempre, sin tocar nada.
    // **Cada línea lleva su propio mínimo de área pulsable.**
    //
    // Antes de esta feature el bloque entero era UN `SelectableText` dentro de
    // un `ConstrainedBox`, así que el mínimo lo recibía ese único texto. Al
    // partir el bloque en una línea por tirada, el `ConstrainedBox` de fuera
    // estira la columna y no a cada hijo: el cerrojo V6 encontró dos objetivos
    // de 304×44 donde pide 48.
    //
    // Son los mismos 4 px que el comentario de arriba ya contaba para las
    // partes de una sola línea. La diferencia es que ahora hay más líneas a
    // las que les pasa.
    if (linea.nombres.isEmpty) {
      return ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: Espaciado.areaPulsableMinima,
        ),
        child: SelectableText(
          renderizador.serie(linea.series.single),
          style: notacion,
        ),
      );
    }

    final zona = linea.zona;

    // **Un solo texto de dos líneas, con un solo estilo.**
    //
    // Lo primero que escribí fueron dos `SelectableText` apilados, la cifra
    // arriba y los nombres debajo en gris pequeño. El cerrojo V6 de la 005
    // lo tumbó: un `SelectableText` responde a la pulsación larga, así que
    // es un objetivo táctil y tiene que medir 48. Dos textos eran dos
    // objetivos de 22, y envolver cada uno a 48 haría que una línea
    // colapsada midiera 96 —más que las cuatro líneas que vino a
    // sustituir—. Colapsar no habría ahorrado nada.
    //
    // `SelectableText.rich` resolvía eso, y rompía otras tres pruebas: con
    // el constructor `.rich`, `data` es nulo, y tanto el cerrojo de cifras
    // tabulares como el de esta feature leen `data` para saber qué hay en
    // pantalla.
    //
    // Así que esto: una cadena de dos líneas y el estilo de la notación
    // para las dos. **El gris pequeño era mi añadido, no lo que él pidió** —
    // pidió `8×50 TEC E` y debajo los cuatro ejercicios—, y de paso FR-013
    // queda más limpio: un tamaño en vez de dos.
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: Espaciado.areaPulsableMinima,
      ),
      // **La etiqueta es la suya, y la zona va donde siempre: entre
      // paréntesis.** Lo primero que escribí fue `8×50 TEC A1`, que pone la
      // zona donde su notación pone el estilo; el glosario de la 002 dice que
      // `TEC L` es Libre y `TEC E` Espalda. Una pantalla que inventa
      // notación se lee bien y dice otra cosa.
      child: SelectableText(
        '${linea.repeticiones}×${linea.distancia} '
        '${linea.etiquetaTecnica ?? 'TEC'}'
        '${zona == null ? '' : ' (${zona.abreviatura})'}'
        '\n${_elReparto(linea)}',
        style: notacion,
      ),
    );
  }
}

/// Lo que a cada ejercicio le toca, en la forma que él pidió.
///
/// **Antes esto era `nombres.join(' · ')`**, que enumeraba los ejercicios
/// sin decir cuánto le toca a cada uno. Con el conteo de la línea ya
/// corregido, enumerarlos a secas dejaría a quien la lee repartiendo doce
/// repeticiones entre tres ejercicios a ojo.
///
/// Sus palabras: «se le pueden dar 2x25 a cada ejercicio y decir 6x25 y
/// entre paréntesis decir 2: así, 2: así y 2: así».
///
/// Va en la **segunda línea del mismo texto**, no en un texto aparte: el
/// cerrojo V6 de la 005 tumbó dos `SelectableText` apilados porque cada uno
/// es un objetivo táctil de 48 px y la línea colapsada mediría 96, más que
/// las cuatro líneas que vino a sustituir.
String _elReparto(LineaDeParte linea) => linea.repartos
    .map((reparto) => '${reparto.repeticiones}: ${reparto.nombre}')
    .join('  ');

/// Con qué contestar qué significa una palabra.
///
/// Las dos casas que hacen falta para enrutar, juntas en un valor para no
/// arrastrar dos parámetros por media pantalla.
///
/// **Se instala una vez arriba y la sesión lo encuentra sola**, y la razón
/// es un fallo que las pruebas no vieron y el recorrido sí. La primera
/// versión lo pasaba por parámetro, las pruebas construían
/// [SesionEnLectura] a mano con él puesto, y todas pasaban — pero [abrir]
/// y [abrirSuperpuesta], que es por donde entra la app de verdad, no lo
/// pasaban. **La puerta estaba construida y nadie la abría**, que es
/// exactamente el defecto que esta feature vino a corregir, repetido un
/// piso más arriba. Con un [InheritedWidget] los cuatro sitios lo tienen
/// sin que ninguno tenga que acordarse.
class Vocabulario extends InheritedWidget {
  const Vocabulario({
    super.key,
    required this.glosario,
    required this.biblioteca,
    required super.child,
  });

  final Glosario glosario;
  final Biblioteca biblioteca;

  /// Lo vuelve a instalar dentro de una ruta nueva.
  ///
  /// **Una ruta empujada no ve lo que hay debajo del Navigator**, y eso
  /// costó un segundo intento. El vocabulario se instala donde está la
  /// Biblioteca ya cargada, que es dentro del `home` del MaterialApp, o
  /// sea **debajo** del Navigator; una ruta que `push` crea cuelga del
  /// Navigator, así que mira hacia arriba y no lo encuentra. Las pruebas no
  /// lo vieron porque ahí el vocabulario envuelve al MaterialApp entero.
  ///
  /// Así que se captura en el contexto que abre —que sí está debajo— y se
  /// vuelve a poner dentro de la ruta. Sin vocabulario arriba devuelve el
  /// hijo tal cual, y entonces no se ofrece preguntar.
  static Widget reinstalar(BuildContext context, {required Widget child}) {
    final vocabulario = de(context);
    if (vocabulario == null) return child;
    return Vocabulario(
      glosario: vocabulario.glosario,
      biblioteca: vocabulario.biblioteca,
      child: child,
    );
  }

  /// El vocabulario instalado arriba, o nulo si no hay ninguno.
  ///
  /// Nulo no ofrece preguntar, y es a propósito: la misma cautela con la
  /// que la 024 apaga una acción cuando no hay dónde terminarla.
  static Vocabulario? de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Vocabulario>();

  @override
  bool updateShouldNotify(Vocabulario anterior) =>
      glosario != anterior.glosario || biblioteca != anterior.biblioteca;
}

/// Las palabras de una parte, cada una preguntable.
class _LasPalabrasDeLaParte extends StatelessWidget {
  const _LasPalabrasDeLaParte({required this.parte, required this.vocabulario});

  final Parte parte;
  final Vocabulario vocabulario;

  @override
  Widget build(BuildContext context) {
    final terminos = terminosDe(parte);
    if (terminos.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: Espaciado.corto),
      child: Wrap(
        spacing: Espaciado.corto,
        runSpacing: Espaciado.corto,
        children: [
          for (final termino in terminos)
            ActionChip(
              key: Key('que-significa-$termino'),
              avatar: const Icon(Icons.help_outline, size: 16),
              label: Text(termino),
              onPressed: () => _preguntar(context, termino),
            ),
        ],
      ),
    );
  }

  void _preguntar(BuildContext context, String termino) {
    final respuesta = significadoDe(
      termino,
      glosario: vocabulario.glosario,
      biblioteca: vocabulario.biblioteca,
    );
    showDialog<void>(
      context: context,
      builder: (_) => _QueSignifica(termino: termino, respuesta: respuesta),
    );
  }
}

/// La respuesta: lo que se sabe, o que no está escrito.
///
/// **Nunca compone una definición.** Es el principio IV y es la regla R3 que
/// la 002 ya escribió: un término que no está se pregunta, no se supone. Lo
/// que sí se sabe —cómo se hace, la etiqueta desplegada— se enseña
/// **etiquetado como lo que es**, para que nadie lo lea como el significado
/// que falta.
class _QueSignifica extends StatelessWidget {
  const _QueSignifica({required this.termino, required this.respuesta});

  final String termino;
  final SignificadoDeTermino respuesta;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text(termino),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: switch (respuesta) {
          SignificadoEncontrado(:final familia, :final queEs) => [
            Text(familia.nombre, style: estilo.labelSmall),
            const SizedBox(height: Espaciado.corto),
            Text(queEs, key: Key('significado-de-$termino')),
          ],
          SinSignificadoTodavia(:final familia, :final comoSeHace) => [
            Text(familia.nombre, style: estilo.labelSmall),
            const SizedBox(height: Espaciado.corto),
            Text(
              'Todavía no está explicado qué quiere decir «$termino».',
              key: Key('sin-significado-$termino'),
            ),
            if (comoSeHace.isNotEmpty) ...[
              const SizedBox(height: Espaciado.normal),
              Text('Lo que sí está escrito:', style: estilo.labelSmall),
              Text(comoSeHace),
            ],
          ],
          NoEsUnTermino() => [
            Text(
              '«$termino» no es una palabra del vocabulario.',
              key: Key('sin-significado-$termino'),
            ),
          ],
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}
