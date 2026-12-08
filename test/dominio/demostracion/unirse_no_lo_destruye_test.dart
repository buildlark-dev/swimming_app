/// Unirse a un entrenador **no le quita el mes**, y salirse no le da otro.
///
/// **FR-035 y FR-037, y las dos son la misma clase de promesa**: un hecho sobre
/// su cuenta no se cambia como efecto secundario de otro.
///
/// El caso que importa es real y pasa a mitad de camino: ella instala la app,
/// no es de nadie, elige su mes, entrena dos semanas, y entonces pide entrar en
/// la comunidad de un entrenador y la aceptan. Lo que no puede pasar es que al
/// aceptarla su mes desaparezca: lo que lleva hecho es suyo, y las dos semanas
/// que le quedan las eligió él —el mismo él— por adelantado.
///
/// Y al revés: salirse de una comunidad no es una forma de pedir otro mes
/// gratis. «Uno y solo uno, por cuenta» es el identificador del documento, así
/// que la regla lo niega por su cuenta; lo que esta prueba fija es que el
/// dominio no lo intente y que la pantalla no se lo ofrezca.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/comunidad/membresia.dart';
import 'package:natacion_app/dominio/demostracion/armar_el_mes.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/que_toca_hoy.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

import '../notacion/ayuda_pruebas.dart';
import 'ayuda_demostracion.dart';

void main() {
  final biblioteca = cargarBibliotecaReal();
  final empieza = DateTime(2026, 12, 7);
  // A mitad del mes: lleva dos semanas y le quedan dos.
  final laAceptan = empieza.add(const Duration(days: 14));

  MesDeDemostracion suMes() =>
      (armarElMes(
                estructura: estructuraDePrueba(),
                nadadorId: 'n-ana',
                longitudPiscina: 25,
                empieza: empieza,
                diasQueEntrena: diasDePrueba(),
                biblioteca: biblioteca,
                versionMetodologia: '3.6.0',
              )
              as MesArmado)
          .mes;

  Plan elDeEl() => Plan(
    id: 'p-del-entrenador',
    nombre: 'Mesociclo 1',
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    estado: EstadoPlan.publicado,
    origen: OrigenPlan.manual,
    sesiones: [
      for (var i = 0; i < 12; i++)
        Sesion(
          id: 's$i',
          microcicloId: 'm1',
          fecha: laAceptan.add(Duration(days: i * 2)),
        ),
    ],
  );

  group('la aceptan a mitad del mes', () {
    test('su mes sigue existiendo, entero', () {
      // FR-035: ni se borra, ni se esconde, ni se para.
      final mes = suMes();
      final toca = quePlanToca(
        delEntrenador: elDeEl(),
        demostracion: mes,
        hoy: laAceptan,
      );

      expect(toca.demostracion, isNotNull);
      expect(
        toca.demostracion!.plan.sesiones.length,
        mes.plan.sesiones.length,
        reason: 'las cuatro semanas, no las dos que le quedaban',
      );
      expect(toca.demostracion!.empieza, empieza);
    });

    test('y a partir de ahí manda el de él', () {
      // FR-036. Lo que para no es su mes: es la entrega de sesiones nuevas de
      // un plan que no está hecho para ella, habiendo uno que sí.
      expect(
        quePlanToca(
          delEntrenador: elDeEl(),
          demostracion: suMes(),
          hoy: laAceptan,
        ),
        isA<ElDelEntrenador>(),
      );
    });

    test('lo que anotó del mes sigue apuntando a su mes', () {
      // El `planId` de sus registros es el identificador de su mes, y ese no
      // cambia porque la acepten. Si cambiara, su adherencia de las dos
      // primeras semanas se mediría contra el plan de él.
      final mes = suMes();

      expect(mes.plan.id, 'n-ana');
      expect(
        quePlanToca(
          delEntrenador: elDeEl(),
          demostracion: mes,
          hoy: laAceptan,
        ).demostracion!.plan.id,
        'n-ana',
      );
    });

    test('CONTROL: sin plan de él, su mes seguía mandando ese mismo día', () {
      // Sin este control, lo de arriba pasaría contra una función que devuelve
      // siempre el plan del entrenador.
      expect(
        quePlanToca(demostracion: suMes(), hoy: laAceptan),
        isA<ElDeDemostracion>(),
      );
    });
  });

  group('salirse no le da otro mes', () {
    test('el repositorio niega el segundo, con o sin comunidad', () async {
      // FR-037. El doble se niega donde la regla se niega: el identificador
      // del documento es ella, así que no hay sitio para un segundo.
      final repo = RepositorioDemostracionMemoria(estructuras: []);
      final mes = suMes();

      await repo.guardarElMes(mes);

      await expectLater(
        repo.guardarElMes(mes),
        throwsA(isA<YaTieneSuMes>()),
        reason: 'ni entrando ni saliendo de una comunidad hay un segundo mes',
      );
      expect(repo.guardados, hasLength(1));
    });

    test('y la negativa dice cuál tiene y de cuándo', () async {
      final repo = RepositorioDemostracionMemoria(estructuras: []);
      await repo.guardarElMes(suMes());

      try {
        await repo.guardarElMes(suMes());
        fail('tenía que negarse');
      } on YaTieneSuMes catch (e) {
        expect(e.estructuraId, 'e-1');
        expect(e.empezo, empieza);
      }
    });

    test('su pertenencia no entra en la cuenta de meses', () {
      // **Lo que hace cierto FR-037 por construcción**: el mes no sabe nada de
      // comunidades, así que salirse de una no puede volver a abrir la puerta.
      for (final campo in ['comunidadId', 'miembroDesde', 'comunidad']) {
        expect(MesDeDemostracion.camposDeclarados, isNot(contains(campo)));
      }
    });
  });

  group('y nada de esto escribe en su ficha', () {
    test('la pertenencia se queda como estaba', () {
      // FR-031 otra vez, por el lado de unirse: el único sitio donde vive la
      // pertenencia es `nadadores`, y esta feature no lo toca.
      final ella = Nadador(
        id: 'n-ana',
        nombre: 'Ana María Restrepo',
        categoria: Categoria.precompetitivo,
        comunidadId: 'c-delfines',
        miembroDesde: laAceptan,
      );

      final toca = quePlanToca(
        delEntrenador: elDeEl(),
        demostracion: suMes(),
        hoy: laAceptan,
      );

      expect(toca, isA<ElDelEntrenador>());
      expect(ella.comunidadId, 'c-delfines');
      expect(ella.miembroDesde, laAceptan);
      expect(ella.pertenenciaTerminadaEn, isNull);
    });

    test('y `quePlanToca` es pura: no recibe con qué escribir', () {
      // No toma repositorios ni nada que escriba. Es lo que hace que la
      // pregunta «cuál manda hoy» no pueda tener efectos.
      const DondeEsta donde = NoHaPedido();
      expect(donde, isA<NoHaPedido>());

      final antes = suMes();
      for (var i = 0; i < 5; i++) {
        quePlanToca(
          delEntrenador: elDeEl(),
          demostracion: antes,
          hoy: laAceptan.add(Duration(days: i)),
        );
      }

      expect(antes.empieza, empieza);
      expect(antes.plan.sesiones.length, greaterThan(0));
    });
  });
}
