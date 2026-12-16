/// Validación de la petición, **antes** de empezar a repartir.
///
/// Decisión D8 de `research.md` y FR-005, FR-006. La regla R3 de la metodología
/// prohíbe planificar con datos faltantes, así que se comprueba todo primero y
/// se devuelven **todos los impedimentos a la vez**: el entrenador los ve de
/// una vez y no de uno en uno.
///
/// Validar antes evita dejar a medias un plan que habría que descartar.
library;

import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/generacion/ritmos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

class ValidacionPeticion {
  const ValidacionPeticion();

  /// Devuelve la lista de impedimentos. Vacía significa que se puede generar.
  List<Impedimento> validar(PeticionGeneracion peticion) {
    final impedimentos = <Impedimento>[];

    _datosObligatorios(peticion, impedimentos);
    _laPosicionEnElMesociclo(peticion, impedimentos);
    _faseAdmisible(peticion, impedimentos);
    _frecuencia(peticion, impedimentos);
    _duracion(peticion, impedimentos);
    _componente(peticion, impedimentos);

    return impedimentos;
  }

  /// Dónde cae esta semana dentro de su mesociclo, si lo declara.
  ///
  /// **Media posición no es una posición** (feature 014). «Semana 2» sin decir
  /// de cuántas no sitúa nada, y adivinar el total sería inventarse el
  /// mesociclo. Las dos o ninguna.
  ///
  /// Y una semana fuera del mesociclo **se rechaza en lugar de recortarse**:
  /// la semana 5 de 4 no es la 4. Recortarla compondría una semana distinta de
  /// la que se pidió sin decírselo a nadie, que es la forma de defecto que
  /// este proyecto lleva cerrando desde la feature 003.
  void _laPosicionEnElMesociclo(
    PeticionGeneracion peticion,
    List<Impedimento> impedimentos,
  ) {
    final semana = peticion.semanaDelMesociclo;
    final deCuantas = peticion.semanasDelMesociclo;

    if (semana == null && deCuantas == null) return;

    if (semana == null || deCuantas == null) {
      impedimentos.add(
        const Impedimento(
          tipo: TipoImpedimento.datoFaltante,
          campo: 'semanaDelMesociclo',
          explicacion:
              'Para situar la semana hacen falta las dos cosas: cuál es y de '
              'cuántas. Con una sola no se puede saber si es la que empuja o '
              'la que recorta.',
        ),
      );
      return;
    }

    if (semana < 1 || semana > deCuantas) {
      impedimentos.add(
        Impedimento(
          tipo: TipoImpedimento.datoFaltante,
          campo: 'semanaDelMesociclo',
          explicacion:
              'La semana $semana no existe en un mesociclo de $deCuantas: la '
              'posición tiene que ir de 1 a $deCuantas.',
        ),
      );
    }
  }

  void _datosObligatorios(
    PeticionGeneracion peticion,
    List<Impedimento> impedimentos,
  ) {
    if (peticion.pruebaObjetivo.trim().isEmpty) {
      impedimentos.add(
        const Impedimento(
          tipo: TipoImpedimento.datoFaltante,
          campo: 'pruebaObjetivo',
          explicacion:
              'Falta la prueba objetivo. Sin ella no se puede modelar '
              'la exigencia del trabajo (sección 4).',
        ),
      );
    }

    if (peticion.componenteAcentuado.trim().isEmpty) {
      impedimentos.add(
        const Impedimento(
          tipo: TipoImpedimento.datoFaltante,
          campo: 'componenteAcentuado',
          explicacion:
              'Falta el componente acentuado de la semana. Es lo que da '
              'nombre al microciclo y orienta la selección de ejercicios.',
        ),
      );
    }

    if (peticion.diasDisponibles.isEmpty) {
      impedimentos.add(
        const Impedimento(
          tipo: TipoImpedimento.datoFaltante,
          campo: 'diasDisponibles',
          explicacion: 'No se declaró ningún día disponible.',
        ),
      );
    }

    if (peticion.longitudPiscina != 25 && peticion.longitudPiscina != 50) {
      impedimentos.add(
        Impedimento(
          tipo: TipoImpedimento.datoFaltante,
          campo: 'longitudPiscina',
          explicacion:
              'La longitud de piscina debe ser 25 o 50 m, y se declaró '
              '${peticion.longitudPiscina}.',
        ),
      );
    }

    if (peticion.duracionSesionMinutos <= 0) {
      impedimentos.add(
        Impedimento(
          tipo: TipoImpedimento.datoFaltante,
          campo: 'duracionSesionMinutos',
          explicacion:
              'La duración de sesión debe ser positiva, y se declaró '
              '${peticion.duracionSesionMinutos} minutos.',
        ),
      );
    }
  }

  void _faseAdmisible(
    PeticionGeneracion peticion,
    List<Impedimento> impedimentos,
  ) {
    final categoria = peticion.categoria;

    if (peticion.faseAtr != null && !categoria.usaAtr) {
      impedimentos.add(
        Impedimento(
          tipo: TipoImpedimento.faseNoAdmisible,
          campo: 'faseAtr',
          explicacion:
              '${categoria.nombre} no usa el modelo ATR (sección 11), '
              'así que no se le puede asignar la fase '
              '${peticion.faseAtr!.nombre}.',
        ),
      );
    }

    if (peticion.faseAtr == null && categoria.usaAtr) {
      impedimentos.add(
        Impedimento(
          tipo: TipoImpedimento.datoFaltante,
          campo: 'faseAtr',
          explicacion:
              '${categoria.nombre} usa el modelo ATR y no se declaró la '
              'fase. Sin ella no hay distribución de intensidades que aplicar.',
        ),
      );
    }
  }

  void _frecuencia(
    PeticionGeneracion peticion,
    List<Impedimento> impedimentos,
  ) {
    final esperadas = peticion.categoria.sesionesPorSemana;
    final disponibles = peticion.diasEfectivos.length;

    if (disponibles == 0) return;

    // Alto Rendimiento hace dobles sesiones: no necesita un día por sesión.
    final diasMinimos = esperadas > 7 ? (esperadas / 2).ceil() : esperadas;

    if (disponibles < diasMinimos) {
      final porFestivos = peticion.diasDisponibles.length - disponibles;
      impedimentos.add(
        Impedimento(
          tipo: TipoImpedimento.frecuenciaImposible,
          campo: 'diasDisponibles',
          explicacion:
              '${peticion.categoria.nombre} pide $esperadas sesiones '
              'por semana, que necesitan al menos $diasMinimos días, y hay '
              '$disponibles disponibles'
              '${porFestivos > 0 ? ' tras descontar $porFestivos festivos' : ''}.',
        ),
      );
    }
  }

  /// Lo que hay que decirle sin impedirle nada.
  ///
  /// ## Por qué existe este segundo canal (su hallazgo 3, 2026-12-15)
  ///
  /// Sus palabras: «al generar un plan debe ser más flexible para aprobar
  /// cuando se trata de duración por minutos y distancia de piscina. Esto hay
  /// que corregirlo ya que para Precompetitivo no acepta sesiones de 60 min».
  ///
  /// El volumen mínimo de la categoría era un impedimento que bloqueaba, y
  /// bloqueaba de verdad: 1.800 m a 25 m/min son 72 minutos, así que una sesión
  /// de 60 se rechazaba entera. Él lo decidió así de claro —«Avisar, y que
  /// usted decida»— y es lo que ya hacen las duraciones de fase de Issurin.
  ///
  /// **No es lo mismo que un impedimento y por eso no vive en la misma lista.**
  /// Un impedimento dice «no se puede generar». Un aviso dice «esto sale así, y
  /// usted sabrá». Meterlos juntos obligaría a cada quien que lee la lista a
  /// distinguirlos, y quien se olvidara volvería a bloquear.
  List<Impedimento> avisos(PeticionGeneracion peticion) {
    final avisos = <Impedimento>[];
    _elVolumenQueCabe(peticion, avisos);
    return avisos;
  }

  /// Cuánto volumen cabe de verdad en los minutos declarados.
  ///
  /// Dice **cuánto cabe**, no solo que no cabe: su hallazgo pedía las dos
  /// cosas, y saber que caben 1.200 de los 1.800 es lo que le deja decidir si
  /// recorta el volumen o alarga la sesión.
  void _elVolumenQueCabe(
    PeticionGeneracion peticion,
    List<Impedimento> avisos,
  ) {
    if (peticion.duracionSesionMinutos <= 0) return;

    final estimacion = EstimacionDuracion(
      peticion.categoria,
      longitudPiscina: peticion.longitudPiscina,
    );
    final minimo = peticion.categoria.volumenPorSesion.minimo;
    if (estimacion.cabe(minimo, peticion.duracionSesionMinutos)) return;

    final caben = estimacion.metrosEn(peticion.duracionSesionMinutos);

    avisos.add(
      Impedimento(
        tipo: TipoImpedimento.duracionInsuficiente,
        campo: 'duracionSesionMinutos',
        explicacion:
            'En ${peticion.duracionSesionMinutos} minutos de nado caben unos '
            '$caben m a ${estimacion.ritmoAjustado} m/min, y '
            '${peticion.categoria.nombre} pide $minimo m por sesión. '
            'Se genera igual: usted decide si recorta el volumen o alarga la '
            'sesión. Recuerde que los minutos declarados incluyen el tiempo de '
            'explicación, que no es tiempo de nado.',
      ),
    );
  }

  void _duracion(PeticionGeneracion peticion, List<Impedimento> impedimentos) {
    // **El volumen mínimo ya no impide nada**: pasó a `avisos`, por su decisión
    // del 2026-12-15. Lo que queda aquí es lo único que sigue siendo imposible
    // y no una preferencia: una sesión de cero minutos o menos.
    if (peticion.duracionSesionMinutos < 0) {
      impedimentos.add(
        Impedimento(
          tipo: TipoImpedimento.duracionInsuficiente,
          campo: 'duracionSesionMinutos',
          explicacion:
              'La duración de la sesión no puede ser negativa, y se '
              'declararon ${peticion.duracionSesionMinutos} minutos.',
        ),
      );
    }
  }

  void _componente(
    PeticionGeneracion peticion,
    List<Impedimento> impedimentos,
  ) {
    final fase = peticion.faseAtr;
    if (fase == null) return;

    final componente = peticion.componenteAcentuado.toLowerCase();

    // La velocidad pura no existe en Acumulación: la fase no le asigna
    // volumen, así que acentuarla sería contradictorio.
    final acentuaVelocidad =
        componente.contains('velocidad') || componente.contains('sprint');

    if (acentuaVelocidad && fase.prescritoPara(Zona.velocidad) == 0) {
      impedimentos.add(
        Impedimento(
          tipo: TipoImpedimento.componenteIncoherente,
          campo: 'componenteAcentuado',
          explicacion:
              'El componente acentuado apunta a velocidad, pero la fase '
              '${fase.nombre} no le asigna volumen en su distribución '
              '(sección 12).',
        ),
      );
    }
  }
}
