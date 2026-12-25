/// Lo que se escribe para que la regla lo compare es la **cuenta**, no la ficha.
///
/// **Este cerrojo existe por un defecto que dejó muertas dos features enteras.**
/// La regla de `plazasDeEncuentro` y la de `horasAbiertas` comparan lo escrito
/// con `request.auth.uid`. La app mandaba el identificador de la **ficha** —el
/// `n-ana` de la nadadora—, así que la regla negaba, el adaptador traducía ese
/// «permission-denied» a `false`, el caso de uso devolvía una negativa y el HUB
/// la descartaba. La familia pulsaba «Pagar y reservar esta hora» y **no pasaba
/// nada, sin un solo mensaje**. Igual con «Reservar» en el encuentro virtual.
///
/// **Y la razón por la que ninguna prueba lo vio merece quedar escrita**, porque
/// es la forma del fallo y no un detalle: todas las pruebas de la 021 y la 022
/// escribían `nadadorId: 'u-ana'` —el **uid** metido en el hueco de la ficha— y
/// las de reglas se autenticaban como `u-ana`. Los dos lados usaban el mismo
/// valor para dos cosas distintas, así que confundirlos no costaba nada. Aquí
/// los dos valores son **distintos a propósito**: si alguien vuelve a mandar uno
/// donde va el otro, esto se cae.
///
/// La cuota sigue contándose por ficha, que es lo correcto: es de la nadadora y
/// no de la cuenta con la que entra.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/encuentro/encuentro.dart';
import 'package:natacion_app/dominio/encuentro/reservar_un_encuentro.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/dominio/presencial/pedir_una_cita.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/dominio/suscripcion/suscripcion.dart';

import 'encuentro/ayuda_encuentro.dart';
import 'presencial/ayuda_presencial.dart';

void main() {
  // **Dos valores distintos, y esa es toda la gracia.**
  const laFicha = 'n-ana';
  const laCuenta = 'uid-largo-de-firebase-de-ana';

  final ahora = DateTime(2026, 12, 24, 10);

  group('la sesión presencial escribe la cuenta', () {
    test('sostener la hora manda el id de la cuenta', () async {
      final citas = CitasDeMentira();
      final hora = HoraAbierta(
        id: 'h-libre',
        empiezaEn: ahora.add(const Duration(days: 4)),
        lugar: piscinaDeSiempre,
        centavosCotizados: sueloDeLaSesionPresencial + 15000,
      );

      await pedirUnaCita(hora: hora, cuentaId: laCuenta, citas: citas, ahora: ahora);

      expect(
        citas.loQueSePidio,
        contains('sostenerLaHora:h-libre:$laCuenta'),
        reason: 'la regla compara `sostenidaPor` con `request.auth.uid`: con '
            'el id de la ficha niega, y el botón no hace nada',
      );
      expect(
        citas.loQueSePidio.join(' '),
        isNot(contains(laFicha)),
        reason: 'si la ficha llega hasta el puerto, alguien la está mandando '
            'donde va la cuenta',
      );
    });
  });

  group('el encuentro virtual escribe la cuenta, y cuenta por ficha', () {
    Suscripcion premiumViva() => Suscripcion(
      nadadorId: laFicha,
      nivel: ClaveDeNivel.premium,
      comienza: ahora.subtract(const Duration(days: 10)),
      termina: ahora.add(const Duration(days: 20)),
      ciclo: CicloDeCobro.mensual,
    );

    test('reservar manda la cuenta, y el apunte del mes va por ficha', () async {
      final plazas = PlazasDeMentira();
      final gastados = GastadosDeMentira();
      final libre = PlazaDeEncuentro(
        id: 'p-libre',
        empiezaEn: ahora.add(const Duration(days: 3)),
        enlace: 'https://ejemplo.test/sala',
      );

      final resultado = await reservarUnEncuentro(
        nadadorId: laFicha,
        cuentaId: laCuenta,
        plazaId: 'p-libre',
        plaza: libre,
        suscripcion: premiumViva(),
        plazas: plazas,
        gastados: gastados,
        ahora: ahora,
      );

      expect(
        resultado,
        isA<SeReservoLaPlaza>(),
        reason: 'con Premium vivo y una plaza libre, tiene que reservarse',
      );
      expect(
        plazas.loQueSePidio,
        contains('reservar:$laCuenta'),
        reason: 'la regla compara `reservadaPor` con `request.auth.uid`',
      );
      expect(
        gastados.loQueSePidio.join(' '),
        contains(laFicha),
        reason: 'la cuota es de la NADADORA, no de la cuenta con la que entra: '
            'contarla por cuenta la rompería en cuanto alguien entre con otra',
      );
    });
  });
}
