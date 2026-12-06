/// Editar una estructura confirmada: **la versión nueva nace, la anterior se
/// retira, y nada de la anterior cambia** (FR-006).
///
/// Está en el dominio y no solo en el servidor en TypeScript, por la lección que
/// la feature 012 dejó escrita al releer su propio principio II: una regla que
/// vivía dentro del repositorio de Firestore se movió aquí «donde se puede
/// comprobar sin un servidor». El servidor la hace cumplir **en una
/// transacción** —las dos escrituras juntas o ninguna, garantía S6—; esto dice
/// qué tiene que pasar.
///
/// **Por qué importa tanto para una función tan pequeña.** La defensa entera del
/// principio IV en esta feature es que un mes derivado de una estructura que él
/// confirmó es un mes que él firmó, y la constitución lo respalda solo para una
/// estructura **fija**. Si editar alcanzara hacia atrás, lo que ella sigue sería
/// algo sobre lo que él ya cambió de opinión.
library;

import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

/// Las dos estructuras que una edición deja: la que se retira y la que nace.
///
/// Van juntas en un tipo porque **tienen que escribirse juntas**. Media edición
/// —la nueva vigente con la vieja también vigente, o ninguna vigente— es un
/// estado que no debe poder existir, y devolverlas por separado invitaría a
/// escribirlas por separado.
class EdicionDeEstructura {
  const EdicionDeEstructura({required this.retirada, required this.nueva});

  /// La anterior, con `vigente: false` y **todo lo demás igual**.
  final EstructuraDeDemostracion retirada;

  /// La nueva, con la versión siguiente y un apuntador a la anterior.
  final EstructuraDeDemostracion nueva;
}

/// Confirma una edición de [actual].
///
/// La versión nueva lleva **su propia firma**: confirmar una edición es firmar
/// otra vez, y arrastrar `confirmadaEn` haría que la versión 2 dijera que se
/// firmó antes de existir.
///
/// Quién firma no cambia: es el entrenador de la estructura. Las invariantes de
/// [EstructuraDeDemostracion] se aplican a la nueva como a cualquier otra, así
/// que una edición no puede colar una fase donde el motor la prohíbe ni una
/// duración que no alcance.
EdicionDeEstructura editarEstructura({
  required EstructuraDeDemostracion actual,
  required String nuevoId,
  required String titulo,
  required String paraQueSirve,
  required String componenteAcentuado,
  required FaseAtr? faseAtr,
  required Estilo estiloObjetivo,
  required String pruebaObjetivo,
  required int diasPorSemana,
  required int duracionSesionMinutos,
  required DateTime editadaEn,
  required String versionMetodologia,
}) {
  assert(
    nuevoId != actual.id,
    'la versión nueva es un documento nuevo: si reusara el identificador, '
    'sobrescribiría aquello a lo que el mes de ella apunta',
  );
  assert(
    actual.vigente,
    'solo se edita lo que está vigente; retirar dos veces la misma versión '
    'dejaría el catálogo diciendo dos cosas',
  );

  return EdicionDeEstructura(
    // **Solo `vigente` cambia.** No se borra, porque un mes ya generado apunta
    // a esta versión por identificador y tiene que poder seguir leyéndola.
    retirada: EstructuraDeDemostracion(
      id: actual.id,
      categoria: actual.categoria,
      componenteAcentuado: actual.componenteAcentuado,
      faseAtr: actual.faseAtr,
      titulo: actual.titulo,
      paraQueSirve: actual.paraQueSirve,
      estiloObjetivo: actual.estiloObjetivo,
      pruebaObjetivo: actual.pruebaObjetivo,
      diasPorSemana: actual.diasPorSemana,
      duracionSesionMinutos: actual.duracionSesionMinutos,
      confirmadaPor: actual.confirmadaPor,
      confirmadaEn: actual.confirmadaEn,
      version: actual.version,
      vigente: false,
      versionAnterior: actual.versionAnterior,
      versionMetodologia: actual.versionMetodologia,
    ),
    nueva: EstructuraDeDemostracion(
      id: nuevoId,
      categoria: actual.categoria,
      componenteAcentuado: componenteAcentuado,
      faseAtr: faseAtr,
      titulo: titulo,
      paraQueSirve: paraQueSirve,
      estiloObjetivo: estiloObjetivo,
      pruebaObjetivo: pruebaObjetivo,
      diasPorSemana: diasPorSemana,
      duracionSesionMinutos: duracionSesionMinutos,
      confirmadaPor: actual.confirmadaPor,
      confirmadaEn: editadaEn,
      version: actual.version + 1,
      vigente: true,
      versionAnterior: actual.id,
      versionMetodologia: versionMetodologia,
    ),
  );
}
