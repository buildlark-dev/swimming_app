/// A7 de la 023 — **a quién se le puede entregar un plan** (su hallazgo 9).
///
/// Sus palabras, del recorrido del 2026-12-16:
///
/// > El consentimiento sigue impidiendo entregar a un nadador mayor de edad.
///
/// La tarea decía medir antes de tocar nada, y lo medido no fue lo esperado.
/// No era la fecha de nacimiento de esa nadadora: **nadie le pasaba
/// `conConsentimiento` a `PantallaPlan`**, ni el HUB ni la lista de planes, y
/// su valor por omisión es el conjunto vacío. El diálogo de entrega marcaba a
/// todo el mundo como sin consentimiento, adulta o menor.
///
/// La regla de edad no se toca: se le da lo que le faltaba, que era alguien
/// que contestara la pregunta.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/dominio/consentimiento/consentimiento.dart';
import 'package:natacion_app/dominio/consentimiento/constancia.dart';
import 'package:natacion_app/dominio/consentimiento/quien_puede_recibir.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

/// Un lector de constancias sembrado, y que cuenta a quién le preguntaron.
class _Constancias implements LectorDeConstancias {
  _Constancias(this.sembradas, {this.revienta = false});

  final Map<String, ConstanciaDeConsentimiento> sembradas;
  final bool revienta;
  final List<String> preguntados = [];

  @override
  Future<ConstanciaDeConsentimiento?> de(String nadadorId) async {
    preguntados.add(nadadorId);
    if (revienta) throw Exception('sin red');
    return sembradas[nadadorId];
  }
}

void main() {
  final hoy = DateTime(2026, 12, 16);

  Nadador nadador(
    String id, {
    DateTime? nacimiento,
    bool? declara,
  }) => Nadador(
    id: id,
    nombre: 'Nadador $id',
    fechaNacimiento: nacimiento,
    declaraSerMayorDeEdad: declara,
    categoria: Categoria.precompetitivo,
    estiloObjetivo: Estilo.libre,
    pruebaObjetivo: '200 Libre',
  );

  ConstanciaDeConsentimiento constancia({
    bool vigente = true,
    Set<Alcance> alcances = const {Alcance.datosDeEntrenamiento},
  }) => ConstanciaDeConsentimiento(vigente: vigente, alcances: alcances);

  group('A7 — la adulta pasa sin pedirle permiso a nadie', () {
    test('con fecha de nacimiento de hace 30 años, pasa', () async {
      final constancias = _Constancias({});

      final pueden = await quienPuedeRecibirPlan(
        nadadores: [nadador('n-adulta', nacimiento: DateTime(1996, 5, 20))],
        constancias: constancias,
        referencia: hoy,
      );

      expect(pueden, {'n-adulta'});
      expect(
        constancias.preguntados,
        isEmpty,
        reason:
            'le pidió consentimiento del acudiente a una adulta: sin acudiente '
            'al que pedírselo, eso no es una puerta, es un muro',
      );
    });

    test('y con la declaración de la feature 004, también', () async {
      // El respaldo para las cuentas creadas antes de la 006, que solo tienen
      // eso (decisión D2).
      final pueden = await quienPuedeRecibirPlan(
        nadadores: [nadador('n-declara', declara: true)],
        constancias: _Constancias({}),
        referencia: hoy,
      );

      expect(pueden, {'n-declara'});
    });
  });

  group('A7 — EL CONTROL: la menor sigue retenida sin constancia', () {
    test('sin constancia no pasa', () async {
      // **Sin esta prueba, devolver todos los identificadores pasaría la de
      // arriba.** La puerta se mide por sus dos mitades: es la lección que
      // dejó US2 de esta misma feature.
      final pueden = await quienPuedeRecibirPlan(
        nadadores: [nadador('n-menor', nacimiento: DateTime(2015, 3, 1))],
        constancias: _Constancias({}),
        referencia: hoy,
      );

      expect(pueden, isEmpty);
    });

    test('con constancia vigente, pasa', () async {
      final pueden = await quienPuedeRecibirPlan(
        nadadores: [nadador('n-menor', nacimiento: DateTime(2015, 3, 1))],
        constancias: _Constancias({'n-menor': constancia()}),
        referencia: hoy,
      );

      expect(pueden, {'n-menor'});
    });

    test('con constancia revocada, no pasa', () async {
      final pueden = await quienPuedeRecibirPlan(
        nadadores: [nadador('n-menor', nacimiento: DateTime(2015, 3, 1))],
        constancias: _Constancias({
          'n-menor': constancia(vigente: false),
        }),
        referencia: hoy,
      );

      expect(pueden, isEmpty);
    });

    test('con permiso solo de video, no pasa para el plan', () async {
      // El alcance se comprueba por separado desde FR-023: conceder video no
      // concede datos de entrenamiento, y al revés tampoco.
      final pueden = await quienPuedeRecibirPlan(
        nadadores: [nadador('n-menor', nacimiento: DateTime(2015, 3, 1))],
        constancias: _Constancias({
          'n-menor': constancia(alcances: const {Alcance.video}),
        }),
        referencia: hoy,
      );

      expect(pueden, isEmpty);
    });

    test('sin fecha ni declaración, no pasa', () async {
      // El tercer caso de `edad.dart`: sin nada, menor. La regla no se toca.
      final pueden = await quienPuedeRecibirPlan(
        nadadores: [nadador('n-sin-datos')],
        constancias: _Constancias({}),
        referencia: hoy,
      );

      expect(pueden, isEmpty);
    });
  });

  group('A7 — ante la duda se retiene, y la duda es de uno solo', () {
    test('sin lector de constancias, pasan solo los adultos', () async {
      // Modo local: no hay servidor al que preguntar, y tampoco adónde
      // entregar nada.
      final pueden = await quienPuedeRecibirPlan(
        nadadores: [
          nadador('n-adulta', nacimiento: DateTime(1996, 5, 20)),
          nadador('n-menor', nacimiento: DateTime(2015, 3, 1)),
        ],
        constancias: null,
        referencia: hoy,
      );

      expect(pueden, {'n-adulta'});
    });

    test('una lectura que revienta no deja al resto sin entrega', () async {
      final pueden = await quienPuedeRecibirPlan(
        nadadores: [
          nadador('n-menor', nacimiento: DateTime(2015, 3, 1)),
          nadador('n-adulta', nacimiento: DateTime(1996, 5, 20)),
        ],
        constancias: _Constancias({}, revienta: true),
        referencia: hoy,
      );

      expect(
        pueden,
        {'n-adulta'},
        reason:
            'un nadador ilegible dejó al resto sin entrega, que es la forma de '
            'fallar que se arregla cerrando la app',
      );
    });
  });
}
