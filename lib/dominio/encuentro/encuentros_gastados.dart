/// Cuántos encuentros del mes se ha gastado (021).
library;

/// El puerto del conteo.
///
/// **Misma forma que `contarMesesGastados`, casa distinta.** La forma se
/// reutiliza porque está probada: un identificador, un sello del servidor y una
/// ventana. La colección no, porque un encuentro no es un mes gastado de cuota
/// de vídeo, y compartirla haría que `contarMesesGastados` contestara dos
/// preguntas —que es la segunda casa que la 020 gastó una feature entera en
/// quitar.
abstract class EncuentrosGastados {
  /// Cuántos ha gastado en la ventana.
  ///
  /// La ventana es la del mes de la PLAZA (I20), y el apunte lleva ese mes
  /// copiado de `empiezaEn`, que escribió el entrenador y vive en Firestore.
  /// **Ninguna hora escrita por el dispositivo entra en el conteo**: un reloj
  /// adelantado la pondría donde quisiera (FR-022 de la 020).
  Future<int> cuantosGastoEn(String nadadorId, DateTime desde, DateTime hasta);

  /// Apunta que una plaza gastó su encuentro del mes.
  ///
  /// Lleva el identificador de la plaza, que es **lo que impide que el mismo
  /// encuentro gaste dos meses** (I18).
  Future<void> anotarQueSeGasto({
    required String nadadorId,
    required String plazaId,
    required DateTime mes,
  });

  /// Quita el apunte, porque soltó con antelación y no recibió nada.
  ///
  /// **Lleva el identificador de la plaza y no solo el del nadador**: sin él,
  /// soltar una plaza borraría cualquier apunte del mes, incluido el de otro
  /// encuentro que sí recibió.
  Future<void> devolverElEncuentro({
    required String nadadorId,
    required String plazaId,
  });
}

