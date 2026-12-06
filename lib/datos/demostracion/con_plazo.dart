/// El catálogo y el mes, **con plazo** (feature 013, FR-024).
///
/// ## Por qué existe este envoltorio
///
/// El SDK de Firestore **no lanza cuando no hay red**: acepta la operación y
/// deja el Future abierto. Un `catch` no atrapa un Future que no termina, así
/// que el único cerrojo es un plazo. Eso ya está escrito tres veces en el
/// proyecto —`lo_que_haya.dart`, `RegistrosDeLasDosPartes`,
/// `PeticionesDeLasDosPartes`— y las tres veces vive en la capa de datos.
///
/// Aquí también, y no en `EstadoNadador`, por una razón concre: el cerrojo de
/// la feature 003 —`nada_de_la_red_le_llega_test.dart`— prohíbe que la palabra
/// `timeout` aparezca en `lib/ui/nadador`, y tenía razón. Un plazo es
/// fontanería, y la fontanería no vive en la carpeta de lo que ella lee. El
/// primer intento puso los plazos en el estado de la pantalla y el cerrojo lo
/// cazó en el acto.
///
/// ## Lo que hace con cada fallo, y por qué cada uno es distinto
///
/// - **`catalogoDe`** devuelve [NoSePudoLeer]. No lanza, porque el tipo ya
///   tiene un caso para esto y confundirlo con «no hay» es el defecto que este
///   proyecto pagó cuatro veces.
/// - **`elMioDe`** lanza [SinRespuestaDelServidor]. Nunca devuelve nulo: nulo
///   significa «no tiene mes», y decirlo sin haber podido mirar le ofrecería un
///   segundo mes a quien ya tiene uno (garantía D4).
/// - **`guardarElMes`** lanza [SinRespuestaDelServidor], y ahí es donde más
///   vale: la escritura puede estar en la cola del SDK y llegar más tarde, así
///   que lo único cierto es que **no se sabe**. Es una tercera respuesta y no
///   un fallo (FR-024).
library;

import 'dart:async';

import 'package:natacion_app/dominio/demostracion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

/// Cuánto se le espera al servidor en el mes de demostración.
///
/// Más que los cinco segundos de una lectura cualquiera, y a propósito: elegir
/// el mes es una escritura de hasta cuarenta y un documentos que solo ocurre
/// una vez en la vida de su cuenta, y rendirse pronto aquí la mandaría a
/// repetir la única operación que no se puede repetir.
const Duration loQueSeEsperaAlElegir = Duration(seconds: 10);

class DemostracionConPlazo implements RepositorioDemostracion {
  const DemostracionConPlazo(
    this._dentro, {
    this.espera = loQueSeEsperaAlElegir,
  });

  final RepositorioDemostracion _dentro;
  final Duration espera;

  @override
  Future<CatalogoDeDemostracion> catalogoDe(Categoria categoria) async {
    try {
      return await _dentro.catalogoDe(categoria).timeout(espera);
    } on TimeoutException {
      // El tercer caso del sellado, que existe justo para esto.
      return const NoSePudoLeer(
        'El servidor no contestó a tiempo al pedirle el catálogo.',
      );
    }
  }

  @override
  Future<MesDeDemostracion?> elMioDe(String nadadorId) async {
    try {
      return await _dentro.elMioDe(nadadorId).timeout(espera);
    } on TimeoutException {
      throw const SinRespuestaDelServidor(
        'No se pudo averiguar si ya tiene mes.',
      );
    }
  }

  @override
  Future<void> guardarElMes(MesDeDemostracion mes) async {
    try {
      return await _dentro.guardarElMes(mes).timeout(espera);
    } on TimeoutException {
      throw const SinRespuestaDelServidor('No se supo si su elección llegó.');
    }
  }
}
