/// Lo que las pruebas del recorrido de la nadadora necesitan montar.
///
/// Una nadadora **que no es de nadie** —que es su estado, no un descuido—, un
/// catálogo sembrado con el doble de memoria y la pantalla que se le ofrece.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/demostracion/con_plazo.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/comunidad/membresia.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/generacion/ritmos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/sincronizacion/bandeja_salida.dart';
import 'package:natacion_app/dominio/sincronizacion/despertador.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:provider/provider.dart';

import '../../dominio/demostracion/ayuda_demostracion.dart';
import '../../dominio/notacion/ayuda_pruebas.dart';
import '../../dominio/sincronizacion/dobles_de_sincronizacion.dart';

const Nadador ella = Nadador(
  id: 'n-ana',
  nombre: 'Ana María Restrepo',
  categoria: Categoria.precompetitivo,
  // **Sin prueba objetivo y sin estilo objetivo**: una desconocida que acaba
  // de instalar la app no los tiene, y FR-009b existe por eso. Si el mes se
  // compone igual, es porque los toma de la estructura.
);

/// La biblioteca de verdad, cargada una vez.
///
/// Cargarla por prueba cuesta: son archivos de disco, y una prueba de widget
/// que la cargue cuatro veces se nota.
final Biblioteca bibliotecaDePruebas = cargarBibliotecaReal();

/// Las tres que él confirmó para precompetitivo, distintas por su acento.
List<EstructuraDeDemostracion> lasTres({
  Categoria categoria = Categoria.precompetitivo,
}) => [
  for (final (indice, acento) in ['Base aerobia', 'Técnica', 'Umbral'].indexed)
    estructuraOfrecida(
      id: 'e-${indice + 1}',
      categoria: categoria,
      componenteAcentuado: acento,
      titulo: 'Un mes de $acento',
      paraQueSirve: 'Para trabajar sobre todo $acento.',
    ),
];

EstructuraDeDemostracion estructuraOfrecida({
  required String id,
  Categoria categoria = Categoria.precompetitivo,
  String componenteAcentuado = 'Base aerobia',
  String titulo = 'Un mes de fondo',
  String paraQueSirve = 'Para aguantar más sin cansarte tanto al final.',
}) => EstructuraDeDemostracion(
  id: id,
  categoria: categoria,
  componenteAcentuado: componenteAcentuado,
  faseAtr: categoria.usaAtr ? FaseAtr.acumulacion : null,
  titulo: titulo,
  paraQueSirve: paraQueSirve,
  estiloObjetivo: Estilo.libre,
  pruebaObjetivo: '200 Libre',
  diasPorSemana: categoria.sesionesPorSemana,
  duracionSesionMinutos: duracionQueAlcanzaUi(categoria),
  confirmadaPor: 'Sebastián Gallón',
  confirmadaEn: DateTime(2026, 12, 6),
  version: 1,
  vigente: true,
  versionMetodologia: '3.6.0',
);

/// La misma cuenta que hace su pantalla: lo mínimo que el motor acepta.
int duracionQueAlcanzaUi(Categoria categoria) {
  final minutos = EstimacionDuracion(
    categoria,
  ).minutosPara(categoria.volumenPorSesion.minimo);
  return ((minutos + 4) ~/ 5) * 5;
}

Sincronizador sincronizadorQuieto() => Sincronizador(
  registros: RegistrosDeMentiraLocales(),
  bandeja: BandejaDeMentira(),
  red: RedDeMentira(),
  transporte: TransporteMudo(),
  despertador: const DespertadorQuieto(),
);

/// Sus días de entrenamiento, marcados como los marcaría ella.
///
/// Para las pruebas que montan `EstadoNadador` a mano: sin días marcados,
/// `elegirElMes` se niega, que es lo que añadió el hallazgo 10 del recorrido
/// de la PWA.
void conSusDias(
  EstadoNadador estado, {
  Categoria categoria = Categoria.precompetitivo,
}) {
  for (final dia in diasDePrueba(categoria)) {
    estado.marcarDia(dia, entrena: true);
  }
}

/// Su estado, con el doble del catálogo sembrado.
EstadoNadador estadoDeElla({
  required RepositorioDemostracionMemoria demostracion,
  DondeEsta donde = const NoHaPedido(),
  Nadador quien = ella,
  DateTime? hoy,

  /// Sus días de entrenamiento, ya marcados.
  ///
  /// **Arranca en `true` porque es lo que casi todas estas pruebas suponen**:
  /// que ella ya contestó qué días entrena y está decidiendo qué mes elegir.
  /// Sin ellos, «Elegir este» está apagado y `elegirElMes` se niega, que es
  /// exactamente lo que el hallazgo 10 del recorrido de la PWA añadió.
  ///
  /// `false` deja la pantalla como ella la ve al llegar, y es lo que usa
  /// `sus_dias_los_dice_ella_test.dart`.
  bool diasMarcados = true,
}) {
  final estado = EstadoNadador(
    sincronizador: sincronizadorQuieto(),
    reloj: () => hoy ?? DateTime(2026, 12, 7),
    // **Envuelto igual que en producción**: el plazo es del repositorio, y
    // un doble sin envolver dejaría las pruebas del caso que cuelga colgadas.
    demostracion: DemostracionConPlazo(demostracion),
    biblioteca: bibliotecaDePruebas,
    versionMetodologia: '3.6.0',
  );
  estado.abrirComo(quien);
  estado.anotarDondeEsta(donde);
  if (diasMarcados) {
    for (final dia in diasDePrueba(
      quien.categoria ?? Categoria.precompetitivo,
    )) {
      estado.marcarDia(dia, entrena: true);
    }
  }
  return estado;
}

/// Como si ella saliera de la pantalla y volviera a entrar.
///
/// Montar dos veces el mismo widget **no vuelve a llamar a `initState`**:
/// Flutter reutiliza el elemento porque el tipo y la posición no han cambiado.
/// Así que en medio se pinta otra cosa, que es lo que de verdad pasa cuando
/// ella cambia de pestaña.
Future<void> volverAEntrar(
  WidgetTester tester,
  EstadoNadador estado,
  Widget cual,
) async {
  await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
  await tester.pumpAndSettle();
  await montar(tester, estado, cual);
}

Future<void> montar(
  WidgetTester tester,
  EstadoNadador estado,
  Widget cual,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: ChangeNotifierProvider<EstadoNadador>.value(
        value: estado,
        // Dentro de una lista, que es como la enseñan las tres pantallas de
        // la nadadora. Montarla en un `Scaffold` pelado la desborda, y eso
        // sería probar un sitio en el que no vive.
        child: Scaffold(body: ListView(children: [cual])),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Toca algo que puede estar debajo del pliegue.
///
/// `tester.tap` sobre un widget fuera de la ventana calcula un desplazamiento
/// imposible y Flutter solo avisa: cinco pruebas de la pantalla del entrenador
/// pasaron en verde sin tocar nada hasta que esto se puso aquí.
Future<void> pulsar(WidgetTester tester, Finder que) async {
  await tester.ensureVisible(que);
  await tester.pumpAndSettle();
  await tester.tap(que);
  await tester.pumpAndSettle();
}

/// La fuente de un archivo **sin sus comentarios**.
///
/// Las pruebas que afirman qué no dice una pantalla tropiezan con los
/// comentarios que explican por qué no lo dice. Pasó ya una vez, con el
/// cerrojo del repositorio de Firestore.
String soloElCodigoDe(String ruta) => File(ruta)
    .readAsLinesSync()
    .where((linea) => !linea.trimLeft().startsWith('//'))
    .where((linea) => !linea.trimLeft().startsWith('///'))
    .join('\n');
