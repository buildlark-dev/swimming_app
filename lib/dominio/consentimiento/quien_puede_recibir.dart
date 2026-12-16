/// A quién se le puede entregar un plan.
///
/// ## El hallazgo 9 de su recorrido del 2026-12-16
///
/// Sus palabras:
///
/// > El consentimiento sigue impidiendo entregar a un nadador mayor de edad.
///
/// La causa, medida, no era la edad: **nadie contestaba la pregunta**.
/// `PantallaPlan` recibe `conConsentimiento`, el conjunto de quiénes pueden
/// recibir un plan, y su valor por omisión es el conjunto vacío —elegido así a
/// propósito, para fallar cerrado—. Ni el HUB ni la lista de planes se lo
/// pasaban nunca. Así que el diálogo de entrega marcaba a **todo el mundo**
/// como sin consentimiento, adulta o menor, antes de que el servidor llegara a
/// opinar.
///
/// Es el defecto que este proyecto lleva doce apariciones persiguiendo, en su
/// forma más callada: un hecho con una casa a la que nadie escribe.
///
/// ## Por qué vive aquí y no en cada pantalla
///
/// Porque la pregunta se hace desde dos sitios —el HUB cuando se revisa lo
/// generado, y la lista de «Ver Plan» cuando se abre un plan— y dos cálculos
/// que se parecen son dos sitios donde equivocarse. Equivocarse aquí no es un
/// fallo de interfaz: es entregarle los datos de un menor a quien no tenía
/// permiso, o retener a una adulta durante semanas.
///
/// **Esta no es la puerta que protege.** Quien la hace cumplir son las reglas
/// de Firestore, en el servidor (decisión D1). Esta existe para no intentar
/// entregas que van a rebotar y para poder decir *cuál* no se puede y por qué.
library;

import 'package:natacion_app/dominio/consentimiento/consentimiento.dart';
import 'package:natacion_app/dominio/consentimiento/constancia.dart';
import 'package:natacion_app/dominio/cuentas/edad.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';

/// Quiénes de [nadadores] pueden recibir un plan.
///
/// El orden es el de `edad.dart`, que es el único sitio que decide quién es
/// menor: si no hace falta acudiente, pasa; si hace falta, tiene que haber
/// constancia vigente con el alcance que se pide.
///
/// Sin [constancias] —modo local, sin servidor— pasan solo quienes no
/// necesitan acudiente. **Ante la duda se retiene**, por la misma razón que
/// lleva escrita `necesitaAcudiente`: el error de pedir un consentimiento que
/// no hacía falta se arregla; el de no pedirlo, no.
Future<Set<String>> quienPuedeRecibirPlan({
  required List<Nadador> nadadores,
  required LectorDeConstancias? constancias,
  required DateTime referencia,
  Alcance alcance = Alcance.datosDeEntrenamiento,
}) async {
  final pueden = <String>{};

  for (final nadador in nadadores) {
    final id = nadador.id;
    if (id == null) continue;

    if (!necesitaAcudiente(
      nacimiento: nadador.fechaNacimiento,
      declaraSerMayorDeEdad: nadador.declaraSerMayorDeEdad,
      referencia: referencia,
    )) {
      pueden.add(id);
      continue;
    }

    if (constancias == null) continue;

    // Una lectura que falla no es un «no»: es un «no se sabe», y aquí la duda
    // retiene. Se atrapa para que un nadador ilegible no deje al resto sin
    // entrega.
    try {
      final constancia = await constancias.de(id);
      if (constancia == null) continue;
      if (!constancia.vigente) continue;
      if (!constancia.alcances.contains(alcance)) continue;
      pueden.add(id);
    } catch (_) {
      continue;
    }
  }

  return pueden;
}
