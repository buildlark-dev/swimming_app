/// El mes de demostración, **pasando por la puerta de consentimiento**.
///
/// **No es un tercer camino para salir del dispositivo.** Es el mismo que la
/// feature 003 montó para los registros y que la 008 reusó para las peticiones:
/// se guarda primero en el teléfono, se le pregunta a la puerta de la feature
/// 004, y lo que no puede salir se queda hasta que pueda. Montar otro mecanismo
/// duplicaría uno que ya funciona y ya está probado (principio VII).
///
/// ## Lo que decide la puerta, y lo que no
///
/// - **Guardar su mes sí pasa por la puerta** (FR-026). Con el acudiente sin
///   autorizar, el mes se compone, se guarda en su dispositivo y no sube: ni un
///   campo. Eso es SC-007, y es la razón por la que `armarElMes` es una función
///   pura del dominio y no una función del servidor.
/// - **Leer el catálogo no.** Las tres estructuras son el escaparate del
///   entrenador: leerlas no manda ningún dato suyo, y sin leerlas no se le
///   podría ofrecer nada. La puerta vigila lo que sale de ella, no lo que entra.
///
/// ## El precio, escrito a propósito (investigación D7)
///
/// Con la puerta cerrada **no hay documento en el servidor**, así que «uno y
/// solo uno por cuenta» lo hace cumplir el dispositivo, y reinstalar la app lo
/// derrota. La alternativa era mandarle la categoría de una menor al servidor
/// antes de que su acudiente autorizara nada, y eso es peor. Queda **escrito,
/// no arreglado**.
library;

import 'package:natacion_app/datos/local/demostracion_local.dart';
import 'package:natacion_app/dominio/consentimiento/puerta.dart';
import 'package:natacion_app/dominio/demostracion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

class DemostracionConPuerta implements RepositorioDemostracion {
  const DemostracionConPuerta({
    required this.servidor,
    required this.local,
    required this.puerta,
  });

  final RepositorioDemostracion servidor;
  final RepositorioDemostracionLocal local;
  final PuertaDeConsentimiento puerta;

  @override
  Future<CatalogoDeDemostracion> catalogoDe(Categoria categoria) =>
      servidor.catalogoDe(categoria);

  @override
  Future<MesDeDemostracion?> elMioDe(String nadadorId) async {
    // **Lo retenido manda cuando está.** Si su mes sigue en el dispositivo es
    // porque no ha subido, así que el servidor no lo tiene; y si subió, aquí ya
    // no está. No hay caso en el que los dos tengan algo distinto.
    final retenido = await local.elMioDe(nadadorId);
    if (retenido != null) return retenido;

    // Con la puerta cerrada no hay nada arriba que mirar, y decirlo no es
    // adivinar: nada suyo ha salido. Nulo aquí significa «no tiene mes», que es
    // la verdad (garantía D4).
    if (!await puerta.puedeSalir(nadadorId)) return null;

    return servidor.elMioDe(nadadorId);
  }

  @override
  Future<void> guardarElMes(MesDeDemostracion mes) async {
    // **Primero en su dispositivo, siempre** (garantía G1). Su mes queda a
    // salvo antes de que la red entre en juego, y sigue estándolo si la red
    // falla. Si ya tenía uno, esto lanza `YaTieneSuMes` y no se escribe nada.
    await local.guardarElMes(mes);

    if (!await puerta.puedeSalir(mes.nadadorId)) return;

    try {
      await servidor.guardarElMes(mes);
    } on YaTieneSuMes {
      // El servidor ya tenía uno, así que lo retenido es un segundo mes que no
      // debe existir: se tira, y manda el servidor.
      await local.olvidar(mes.nadadorId);
      rethrow;
    }

    // **Y el fallo de red no se traga**, a diferencia de lo que hace la bandeja
    // con un registro. La razón es FR-024: elegir el mes es una escritura que
    // solo ocurre una vez, y una elección que no llegó no puede parecer que
    // llegó. Lo suyo no se pierde —sigue en el dispositivo— y lo que la
    // pantalla le ofrece es volver a mirar.
    await local.olvidar(mes.nadadorId);
  }

  /// Sube lo retenido, si la puerta ya puede abrirse.
  ///
  /// Se llama cuando algo pudo cambiar: al volver a abrir la pantalla, o cuando
  /// el acudiente autoriza. **Sube el mes tal cual**, sin volver a componerlo:
  /// componerlo otra vez daría el mismo plan —es determinista— pero con otra
  /// fecha de inicio, y entonces lo que ella ya nadó no cuadraría.
  Future<void> subirLoRetenido(String nadadorId) async {
    final retenido = await local.elMioDe(nadadorId);
    if (retenido == null) return;

    if (!await puerta.puedeSalir(nadadorId)) return;

    try {
      await servidor.guardarElMes(retenido);
    } on YaTieneSuMes {
      await local.olvidar(nadadorId);
      rethrow;
    }

    await local.olvidar(nadadorId);
  }
}
