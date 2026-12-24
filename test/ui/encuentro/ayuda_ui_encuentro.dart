/// Una plaza de pega para las pruebas de pantalla.
library;

import 'package:natacion_app/dominio/encuentro/encuentro.dart';

extension PlazaDeEncuentroDePrueba on PlazaDeEncuentro {
  static PlazaDeEncuentro unaLibre({String id = 'p-1'}) => PlazaDeEncuentro(
    id: id,
    empiezaEn: DateTime(2026, 12, 30, 15),
    enlace: 'https://meet.google.com/abc-defg-hij',
  );

  static PlazaDeEncuentro unaSostenida({String id = 'p-1'}) =>
      PlazaDeEncuentro(
        id: id,
        empiezaEn: DateTime(2026, 12, 30, 15),
        enlace: 'https://meet.google.com/abc-defg-hij',
        reservadaPor: 'u-ana',
        reservadaEn: DateTime(2026, 12, 20),
      );
}
