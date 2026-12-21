/// FR-003 — nada de la demostración se le presenta sin decir lo que es.
///
/// **El caso que faltaba es el de mitad de mes.** `AvisoDelMesDePrueba` habla
/// la última semana y habla cuando ya terminó, y en medio se calla a propósito
/// —«un aviso pegado para siempre deja de leerse justo cuando empieza a
/// importar»—. Ese razonamiento es correcto, así que lo que falta no es otro
/// aviso: es que lo que se le enseña diga lo que es.
///
/// Las tres cosas que esta prueba fija:
///
/// 1. **Con el mes corriendo**, la marca está.
/// 2. **El control, y sin él las otras dos no medirían nada**: con el plan de
///    su entrenador mandando —y su mes todavía guardado, porque FR-035 lo
///    conserva en los cuatro casos—, la marca **no está**. Ausente, no una
///    marca que diga «no». Sin este caso, una pantalla que enseñara la marca
///    siempre pasaría las otras dos.
/// 3. **Vencido también la lleva**, porque lo que se le sigue enseñando es el
///    mes.
///
/// Y la marca se busca **por su clave**, nunca por su texto: la fase 10 de la
/// feature 023 cazó dos pruebas que medían la etiqueta, y una pasaba con el
/// cerrojo quitado porque el botón dice otra cosa mientras firma.
library;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/demostracion/con_plazo.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/que_toca_hoy.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/nadador/marca_del_mes.dart';
import 'package:natacion_app/ui/nadador/resultado_de_elegir.dart';
import 'package:provider/provider.dart';

import 'ayuda_demostracion_ui.dart';

void main() {
  final empieza = DateTime(2026, 12, 7);
  final termina = empieza.add(const Duration(days: diasDeUnMesDeDemostracion));

  /// A mitad de mes: ni la última semana ni vencido, que es donde el aviso se
  /// calla y donde esta feature tenía el hueco.
  final mitadDeMes = empieza.add(const Duration(days: 10));

  final marca = find.byKey(const Key('es-tu-mes-de-prueba'));

  /// Su estado con el mes elegido, visto desde [hoy], y con el plan de su
  /// entrenador si se le pasa uno.
  Future<EstadoNadador> suMesVistoDesde(DateTime hoy, {Plan? delEntrenador}) async {
    var ahora = empieza;
    final estado = EstadoNadador(
      sincronizador: sincronizadorQuieto(),
      reloj: () => ahora,
      demostracion: DemostracionConPlazo(
        RepositorioDemostracionMemoria(estructuras: lasTres()),
      ),
      biblioteca: bibliotecaDePruebas,
      versionMetodologia: '3.6.0',
    );
    estado.abrirComo(ella);
    conSusDias(estado);

    expect(await estado.elegirElMes(lasTres()[0]), isA<YaEsTuyo>());

    // El plan de su entrenador llega después, como en la vida: ella ya tenía
    // su mes cuando la aceptaron.
    if (delEntrenador != null) estado.abrirComo(ella, plan: delEntrenador);

    ahora = hoy;
    return estado;
  }

  /// Un plan suyo que cubre [hoy], para que gane la regla.
  Plan planQueCubre(DateTime hoy) => Plan(
    id: 'p-del-entrenador',
    nombre: 'Mesociclo 1',
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    estado: EstadoPlan.publicado,
    versionMetodologia: '3.6.0',
    microciclos: const [
      Microciclo(id: 'm1', nombre: 'Semana 1', orden: 0),
    ],
    sesiones: [
      Sesion(
        id: 's1',
        microcicloId: 'm1',
        fecha: hoy,
        objetivoTecnico: 'Técnica de brazada',
        objetivoFisiologico: 'Aerobio',
      ),
    ],
  );

  testWidgets('con el mes corriendo, lo que entrena dice que es la prueba', (
    tester,
  ) async {
    final estado = await suMesVistoDesde(mitadDeMes);

    // Primero, que el caso sea el que decimos. Sin esto la marca podría estar
    // porque sí, o faltar porque no hay mes ninguno.
    expect(
      estado.queLeTocaHoy,
      isA<ElDeDemostracion>(),
      reason: 'a mitad de mes lo que manda es el mes, o el caso no mide nada',
    );

    await montar(tester, estado, const MarcaDelMesDePrueba());

    expect(marca, findsOneWidget);
  });

  testWidgets('pero NUNCA sobre el plan de su entrenador', (tester) async {
    // **El control.** Su mes sigue guardado —FR-035 lo conserva en los cuatro
    // casos del sealed—, así que una marca que preguntara «¿tiene mes?» en vez
    // de «¿qué manda hoy?» diría que sí justo aquí.
    final estado = await suMesVistoDesde(
      mitadDeMes,
      delEntrenador: planQueCubre(mitadDeMes),
    );

    expect(
      estado.queLeTocaHoy,
      isA<ElDelEntrenador>(),
      reason: 'el plan de él tiene que estar ganando, o el control no mide',
    );
    expect(
      estado.miMes,
      isNotNull,
      reason:
          'y su mes tiene que seguir ahí, porque si no se hubiera guardado '
          'esta prueba pasaría por la razón equivocada',
    );

    await montar(tester, estado, const MarcaDelMesDePrueba());

    expect(
      marca,
      findsNothing,
      reason:
          'ausente, no una marca que diga «no»: lo que entrena es el plan de '
          'su entrenador',
    );
  });

  testWidgets('el mes vencido también dice lo que es', (tester) async {
    final estado = await suMesVistoDesde(termina.add(const Duration(days: 1)));

    expect(estado.queLeTocaHoy, isA<ElDeDemostracionVencido>());

    await montar(tester, estado, const MarcaDelMesDePrueba());

    expect(marca, findsOneWidget);
  });

  testWidgets('y al 200% de letra sigue cabiendo', (tester) async {
    // El cerrojo de la feature 005. Quien agranda la letra es justo quien
    // necesita leer esto, y este archivo tiene al lado el precedente de una
    // barra que se salía 279 píxeles por la derecha al 200%.
    final estado = await suMesVistoDesde(mitadDeMes);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: ChangeNotifierProvider<EstadoNadador>.value(
            value: estado,
            child: const Scaffold(body: MarcaDelMesDePrueba()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Primero, que esté: si no, «no se desborda» es cierto por vacío.
    expect(marca, findsOneWidget);

    expect(
      tester.takeException(),
      isNull,
      reason: 'con la letra al doble la marca no puede desbordarse',
    );

    // **Y que no esté recortada, que no es lo mismo.** Medir esto costó un
    // control: con el ancho forzado a 60 píxeles el texto se recorta **en
    // silencio** —`softWrap: false` no lanza nada— y `takeException` no se
    // entera. Una marca recortada dice «Tu mes de pr» y eso es peor que no
    // decir nada.
    final parrafo = tester.renderObject<RenderParagraph>(
      find.descendant(of: marca, matching: find.byType(Text)),
    );
    expect(
      parrafo.size.width,
      greaterThanOrEqualTo(parrafo.getMaxIntrinsicWidth(double.infinity)),
      reason: 'la palabra entera tiene que caber, no recortarse',
    );
  });

  testWidgets('quien no tiene mes no ve ninguna marca', (tester) async {
    final estado = estadoDeElla(
      demostracion: RepositorioDemostracionMemoria(estructuras: lasTres()),
    );

    expect(estado.miMes, isNull);

    await montar(tester, estado, const MarcaDelMesDePrueba());

    expect(marca, findsNothing);
  });
}
