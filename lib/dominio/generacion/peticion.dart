/// Datos de entrada de una generación: el protocolo de inicio de la sección 5.
///
/// Es lo que hace reproducible el resultado: misma petición, mismo plan
/// (FR-024). No hay semilla ni azar; el determinismo viene de que la petición
/// contiene todo lo que decide el plan.
library;

import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

/// Qué se está pidiendo: unos días sueltos o el macrociclo entero (017).
///
/// **Dos valores y no un número de semanas.** Cuántas semanas dura cada fase se
/// decide en la pantalla de estructura, contando hacia atrás desde la
/// competencia, y ahí es donde ya vive esa decisión. Un número de semanas aquí
/// sería una segunda fuente de la misma verdad, que es la forma exacta del
/// defecto que este proyecto lleva diez veces encontrando.
enum AlcancePedido {
  /// Los días que se le pidan, entre uno y siete. Lo que la app hace desde la
  /// feature 002, y lo que una petición significa si no dice nada.
  unosDias,

  /// El macrociclo entero. No deriva nada por sí mismo: lleva a la misma
  /// confirmación de estructura de la feature 009, que es el único motor.
  macrociclo,
}

class PeticionGeneracion {
  const PeticionGeneracion({
    required this.categoria,
    required this.estiloObjetivo,
    required this.pruebaObjetivo,
    this.faseAtr,
    required this.componenteAcentuado,
    required this.diasDisponibles,
    this.fechasSinServicio = const <DateTime>[],
    required this.longitudPiscina,
    required this.duracionSesionMinutos,
    this.diagnosticoTecnico = const <String>[],
    this.lesiones = const <String>[],
    this.nadadoresIds = const <String>[],
    this.semanaDelMesociclo,
    this.semanasDelMesociclo,
    this.ritmoCriticoPor100,
    this.alcance = AlcancePedido.unosDias,
  });

  final Categoria categoria;
  final Estilo estiloObjetivo;

  /// 50, 100, 200, 400, 800, fondo. Texto no vacío.
  final String pruebaObjetivo;

  /// Obligatoria si la categoría usa ATR; **prohibida si no** la usa.
  final FaseAtr? faseAtr;

  /// Contenido dominante de la semana. Da nombre al microciclo y orienta la
  /// selección de ejercicios. Es lo que hace que dos semanas consecutivas no
  /// salgan idénticas sin necesidad de azar.
  final String componenteAcentuado;

  /// Qué alcance se pide. **Por defecto los días**, a propósito: una petición
  /// escrita antes de la 017 no lo nombra y tiene que seguir significando
  /// exactamente lo que significaba. Su prueba lo fija y su control lo mide.
  final AlcancePedido alcance;

  final List<DateTime> diasDisponibles;

  /// Festivos o fechas sin servicio: se descuentan de los días disponibles.
  final List<DateTime> fechasSinServicio;

  /// 25 o 50.
  final int longitudPiscina;

  final int duracionSesionMinutos;

  /// Errores técnicos observados. Sin ellos se aplica la progresión estándar y
  /// **no se inventan errores**.
  final List<String> diagnosticoTecnico;

  /// Se registran y se avisan, pero **no modifican el plan**: deducir qué
  /// ejercicio está contraindicado sería simular criterio clínico.
  final List<String> lesiones;

  final List<String> nadadoresIds;

  /// Qué semana de su mesociclo es este microciclo, contando desde 1.
  ///
  /// **Nulo es un microciclo suelto**, no la primera semana: el que compone el
  /// editor, o uno escrito a mano, no pertenece a ningún mesociclo y no tiene
  /// posición que declarar. Con nulo, el objetivo de la semana es el reparto
  /// de la fase a secas, que es lo que el motor hacía antes de la feature 014.
  ///
  /// De aquí sale la progresión: cuánto volumen lleva esta semana y hasta qué
  /// banda llega, según la regla de su fase.
  final int? semanaDelMesociclo;

  /// De cuántas semanas es el mesociclo. **Cuatro no es una constante**: la
  /// duración de una fase sale de la fecha de competencia y de cuándo se pide
  /// el macrociclo. Un mes de prueba es el caso de cuatro, no la regla.
  final int? semanasDelMesociclo;

  /// El ritmo por 100 que da su velocidad crítica, en segundos.
  ///
  /// **Nulo cuando no se ha medido**, y entonces los tiempos de salida se
  /// estiman con descansos en lugar de calcularse. Una desconocida con mes de
  /// prueba no tiene marcas de nada, así que siempre llega nulo: ese es su
  /// caso, no un respaldo.
  ///
  /// Llega como valor y no como nadadora porque el motor es puro: quien lo
  /// llama lo saca de `Nadador.marcas` con `ritmoPor100De`.
  final double? ritmoCriticoPor100;

  /// Si este microciclo sabe dónde cae dentro de su mesociclo.
  bool get sabeDondeCae =>
      semanaDelMesociclo != null && semanasDelMesociclo != null;

  /// Días que quedan tras descontar los festivos declarados.
  List<DateTime> get diasEfectivos {
    bool estaFuera(DateTime dia) => fechasSinServicio.any(
      (sin) =>
          sin.year == dia.year && sin.month == dia.month && sin.day == dia.day,
    );

    return diasDisponibles.where((dia) => !estaFuera(dia)).toList();
  }

  bool get tieneDiagnostico => diagnosticoTecnico.isNotEmpty;

  /// Dos peticiones con los mismos valores deben producir el mismo plan. Esta
  /// huella permite comprobarlo sin comparar campo por campo.
  String get huella => [
    categoria.name,
    estiloObjetivo.name,
    pruebaObjetivo.trim(),
    faseAtr?.name ?? 'sinFase',
    componenteAcentuado.trim(),
    diasEfectivos.length,
    longitudPiscina,
    duracionSesionMinutos,
    diagnosticoTecnico.join('|'),
    // La posición entra en la huella: la semana 1 y la semana 3 del mismo
    // mesociclo son peticiones distintas y componen semanas distintas.
    semanaDelMesociclo ?? 'suelto',
    semanasDelMesociclo ?? 'suelto',
  ].join('::');

  PeticionGeneracion copiarCon({
    Categoria? categoria,
    Estilo? estiloObjetivo,
    String? pruebaObjetivo,
    FaseAtr? faseAtr,
    String? componenteAcentuado,
    List<DateTime>? diasDisponibles,
    List<DateTime>? fechasSinServicio,
    int? longitudPiscina,
    int? duracionSesionMinutos,
    List<String>? diagnosticoTecnico,
    List<String>? lesiones,
    List<String>? nadadoresIds,
    int? semanaDelMesociclo,
    int? semanasDelMesociclo,
    double? ritmoCriticoPor100,
  }) {
    return PeticionGeneracion(
      categoria: categoria ?? this.categoria,
      estiloObjetivo: estiloObjetivo ?? this.estiloObjetivo,
      pruebaObjetivo: pruebaObjetivo ?? this.pruebaObjetivo,
      faseAtr: faseAtr ?? this.faseAtr,
      componenteAcentuado: componenteAcentuado ?? this.componenteAcentuado,
      diasDisponibles: diasDisponibles ?? this.diasDisponibles,
      fechasSinServicio: fechasSinServicio ?? this.fechasSinServicio,
      longitudPiscina: longitudPiscina ?? this.longitudPiscina,
      duracionSesionMinutos:
          duracionSesionMinutos ?? this.duracionSesionMinutos,
      diagnosticoTecnico: diagnosticoTecnico ?? this.diagnosticoTecnico,
      lesiones: lesiones ?? this.lesiones,
      nadadoresIds: nadadoresIds ?? this.nadadoresIds,
      semanaDelMesociclo: semanaDelMesociclo ?? this.semanaDelMesociclo,
      semanasDelMesociclo: semanasDelMesociclo ?? this.semanasDelMesociclo,
      ritmoCriticoPor100: ritmoCriticoPor100 ?? this.ritmoCriticoPor100,
    );
  }

  /// Quita la fase ATR, que `copiarCon` no puede poner a nulo.
  PeticionGeneracion sinFase() => PeticionGeneracion(
    categoria: categoria,
    estiloObjetivo: estiloObjetivo,
    pruebaObjetivo: pruebaObjetivo,
    componenteAcentuado: componenteAcentuado,
    diasDisponibles: diasDisponibles,
    fechasSinServicio: fechasSinServicio,
    longitudPiscina: longitudPiscina,
    duracionSesionMinutos: duracionSesionMinutos,
    diagnosticoTecnico: diagnosticoTecnico,
    lesiones: lesiones,
    nadadoresIds: nadadoresIds,
    semanaDelMesociclo: semanaDelMesociclo,
    semanasDelMesociclo: semanasDelMesociclo,
    ritmoCriticoPor100: ritmoCriticoPor100,
  );
}
