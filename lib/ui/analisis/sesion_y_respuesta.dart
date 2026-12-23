/// Una sesión y lo que la nadadora contestó, **en dos bloques con nombre**.
///
/// Es el principio VIII en la pantalla: lo programado —metros, objetivos, la
/// zona— es carga **externa**; lo que ella contestó —si la hizo, el esfuerzo
/// percibido, lo que escribió— es carga **interna**. Van etiquetados y
/// separados, y no hay ninguna cifra sacada de los dos.
///
/// **Lo que aquí no hay, y es lo importante**: ningún número derivado del par.
/// Ni metros por RPE, ni una «carga de la sesión», ni un color que resuma las
/// dos cosas en una. El tipo que llega aquí tampoco puede dárselo
/// —`RespuestaASesion` no tiene ningún miembro que mire a los dos—, así que
/// para romper esto habría que escribir la multiplicación aquí mismo, y hay
/// una prueba leyendo esta fuente.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/analisis/respuesta_a_sesion.dart';
import 'package:natacion_app/ui/componentes/aviso.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class SesionYRespuesta extends StatelessWidget {
  const SesionYRespuesta({
    super.key,
    required this.respuesta,
    this.alMarcarVista,
    this.alVerVideo,
    this.huboVideoYYaNoEsta = false,
    this.marca = MarcaDeSesion.ninguna,
  });

  final RespuestaASesion respuesta;

  /// Marcar vista la pregunta de esta sesión. Nulo cuando no hay ninguna, o
  /// cuando no hay servidor donde escribirlo.
  final VoidCallback? alMarcarVista;

  /// Abrir el vídeo que ella adjuntó (feature 019).
  ///
  /// Nulo cuando no hay con qué abrirlo, y entonces el control no se ofrece:
  /// un botón que no hace nada es peor que ningún botón.
  final VoidCallback? alVerVideo;

  /// Si hubo un vídeo aquí y ya no está: venció, o se destruyó.
  ///
  /// **Lo decide quien lee, no esta fila.** La fila no puede distinguir «nunca
  /// hubo» de «ya no hay» mirando un campo nulo, y confundirlos haría que una
  /// petición sin vídeo dijera que el suyo se borró.
  ///
  /// Vencido y destruido se dicen con la **misma frase** a propósito: para
  /// ella la diferencia no existe —no lo puede ver— y nombrarla solo contaría
  /// cómo está construido por dentro.
  final bool huboVideoYYaNoEsta;

  /// Si esta sesión es la que encabeza, y en calidad de qué (FR-005).
  ///
  /// **La fila no lo decide comparando fechas.** Se lo dice la lectura, que lo
  /// saca de la misma regla que le dice al nadador qué le toca hoy; compararlo
  /// aquí sería una segunda regla, que es lo que el FR-003 prohíbe.
  final MarcaDeSesion marca;

  @override
  Widget build(BuildContext context) {
    final sesion = respuesta.sesion;
    final id = sesion.id ?? '';
    final texto = Theme.of(context).textTheme;
    final colores = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: Espaciado.normal),
      child: Tarjeta(
        key: Key('sesion-y-respuesta-$id'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(cuando(sesion.fecha), style: texto.titleSmall),
                ),
                if (marca != MarcaDeSesion.ninguna) ...[
                  const SizedBox(width: Espaciado.corto),
                  _LaMarca(marca: marca, id: id, color: colores.primary),
                ],
              ],
            ),
            const SizedBox(height: Espaciado.corto),

            // --- Carga externa: lo que él programó -----------------------
            Text('Lo programado', style: texto.labelMedium),
            Text(
              key: Key('lo-programado-$id'),
              _loProgramado(),
              style: texto.bodyMedium,
            ),
            if (sesion.objetivoTecnico.trim().isNotEmpty)
              Text(sesion.objetivoTecnico, style: texto.bodySmall),

            const SizedBox(height: Espaciado.normal),

            // --- Carga interna: lo que ella contestó ---------------------
            Text('Lo que contestó', style: texto.labelMedium),
            Text(
              key: Key('lo-que-contesto-$id'),
              _loQueContesto(),
              style: texto.bodyMedium,
            ),
            if (_observaciones.isNotEmpty) ...[
              const SizedBox(height: Espaciado.minimo),
              Text(_observaciones, style: texto.bodySmall),
            ],

            // --- La molestia, aparte -------------------------------------
            //
            // **Aparte y no dentro de las observaciones** (FR-009). Si viviera
            // en el texto libre, encontrarla dependería de que alguien leyera
            // todas las observaciones de todas las sesiones.
            //
            // Tono `cuidado` y no `error`: el tema ya lo dejó decidido —«tiene
            // que encontrarse sin leer todas las observaciones, y a la vez no
            // parecer una alarma médica»—. Pintarlo de rojo sería opinar, y el
            // principio IV no delega eso.
            if (respuesta.tieneMolestia) ...[
              const SizedBox(height: Espaciado.normal),
              Aviso(
                tono: TonoDeAviso.cuidado,
                titulo: 'Contó una molestia',
                mensaje: respuesta.registro!.molestia!.descripcion,
                claveDelMensaje: Key('molestia-en-$id'),
                detalles: [
                  if (respuesta.registro!.molestia!.zonaDelCuerpo
                      .trim()
                      .isNotEmpty)
                    Text(respuesta.registro!.molestia!.zonaDelCuerpo),
                ],
              ),
            ],

            // --- Lo que preguntó -----------------------------------------
            //
            // **Aquí, donde él ya está leyendo** (FR-017). No en una bandeja
            // aparte: una pregunta sobre una sesión se entiende al lado de la
            // sesión, y una bandeja sería un sitio más que hay que acordarse
            // de abrir.
            //
            // Lo único que él escribe es «la vi». No hay campo de respuesta:
            // eso fue la aclaración Q2, y contesta en la piscina.
            if (respuesta.peticion != null) ...[
              const SizedBox(height: Espaciado.normal),
              Text('Te preguntó', style: texto.labelMedium),
              Text(
                key: Key('pregunto-en-$id'),
                respuesta.peticion!.pregunta,
                style: texto.bodyMedium,
              ),
              const SizedBox(height: Espaciado.minimo),
              if (respuesta.peticion!.laVio)
                Text(
                  key: Key('ya-la-vi-$id'),
                  'La marcaste vista',
                  style: texto.bodySmall,
                )
              else if (alMarcarVista != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: Key('marcar-vista-$id'),
                    onPressed: alMarcarVista,
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Marcar que la vi'),
                  ),
                ),

              // --- Y el vídeo, si adjuntó uno (feature 019) ----------------
              //
              // **Las dos claves son mutuamente excluyentes**: una petición
              // nunca enseña las dos. El `else if` es lo que lo garantiza, y
              // hay una prueba que lo afirma sobre las dos a la vez en lugar
              // de una por una, porque afirmarlas por separado dejaría pasar
              // el caso en que salen juntas.
              //
              // **Y donde no hay nada que marcar, no hay marca**: una petición
              // sin vídeo no enseña «sin vídeo». Eso sería contar que existe
              // algo que ella nunca pidió.
              if (respuesta.peticion!.video != null)
                Padding(
                  padding: const EdgeInsets.only(top: Espaciado.minimo),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: Key('video-de-${respuesta.peticion!.id}'),
                      onPressed: alVerVideo,
                      icon: const Icon(Icons.play_circle_outline),
                      label: const Text('Ver su vídeo'),
                    ),
                  ),
                )
              else if (huboVideoYYaNoEsta)
                Padding(
                  padding: const EdgeInsets.only(top: Espaciado.minimo),
                  child: Text(
                    key: Key('video-ya-no-se-guarda-${respuesta.peticion!.id}'),
                    'El vídeo ya no se guarda',
                    style: texto.bodySmall,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  String get _observaciones => respuesta.registro?.observaciones.trim() ?? '';

  /// Carga externa, en palabras. Solo lee la sesión.
  String _loProgramado() {
    final sesion = respuesta.sesion;
    final partes = <String>[
      '${sesion.metros} m',
      if (sesion.metrosTecnicos > 0)
        '${sesion.porcentajeTecnico.round()}% técnico',
      if (sesion.rpePrevisto != null) 'RPE previsto ${sesion.rpePrevisto}',
    ];
    return partes.join(' · ');
  }

  /// Carga interna, en palabras. Solo lee el registro.
  ///
  /// Las tres respuestas posibles se leen **distintas**, y eso es el cerrojo:
  /// «no la hizo» es un dato que ella escribió y «sin respuesta» es la
  /// ausencia de uno. Leerlos igual le enseñaría al entrenador un hueco donde
  /// hay una respuesta.
  String _loQueContesto() {
    final registro = respuesta.registro;
    if (registro == null) return 'Sin respuesta';
    if (!registro.realizada) return 'Dijo que no la hizo';

    final rpe = registro.rpePercibido;
    return rpe == null ? 'La hizo' : 'La hizo · esfuerzo percibido $rpe de 10';
  }
}

/// Una fecha como la lee el entrenador. **Con año**: una prueba de la feature
/// 009 comparaba mes y día sin año en un macrociclo que cruzaba a enero, y
/// pasaba por casualidad.
String cuando(DateTime? fecha) {
  if (fecha == null) return 'Sin fecha';
  final dia = fecha.day.toString().padLeft(2, '0');
  final mes = fecha.month.toString().padLeft(2, '0');
  return '$dia/$mes/${fecha.year}';
}

/// En calidad de qué encabeza una sesión la lista (FR-005).
///
/// Son tres y no dos: no marcar nada también es una respuesta, y es la de la
/// inmensa mayoría de las filas.
enum MarcaDeSesion {
  /// Ni la de hoy ni la próxima. Lo normal.
  ninguna,

  /// Es la de hoy, de verdad.
  esLaDeHoy,

  /// Encabeza porque es la más cercana por delante, y **no es la de hoy**.
  esLaProxima,
}

/// La marca de «hoy» o «la próxima», junto a la fecha de la fila.
///
/// **Dice lo que se sabe y nada más.** Llamar «hoy» a una sesión de dentro de
/// tres días sería afirmar algo falso, así que la próxima se nombra como lo que
/// es (principio IV).
class _LaMarca extends StatelessWidget {
  const _LaMarca({required this.marca, required this.id, required this.color});

  final MarcaDeSesion marca;
  final String id;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final (clave, palabra, icono) = switch (marca) {
      MarcaDeSesion.esLaDeHoy => ('es-la-de-hoy-$id', 'Hoy', Icons.today),
      MarcaDeSesion.esLaProxima => (
        'es-la-proxima-$id',
        'La próxima',
        Icons.event_outlined,
      ),
      MarcaDeSesion.ninguna => ('', '', Icons.circle),
    };
    if (clave.isEmpty) return const SizedBox.shrink();

    return Container(
      key: Key(clave),
      padding: const EdgeInsets.symmetric(
        horizontal: Espaciado.corto,
        vertical: Espaciado.minimo,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Espaciado.radioCorto),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 14, color: color),
          const SizedBox(width: Espaciado.minimo),
          Text(
            palabra,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
