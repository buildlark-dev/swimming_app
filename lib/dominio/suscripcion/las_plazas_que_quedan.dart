/// Cuántas plazas quedan en un nivel con cupo (021, FR-013 / D4).
///
/// ## Esto es DIVULGACIÓN, no ejecución, y la diferencia importa
///
/// **El cupo ya se hace cumplir y no se toca.** `otorgarLaSuscripcion` lee
/// `cupos/{nivel}.ocupadas` dentro de una transacción, lo compara con `plazas`
/// de la fuente única y niega con `cupoLleno`; la negativa llega a la familia y
/// la FR-015 se respeta porque la comprobación se salta al renovar.
///
/// La spec de esta feature llegó a afirmar que Premium se podía vender por
/// encima de su cupo. **Era falso**, y medirlo cambió la pregunta: lo que falta
/// no es la ejecución, es que nadie lee ese conteo desde el cliente, así que
/// ninguna pantalla dice cuántas plazas quedan y una familia se entera de que
/// Premium está lleno al llegar a la página de pago.
///
/// El principio VI pide que lo que incluye un nivel se muestre completo ANTES de
/// pedir datos de pago, y que un nivel no se pueda comprar es lo más completo
/// que hay que decir sobre él.
library;

import 'package:natacion_app/dominio/suscripcion/niveles.dart';

abstract class LasPlazasQueQuedan {
  /// Cuántas quedan en [nivel], o nulo si no tiene cupo.
  ///
  /// **Nulo es también lo que devuelve una lectura fallida, y eso está
  /// decidido**: un nulo no cierra ninguna venta, porque `_lleno` devuelve
  /// falso con nulo y su razón escrita sigue en pie —«cerrar la venta por un
  /// dato que no se tiene sería tan inventado como abrirla»—. Lo que un nulo sí
  /// hace es callar: no se enseña un número que nadie ha contado.
  Future<int?> cuantasQuedanEn(ClaveDeNivel nivel);
}
