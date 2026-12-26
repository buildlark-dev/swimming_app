/// Ayudas de las pruebas de la cita presencial.
library;

import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/dominio/presencial/citas_presenciales.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

/// El doble del puerto. **Anota lo que se le pidió** para que una prueba pueda
/// afirmar sobre la llamada y no solo sobre el resultado.
class CitasDeMentira implements CitasPresenciales {
  CitasDeMentira({this.dejaSostener = true, this.dejaTrasladar = true});

  /// Qué contesta la regla a sostener. **Falso = alguien llegó primero.**
  bool dejaSostener;
  bool dejaTrasladar;

  final List<String> loQueSePidio = <String>[];
  List<HoraAbierta> horas = <HoraAbierta>[];

  /// La cita que el puerto devuelve al releerla, **por id de FICHA**.
  ///
  /// La clave es el `nadadorId`, no el uid de la cuenta, y eso importa: para
  /// quien se dio de alta sola los dos valen igual, y para una ficha que creó
  /// el entrenador NO. Un doble con una sola cita indexada por cualquier cosa
  /// dejaría pasar una prueba que confunde los dos.
  Map<String, CitaPresencial> citasPorFicha = <String, CitaPresencial>{};

  @override
  Future<List<HoraAbierta>> horasAbiertas(DateTime desde, DateTime hasta) async {
    loQueSePidio.add('horasAbiertas');
    return horas;
  }

  @override
  Future<void> abrirUnaHora(HoraAbierta hora) async {
    loQueSePidio.add('abrirUnaHora:${hora.id}');
    horas = [...horas, hora];
  }

  @override
  Future<void> retirarUnaHora(String horaId) async {
    loQueSePidio.add('retirarUnaHora:$horaId');
  }

  @override
  Future<bool> sostenerLaHora(
    String horaId,
    String nadadorId,
    DateTime hasta,
  ) async {
    loQueSePidio.add('sostenerLaHora:$horaId:$nadadorId');
    return dejaSostener;
  }

  @override
  Future<CitaPresencial?> confirmarLaCita(
    String horaId,
    String nadadorId,
  ) async {
    loQueSePidio.add('confirmarLaCita:$horaId');
    return unaCita(horaId: horaId, nadadorId: nadadorId);
  }

  @override
  Future<void> soltarLaHora(String horaId) async {
    loQueSePidio.add('soltarLaHora:$horaId');
  }

  @override
  Future<bool> trasladarLaCita(String citaId, String aHoraId) async {
    loQueSePidio.add('trasladarLaCita:$citaId:$aHoraId');
    return dejaTrasladar;
  }

  @override
  Future<void> devolverElDinero(String citaId) async {
    loQueSePidio.add('devolverElDinero:$citaId');
  }
  @override
  Future<CitaPresencial?> laCitaDe(String nadadorId) async {
    loQueSePidio.add('laCitaDe:$nadadorId');
    return citasPorFicha[nadadorId];
  }
}

HoraAbierta unaHora({
  String id = 'h-uno',
  DateTime? empiezaEn,
  String? lugar,
  int? centavosCotizados,
  DateTime? sostenidaHasta,
  String? sostenidaPor,
  String? reservadaPor,
}) =>
    HoraAbierta(
      id: id,
      empiezaEn: empiezaEn ?? DateTime(2026, 12, 30, 10),
      lugar: lugar ?? piscinaDeSiempre,
      centavosCotizados: centavosCotizados ?? sueloDeLaSesionPresencial + 15000,
      sostenidaHasta: sostenidaHasta,
      sostenidaPor: sostenidaPor,
      reservadaPor: reservadaPor,
    );

CitaPresencial unaCita({
  String id = 'c-uno',
  String horaId = 'h-uno',
  String nadadorId = 'u-ana',
  int? centavosPagados,
  String? lugar,
  bool yaSeTraslado = false,
  DateTime? devueltaEn,
}) =>
    CitaPresencial(
      id: id,
      horaId: horaId,
      nadadorId: nadadorId,
      centavosPagados: centavosPagados ?? sueloDeLaSesionPresencial + 15000,
      lugar: lugar ?? piscinaDeSiempre,
      yaSeTraslado: yaSeTraslado,
      devueltaEn: devueltaEn,
    );
