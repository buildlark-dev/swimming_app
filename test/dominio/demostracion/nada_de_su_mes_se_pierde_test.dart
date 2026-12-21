/// I1 de la feature 027 — nada de su mes se pierde, **y se cuenta**.
///
/// La decisión del entrenador del 2026-12-20 fue **apartar y no borrar**: el mes
/// deja de presentarse como lo que entrena, pero sigue siendo suyo y sigue
/// alcanzable. El principio V hace suyo su registro y el VI dice qué pasa al
/// vencer: solo lectura, no se borra nada.
///
/// **Se cuenta y no se mira a ojo.** «No se pierde nada» es fácil de cumplir a
/// medias —el plan sin las sesiones, las sesiones sin las series— y cada hueco
/// se descubriría el día que ella lo abra buscando justo lo que falta. Así que
/// esta prueba compara los números antes y después de que su entrenador le
/// entregue un plan, que es el momento en el que esta feature interviene.
///
/// El ciento por ciento del contenido ya lo vigila `exportar_test.dart`, que
/// cuenta sesiones, registros, cada RPE y cada observación. Lo que falta aquí
/// es que **llegar a tener entrenador no se lleve nada por delante**.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/demostracion/con_plazo.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/demostracion/que_toca_hoy.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/nadador/resultado_de_elegir.dart';

import '../../ui/nadador/ayuda_demostracion_ui.dart';

void main() {
  final empieza = DateTime(2026, 12, 7);
  final mitadDeMes = empieza.add(const Duration(days: 10));

  Plan planQueCubre(DateTime hoy) => Plan(
    id: 'p-del-entrenador',
    nombre: 'Mesociclo 1',
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    estado: EstadoPlan.publicado,
    versionMetodologia: '3.6.0',
    microciclos: const [Microciclo(id: 'm1', nombre: 'Semana 1', orden: 0)],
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

  test('tener entrenador no se lleva ni una sesión de su mes', () async {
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

    ahora = mitadDeMes;

    // Lo que hay antes, contado.
    final mesAntes = estado.miMes;
    expect(mesAntes, isNotNull, reason: 'sin mes, esta prueba no mide nada');
    final sesionesAntes = mesAntes!.plan.sesiones.length;
    expect(
      sesionesAntes,
      greaterThan(0),
      reason: 'un mes sin sesiones haría que «no se perdió ninguna» fuera '
          'cierto por vacío',
    );
    final nombreAntes = mesAntes.plan.nombre;
    final empiezaAntes = mesAntes.empieza;

    // Llega su entrenador.
    estado.abrirComo(ella, plan: planQueCubre(mitadDeMes));

    expect(
      estado.queLeTocaHoy,
      isA<ElDelEntrenador>(),
      reason: 'el plan de él tiene que estar ganando, o no hubo relevo',
    );

    // Y su mes sigue entero.
    final mesDespues = estado.miMes;
    expect(mesDespues, isNotNull, reason: 'apartar no es borrar');
    expect(mesDespues!.plan.sesiones, hasLength(sesionesAntes));
    expect(mesDespues.plan.nombre, nombreAntes);
    expect(mesDespues.empieza, empiezaAntes);
  });

  test('y lo que ella anotó tampoco se toca', () async {
    // Sus registros no dependen del plan que mande hoy: son suyos (principio V).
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

    ahora = mitadDeMes;
    final cuantosAntes = estado.registros.length;

    estado.abrirComo(ella, plan: planQueCubre(mitadDeMes));

    expect(estado.registros, hasLength(cuantosAntes));
  });
}
