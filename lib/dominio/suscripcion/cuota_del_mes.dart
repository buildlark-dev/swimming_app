/// Cuántos vídeos le quedan este mes (feature 020, US3).
///
/// **No se reinicia nada, y eso es una decisión** (research D2). La cuota se
/// deriva en el momento de preguntar: el nivel dice cuántos da, los apuntes de
/// meses gastados dicen cuántos se usaron en el periodo que corre, y la resta
/// es la respuesta. Es la misma forma con la que la 013 cerró el mes de
/// demostración y la 019 el vencimiento de un vídeo —el reloj decide y no
/// corre nada—, y aquí vale por el mismo motivo: contestar una pregunta sobre
/// el estado nunca necesitó que nada corriera.
///
/// Lo que sí necesita que algo corra es **mover dinero**, y por eso la
/// renovación es la primera tarea programada del proyecto. Son dos mecanismos
/// distintos y no se mezclan: si la tarea no corre, nadie cobra; la cuota se
/// sigue contestando bien.
///
/// ## El periodo sale de la SUBIDA, no de la visualización
///
/// FR-018, y la razón es de quién es cada cosa: subir es de ella y ver es de
/// él. Medir su cuota con el reloj de él haría que una visualización tardía
/// —un vídeo subido el 30 y visto el 2— le costara un vídeo del mes
/// siguiente. La invariante I4 de la 019, que impide marcar `vistoEn` dos
/// veces, existe escrita con esta feature por nombre; esto es la otra mitad.
library;

import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/dominio/suscripcion/suscripcion.dart';

/// En qué mes del periodo pagado cae [cuando].
///
/// **Un plan anual mide por mes**, no entrega doce vídeos de golpe (decisión
/// del entrenador del 2026-12-23). Por eso el periodo de la cuota se cuenta en
/// meses desde que empezó la suscripción y no coincide con el ciclo de cobro:
/// un plan anual tiene un cobro y doce periodos de cuota.
///
/// El identificador lleva el arranque de la suscripción además del índice,
/// para que renovar no haga que el mes 1 del periodo nuevo se confunda con el
/// mes 1 del anterior.
String periodoDeLaCuota(Suscripcion suscripcion, DateTime cuando) {
  final desde = suscripcion.comienza;
  var meses =
      (cuando.year - desde.year) * 12 + (cuando.month - desde.month);
  if (cuando.day < desde.day) meses -= 1;
  if (meses < 0) meses = 0;
  final arranque =
      '${desde.year.toString().padLeft(4, '0')}-'
      '${desde.month.toString().padLeft(2, '0')}-'
      '${desde.day.toString().padLeft(2, '0')}';
  return '$arranque+$meses';
}

/// Cuándo empieza el mes siguiente de cuota.
///
/// Hace falta porque decirle «se te acabó» sin decirle cuándo vuelve no es una
/// respuesta: la deja sin saber si son dos días o treinta (FR-020).
DateTime comienzoDelProximoMes(Suscripcion suscripcion, DateTime cuando) {
  final desde = suscripcion.comienza;
  final actual = int.parse(periodoDeLaCuota(suscripcion, cuando).split('+')[1]);
  return DateTime(
    desde.year,
    desde.month + actual + 1,
    desde.day,
    desde.hour,
    desde.minute,
  );
}

/// Desde cuándo y hasta cuándo corre el mes de cuota que contiene [cuando].
///
/// **Es lo que hace comprobable el FR-022.** Los dos extremos se derivan de
/// `comienza`, que lo escribió el servidor, y el conteo filtra los apuntes por
/// su sello del servidor. Cambiar el reloj del teléfono no mueve ninguna de
/// las dos cosas: ni cuál es el mes, ni qué apuntes caen dentro.
({DateTime desde, DateTime hasta}) ventanaDelPeriodo(
  Suscripcion suscripcion,
  DateTime cuando,
) {
  final inicio = suscripcion.comienza;
  final indice =
      int.parse(periodoDeLaCuota(suscripcion, cuando).split('+')[1]);
  return (
    desde: DateTime(
      inicio.year,
      inicio.month + indice,
      inicio.day,
      inicio.hour,
      inicio.minute,
    ),
    hasta: DateTime(
      inicio.year,
      inicio.month + indice + 1,
      inicio.day,
      inicio.hour,
      inicio.minute,
    ),
  );
}

/// Lo que le queda de cuota, y lo que eso significa en pantalla.
class CuotaDelMes {
  const CuotaDelMes({
    required this.incluidos,
    required this.gastados,
    required this.proximoMes,
  });

  /// Cuántos da su nivel. Sale de la fuente única y de ningún otro sitio.
  final int incluidos;

  /// Cuántos se han contado en el periodo que corre.
  final int gastados;

  /// Cuándo empieza el mes siguiente.
  final DateTime proximoMes;

  /// Cuántos le quedan. Nunca negativo.
  int get quedan => incluidos - gastados < 0 ? 0 : incluidos - gastados;

  /// Si su nivel incluye alguna.
  ///
  /// **Donde no hay nada que decir no hay marca**: una nadadora del nivel
  /// gratuito no tiene cuota que gastar, así que no se le enseña ni cuánta le
  /// queda ni que se le acabó. Lo que se le enseña es qué incluye un nivel de
  /// pago.
  bool get tieneCuota => incluidos > 0;

  /// Si se acabó. **Excluyente con [quedan] mayor que cero** a propósito: son
  /// las dos caras de lo mismo y la pantalla no puede enseñar las dos.
  bool get seAgoto => tieneCuota && quedan == 0;
}

/// Lo que le queda, derivado al preguntar.
///
/// [gastadosEnElPeriodo] son los apuntes del periodo que corre, contados **de
/// Firestore y nunca del bucket** (I9): Firestore es la única autoridad sobre
/// si un vídeo existe, que es la regla que la 019 fijó y esta feature hereda
/// sin tocarla.
///
/// Una suscripción vencida entrega lo del nivel gratuito (I5), así que su
/// cuota es cero y no se le enseña ninguna marca de cuota: lo que se le enseña
/// es que el periodo acabó y que todo lo suyo sigue ahí.
CuotaDelMes cuotaDelMes({
  required Suscripcion? suscripcion,
  required int gastadosEnElPeriodo,
  required DateTime ahora,
}) {
  if (suscripcion == null) {
    return CuotaDelMes(
      incluidos: niveles[ClaveDeNivel.gratis]!.videosAlMes,
      gastados: 0,
      proximoMes: ahora,
    );
  }
  return CuotaDelMes(
    incluidos: suscripcion.nivelEntregadoA(ahora).videosAlMes,
    gastados: gastadosEnElPeriodo,
    proximoMes: comienzoDelProximoMes(suscripcion, ahora),
  );
}
