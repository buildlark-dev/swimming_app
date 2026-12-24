/// Quién sabe de plazas de encuentro (021).
library;

import 'package:natacion_app/dominio/encuentro/encuentro.dart';

/// El puerto. El adaptador vive en datos porque `cloud_firestore` necesita
/// canales de plataforma y no corre bajo `flutter test`: una pantalla que lo
/// llamara directo pondría media feature fuera de lo que las pruebas alcanzan,
/// que es exactamente cómo llegó ahí media 019.
abstract class PlazasDeEncuentro {
  /// Las plazas desde [desde] en adelante, libres u ocupadas.
  Future<List<PlazaDeEncuentro>> lasQueHay(DateTime desde);

  /// Ofrece una plaza. Solo el entrenador.
  Future<void> ofrecer(PlazaDeEncuentro cual);

  /// Sostiene una plaza para una nadadora.
  ///
  /// **Devuelve si quedó sostenida.** Falso significa que alguien llegó
  /// primero: no es un error, y **no se reintenta**. Un reintento callado
  /// convertiría «otra se te adelantó» en «tienes plaza» para quien gane una
  /// segunda ronda, que no es lo que ella pidió.
  ///
  /// Exactamente una de dos llamadas simultáneas sobre la misma plaza devuelve
  /// verdadero, y **lo decide la regla, no el cliente**.
  Future<bool> reservar({required String plazaId, required String nadadorId});

  /// Suelta una plaza sostenida.
  Future<void> soltar(String plazaId);

  /// Retira una plaza. Solo el entrenador. Si estaba sostenida, se le dice a
  /// ella (FR-009).
  Future<void> retirar(String plazaId);
}
