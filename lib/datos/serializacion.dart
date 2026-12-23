/// Conversión entre entidades del dominio y documentos.
///
/// Vive en la capa de datos, no en el dominio: las entidades no saben cómo se
/// guardan. La misma forma sirve para Firestore y para la exportación a JSON,
/// que es la garantía de portabilidad del principio V.
///
/// **No se guardan los derivados** (metros, porcentajes, distribuciones): se
/// recalculan desde las series. Guardar un total sería tener dos fuentes de
/// verdad que pueden discrepar.
library;

import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/entidades/envio_pendiente.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/analisis/peticion_de_feedback.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/tramo.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/macrociclo/macrociclo.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

// --------------------------------------------------------------------------
// Serie
// --------------------------------------------------------------------------

Map<String, dynamic> serieAJson(Serie serie) => <String, dynamic>{
  'repeticiones': serie.repeticiones,
  'distancia': serie.distancia,
  if (serie.tiempoSalida != null)
    'tiempoSalidaSegundos': serie.tiempoSalida!.inSeconds,
  'implementos': serie.implementos.map((i) => i.name).toList(),
  'modificadores': serie.modificadores.map((m) => m.name).toList(),
  if (serie.ejercicio != null) 'ejercicioNombre': serie.ejercicio!.nombreBase,
  if (serie.ejercicio != null)
    'ejercicioEstilo': serie.ejercicio!.estilo.nombre,
  if (serie.estilo != null) 'estilo': serie.estilo!.nombre,
  if (serie.bloqueTecnico != null) 'bloqueTecnico': serie.bloqueTecnico!.nombre,
  if (serie.zona != null) 'zona': serie.zona!.abreviatura,
  if (serie.respiracionCada != null) 'respiracionCada': serie.respiracionCada,
  'origen': serie.origen.name,
  'camposCorregidos': serie.camposCorregidos.toList(),
  'textoOriginal': serie.textoOriginal,
  // **Aditiva a propósito.** Si la clave no está, la serie no tiene tramos, que
  // es exactamente lo que son todos los planes guardados antes del 2026-12-09.
  // Así nada en Firestore hay que reescribir, y el mes de demostración sigue
  // cumpliendo lo que la 013 le prometió a la nadadora: que no cambia solo.
  if (serie.tramos.isNotEmpty) 'tramos': serie.tramos.map(tramoAJson).toList(),
};

Map<String, dynamic> tramoAJson(Tramo tramo) => <String, dynamic>{
  'distancia': tramo.distancia,
  if (tramo.zona != null) 'zona': tramo.zona!.abreviatura,
  if (tramo.ejercicio != null) 'ejercicioNombre': tramo.ejercicio!.nombreBase,
  if (tramo.ejercicio != null)
    'ejercicioEstilo': tramo.ejercicio!.estilo.nombre,
  if (tramo.estilo != null) 'estilo': tramo.estilo!.nombre,
  if (tramo.modificadores.isNotEmpty)
    'modificadores': tramo.modificadores.map((m) => m.name).toList(),
  if (tramo.esNormal) 'esNormal': true,
  'textoOriginal': tramo.textoOriginal,
};

Tramo tramoDesdeJson(Map<String, dynamic> json, Biblioteca biblioteca) {
  final nombreEjercicio = json['ejercicioNombre'] as String?;
  final estiloEjercicio = json['ejercicioEstilo'] as String?;

  final ejercicio = nombreEjercicio == null
      ? null
      : switch (biblioteca.buscar(
          nombreEjercicio,
          estilo: estiloEjercicio == null
              ? null
              : Estilo.porNombre(estiloEjercicio),
        )) {
          EjercicioEncontrado(:final ejercicio) => ejercicio,
          _ => null,
        };

  final estiloGuardado = json['estilo'] as String?;

  return Tramo(
    distancia: json['distancia'] as int? ?? 0,
    zona: json['zona'] == null
        ? null
        : Zona.porAbreviatura(json['zona'] as String),
    ejercicio: ejercicio,
    estilo: estiloGuardado == null ? null : Estilo.porNombre(estiloGuardado),
    modificadores: _porNombres(
      json['modificadores'],
      Modificador.values,
      (m) => m.name,
    ),
    esNormal: json['esNormal'] as bool? ?? false,
    textoOriginal: json['textoOriginal'] as String? ?? '',
  );
}

Serie serieDesdeJson(Map<String, dynamic> json, Biblioteca biblioteca) {
  final nombreEjercicio = json['ejercicioNombre'] as String?;
  final estiloEjercicio = json['ejercicioEstilo'] as String?;

  final ejercicio = nombreEjercicio == null
      ? null
      : switch (biblioteca.buscar(
          nombreEjercicio,
          estilo: estiloEjercicio == null
              ? null
              : Estilo.porNombre(estiloEjercicio),
        )) {
          EjercicioEncontrado(:final ejercicio) => ejercicio,
          _ => null,
        };

  final tramosGuardados = json['tramos'];

  return Serie(
    tramos: tramosGuardados is List
        ? List.unmodifiable(
            tramosGuardados
                .whereType<Map>()
                .map(
                  (t) =>
                      tramoDesdeJson(Map<String, dynamic>.from(t), biblioteca),
                )
                .toList(),
          )
        : const <Tramo>[],
    repeticiones: json['repeticiones'] as int? ?? 1,
    distancia: json['distancia'] as int? ?? 0,
    tiempoSalida: json['tiempoSalidaSegundos'] == null
        ? null
        : Duration(seconds: json['tiempoSalidaSegundos'] as int),
    implementos: _porNombres(
      json['implementos'],
      Implemento.values,
      (i) => i.name,
    ),
    modificadores: _porNombres(
      json['modificadores'],
      Modificador.values,
      (m) => m.name,
    ),
    ejercicio: ejercicio,
    estilo: Estilo.porNombre(json['estilo'] as String? ?? ''),
    bloqueTecnico: Estilo.porNombre(json['bloqueTecnico'] as String? ?? ''),
    zona: Zona.porAbreviatura(json['zona'] as String? ?? ''),
    respiracionCada: json['respiracionCada'] as int?,
    origen: OrigenDato.values.firstWhere(
      (o) => o.name == json['origen'],
      orElse: () => OrigenDato.interpretado,
    ),
    camposCorregidos: ((json['camposCorregidos'] as List<dynamic>?) ?? const [])
        .cast<String>()
        .toSet(),
    textoOriginal: json['textoOriginal'] as String? ?? '',
  );
}

List<T> _porNombres<T>(
  dynamic lista,
  List<T> valores,
  String Function(T) nombreDe,
) {
  final nombres = ((lista as List<dynamic>?) ?? const []).cast<String>();
  return [
    for (final nombre in nombres)
      ...valores.where((v) => nombreDe(v) == nombre),
  ];
}

// --------------------------------------------------------------------------
// Parte y sesión
// --------------------------------------------------------------------------

Map<String, dynamic> parteAJson(Parte parte) => <String, dynamic>{
  'tipo': parte.tipo.name,
  'textoOriginal': parte.textoOriginal,
  'series': parte.series.map(serieAJson).toList(),
  'fragmentosPendientes': parte.fragmentosPendientes
      .map(
        (f) => <String, dynamic>{
          'texto': f.texto,
          'posicionInicio': f.posicionInicio,
          'posicionFin': f.posicionFin,
          'motivo': f.motivo.name,
          'detalle': f.detalle,
        },
      )
      .toList(),
};

Parte parteDesdeJson(Map<String, dynamic> json, Biblioteca biblioteca) {
  final tipo = TipoParte.values.firstWhere(
    (t) => t.name == json['tipo'],
    orElse: () => TipoParte.inicial,
  );

  return Parte(
    tipo: tipo,
    textoOriginal: json['textoOriginal'] as String? ?? '',
    series: ((json['series'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map((s) => serieDesdeJson(s, biblioteca))
        .toList(),
    fragmentosPendientes:
        ((json['fragmentosPendientes'] as List<dynamic>?) ?? const [])
            .cast<Map<String, dynamic>>()
            .map(
              (f) => FragmentoPendiente(
                texto: f['texto'] as String? ?? '',
                posicionInicio: f['posicionInicio'] as int? ?? 0,
                posicionFin: f['posicionFin'] as int? ?? 0,
                motivo: MotivoPendiente.values.firstWhere(
                  (m) => m.name == f['motivo'],
                  orElse: () => MotivoPendiente.terminoDesconocido,
                ),
                detalle: f['detalle'] as String? ?? '',
              ),
            )
            .toList(),
  );
}

Map<String, dynamic> sesionAJson(Sesion sesion) => <String, dynamic>{
  if (sesion.microcicloId != null) 'microcicloId': sesion.microcicloId,
  if (sesion.fecha != null)
    'fecha': sesion.fecha!.toIso8601String().split('T').first,
  'objetivoTecnico': sesion.objetivoTecnico,
  'objetivoFisiologico': sesion.objetivoFisiologico,
  if (sesion.rpePrevisto != null) 'rpePrevisto': sesion.rpePrevisto,
  'variablesMonitoreo': sesion.variablesMonitoreo,
  'partes': sesion.partes.map(parteAJson).toList(),
};

Sesion sesionDesdeJson(
  Map<String, dynamic> json,
  Biblioteca biblioteca, {
  String? id,
}) {
  return Sesion(
    id: id,
    microcicloId: json['microcicloId'] as String?,
    fecha: json['fecha'] == null
        ? null
        : DateTime.tryParse(json['fecha'] as String),
    objetivoTecnico: json['objetivoTecnico'] as String? ?? '',
    objetivoFisiologico: json['objetivoFisiologico'] as String? ?? '',
    rpePrevisto: json['rpePrevisto'] as int?,
    variablesMonitoreo:
        ((json['variablesMonitoreo'] as List<dynamic>?) ?? const [])
            .cast<String>(),
    partes: ((json['partes'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map((p) => parteDesdeJson(p, biblioteca))
        .toList(),
  );
}

// --------------------------------------------------------------------------
// Plan
// --------------------------------------------------------------------------

Map<String, dynamic> planAJson(Plan plan, {bool conSesiones = false}) =>
    <String, dynamic>{
      'nombre': plan.nombre,
      'categoria': plan.categoria.nombre,
      'estiloObjetivo': plan.estiloObjetivo.nombre,
      'pruebaObjetivo': plan.pruebaObjetivo,
      'longitudPiscina': plan.longitudPiscina,
      if (plan.fechaInicio != null)
        'fechaInicio': plan.fechaInicio!.toIso8601String().split('T').first,
      if (plan.fechaFin != null)
        'fechaFin': plan.fechaFin!.toIso8601String().split('T').first,
      if (plan.faseAtr != null) 'faseAtr': plan.faseAtr!.nombre,
      'microciclos': plan.microciclos
          .map(
            (m) => <String, dynamic>{
              'id': m.id,
              'nombre': m.nombre,
              'orden': m.orden,
              'objetivo': m.objetivo,
            },
          )
          .toList(),
      'estado': plan.estado.name,
      'origen': plan.origen.name,
      if (plan.versionMetodologia != null)
        'versionMetodologia': plan.versionMetodologia,
      if (plan.fechaAprobacion != null)
        'fechaAprobacion': plan.fechaAprobacion!.toIso8601String(),
      'justificaciones': plan.justificaciones
          .map(
            (j) => <String, dynamic>{
              'criterioId': j.criterioId,
              'texto': j.texto,
              'fecha': j.fecha.toIso8601String(),
            },
          )
          .toList(),
      if (plan.versionAnteriorId != null)
        'versionAnteriorId': plan.versionAnteriorId,
      // De qué petición de un nadador salió, si salió de una (feature 008).
      // Sin esto, FR-010 se cumplía en memoria y se perdía al guardar.
      if (plan.peticionId != null) 'peticionId': plan.peticionId,
      // De qué macrociclo es mesociclo, si es de uno (feature 009). Ausentes
      // en un plan que va por su cuenta, y ausente no es cero: un
      // `ordenEnElMacrociclo` que volviera como 0 pondría un plan suelto en
      // cabeza de una preparación a la que no pertenece.
      if (plan.macrocicloId != null) 'macrocicloId': plan.macrocicloId,
      if (plan.ordenEnElMacrociclo != null)
        'ordenEnElMacrociclo': plan.ordenEnElMacrociclo,
      // Van con el plan para que una auditoría posterior mida la semana
      // contra su propio objetivo y no contra el envolvente del mesociclo.
      if (plan.semanaDelMesociclo != null)
        'semanaDelMesociclo': plan.semanaDelMesociclo,
      if (plan.semanasDelMesociclo != null)
        'semanasDelMesociclo': plan.semanasDelMesociclo,
      if (conSesiones) 'sesiones': plan.sesiones.map(sesionAJson).toList(),
    };

Plan planDesdeJson(
  Map<String, dynamic> json,
  Biblioteca biblioteca, {
  String? id,
  List<Sesion> sesiones = const <Sesion>[],
}) {
  return Plan(
    id: id,
    nombre: json['nombre'] as String? ?? '',
    categoria:
        Categoria.porNombre(json['categoria'] as String? ?? '') ??
        Categoria.precompetitivo,
    estiloObjetivo:
        Estilo.porNombre(json['estiloObjetivo'] as String? ?? '') ??
        Estilo.libre,
    pruebaObjetivo: json['pruebaObjetivo'] as String? ?? '',
    longitudPiscina: json['longitudPiscina'] as int? ?? 25,
    fechaInicio: json['fechaInicio'] == null
        ? null
        : DateTime.tryParse(json['fechaInicio'] as String),
    fechaFin: json['fechaFin'] == null
        ? null
        : DateTime.tryParse(json['fechaFin'] as String),
    faseAtr: FaseAtr.porNombre(json['faseAtr'] as String? ?? ''),
    microciclos: ((json['microciclos'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (m) => Microciclo(
            id: m['id'] as String? ?? '',
            nombre: m['nombre'] as String? ?? '',
            orden: m['orden'] as int? ?? 0,
            objetivo: m['objetivo'] as String? ?? '',
          ),
        )
        .toList(),
    sesiones: sesiones.isNotEmpty
        ? sesiones
        : ((json['sesiones'] as List<dynamic>?) ?? const [])
              .cast<Map<String, dynamic>>()
              .map((s) => sesionDesdeJson(s, biblioteca))
              .toList(),
    estado: EstadoPlan.values.firstWhere(
      (e) => e.name == json['estado'],
      orElse: () => EstadoPlan.borrador,
    ),
    origen: OrigenPlan.values.firstWhere(
      (o) => o.name == json['origen'],
      orElse: () => OrigenPlan.manual,
    ),
    versionMetodologia: json['versionMetodologia'] as String?,
    fechaAprobacion: json['fechaAprobacion'] == null
        ? null
        : DateTime.tryParse(json['fechaAprobacion'] as String),
    justificaciones: ((json['justificaciones'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (j) => Justificacion(
            criterioId: j['criterioId'] as String? ?? '',
            texto: j['texto'] as String? ?? '',
            fecha:
                DateTime.tryParse(j['fecha'] as String? ?? '') ??
                DateTime(2026),
          ),
        )
        .toList(),
    versionAnteriorId: json['versionAnteriorId'] as String?,
    peticionId: json['peticionId'] as String?,
    macrocicloId: json['macrocicloId'] as String?,
    ordenEnElMacrociclo: json['ordenEnElMacrociclo'] as int?,
    semanaDelMesociclo: json['semanaDelMesociclo'] as int?,
    semanasDelMesociclo: json['semanasDelMesociclo'] as int?,
  );
}

// --------------------------------------------------------------------------
// Macrociclo (feature 009)
// --------------------------------------------------------------------------
//
// **Guarda referencias y no contenido**: ids de mesociclos, no sus sesiones.
// Las sesiones viven en la subcolección de cada plan y se leen de ahí.
//
// Al leer se reconstruye **pasando por las fábricas que validan**, así que un
// documento corrupto sale como `MacrocicloInvalido` o `EstructuraInvalida`
// —excepciones del dominio, con un mensaje que se le puede enseñar a alguien—
// y no como un macrociclo a medias que la pantalla pinta vacío. El repositorio
// las traduce a `FalloDeDatos`.
//
// Lo que **no** se hace es castear a tipos que pueden fallar: la feature 008
// dejó la pantalla de Ajustes girando para siempre por un `as Timestamp?`
// sobre un String. Aquí todo entra con `as X?` sobre tipos de JSON y con
// `tryParse`.

String _soloFecha(DateTime fecha) => fecha.toIso8601String().split('T').first;

Map<String, dynamic> bloqueAJson(BloqueConfirmado bloque) => <String, dynamic>{
  if (bloque.fase != null) 'fase': bloque.fase!.nombre,
  'desde': _soloFecha(bloque.desde),
  'hasta': _soloFecha(bloque.hasta),
  'porQue': bloque.porQue,
};

Map<String, dynamic> estructuraAJson(EstructuraConfirmada estructura) =>
    <String, dynamic>{
      'modeloDeLaPrueba': estructura.modeloDeLaPrueba,
      'modeloDelNadador': estructura.modeloDelNadador,
      'bloques': estructura.bloques.map(bloqueAJson).toList(),
      'confirmadaEn': estructura.confirmadaEn.toIso8601String(),
      'diasPorSemana': List<int>.from(estructura.diasPorSemana),
      'duracionSesionMinutos': estructura.duracionSesionMinutos,
      'longitudPiscina': estructura.longitudPiscina,
    };

Map<String, dynamic> macrocicloAJson(Macrociclo macrociclo) =>
    <String, dynamic>{
      'nadadorId': macrociclo.nadadorId,
      'nombre': macrociclo.nombre,
      'estructura': estructuraAJson(macrociclo.estructura),
      'mesociclos': List<String>.from(macrociclo.mesociclos),
      'fechaDeCompetencia': _soloFecha(macrociclo.fechaDeCompetencia),
      'versionMetodologia': macrociclo.versionMetodologia,
      'estado': macrociclo.estado.name,
      if (macrociclo.ultimoReajuste != null)
        'ultimoReajuste': <String, dynamic>{
          'hechoEn': macrociclo.ultimoReajuste!.hechoEn.toIso8601String(),
          'bloquesAjustados': List<int>.from(
            macrociclo.ultimoReajuste!.bloquesAjustados,
          ),
        },
    };

/// Una fecha que no se pudo leer es un fallo, no un cero.
///
/// Devolver `DateTime(2026)` por defecto pondría un bloque en una fecha
/// inventada y la estructura pasaría las invariantes con fechas falsas.
DateTime _fechaObligatoria(Object? valor, String campo) {
  final texto = valor is String ? DateTime.tryParse(valor) : null;
  if (texto == null) {
    throw EstructuraInvalida(campo, 'no se pudo leer la fecha');
  }
  return texto;
}

BloqueConfirmado bloqueDesdeJson(Map<String, dynamic> json) => BloqueConfirmado(
  // Nula a propósito en las categorías que no usan ATR (M6). Ausente y
  // «no reconocida» se tratan igual, porque las dos dan bloque sin fase y
  // el motor prohíbe la fase donde no toca.
  fase: FaseAtr.porNombre(json['fase'] as String? ?? ''),
  desde: _fechaObligatoria(json['desde'], 'desde'),
  hasta: _fechaObligatoria(json['hasta'], 'hasta'),
  porQue: json['porQue'] as String? ?? '',
);

EstructuraConfirmada estructuraDesdeJson(Map<String, dynamic> json) =>
    EstructuraConfirmada(
      modeloDeLaPrueba: json['modeloDeLaPrueba'] as String? ?? '',
      modeloDelNadador: json['modeloDelNadador'] as String? ?? '',
      bloques: ((json['bloques'] as List<dynamic>?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(bloqueDesdeJson)
          .toList(),
      confirmadaEn: _fechaObligatoria(json['confirmadaEn'], 'confirmadaEn'),
      // Sin valores por omisión: las tres las puso el entrenador, y un 25 o un
      // 90 inventados al leer serían una suposición con su firma encima. Si
      // faltan, la fábrica lo dice.
      diasPorSemana: ((json['diasPorSemana'] as List<dynamic>?) ?? const [])
          .map((d) => d is int ? d : -1)
          .toList(),
      duracionSesionMinutos: json['duracionSesionMinutos'] as int? ?? 0,
      longitudPiscina: json['longitudPiscina'] as int? ?? 0,
    );

Macrociclo macrocicloDesdeJson(Map<String, dynamic> json, {String? id}) {
  final estructura = json['estructura'] as Map<String, dynamic>?;
  if (estructura == null) {
    throw const MacrocicloInvalido(
      'estructura',
      'un macrociclo sin la estructura que el entrenador confirmó no se '
          'puede reconstruir, y derivarla nosotros sería inventarla',
    );
  }

  return Macrociclo(
    id: id,
    nadadorId: json['nadadorId'] as String? ?? '',
    nombre: json['nombre'] as String? ?? '',
    estructura: estructuraDesdeJson(estructura),
    mesociclos: ((json['mesociclos'] as List<dynamic>?) ?? const [])
        .map((e) => e.toString())
        .toList(),
    fechaDeCompetencia: _fechaObligatoria(
      json['fechaDeCompetencia'],
      'fechaDeCompetencia',
    ),
    versionMetodologia: json['versionMetodologia'] as String? ?? '',
    estado: EstadoPlan.values.firstWhere(
      (e) => e.name == json['estado'],
      orElse: () => EstadoPlan.borrador,
    ),
    ultimoReajuste: _reajusteDesdeJson(
      json['ultimoReajuste'] as Map<String, dynamic>?,
    ),
  );
}

/// El aviso de reajuste, si hay uno.
///
/// Ausente es lo normal: la mayoría de los macrociclos no se reajustan. Lo que
/// no se hace es inventarlo, porque sería decirle al nadador que su entrenador
/// cambió algo que no cambió.
ReajusteAnunciado? _reajusteDesdeJson(Map<String, dynamic>? json) {
  if (json == null) return null;

  final bloques = ((json['bloquesAjustados'] as List<dynamic>?) ?? const [])
      .map((b) => b is int ? b : -1)
      .where((b) => b > 0)
      .toList();

  if (bloques.isEmpty) return null;

  return ReajusteAnunciado(
    hechoEn: _fechaObligatoria(json['hechoEn'], 'hechoEn'),
    bloquesAjustados: bloques,
  );
}

// --------------------------------------------------------------------------
// Nadador
// --------------------------------------------------------------------------

Map<String, dynamic> nadadorAJson(Nadador nadador) => <String, dynamic>{
  'nombre': nadador.nombre,
  if (nadador.fechaNacimiento != null)
    'fechaNacimiento': nadador.fechaNacimiento!
        .toIso8601String()
        .split('T')
        .first,
  if (nadador.declaraSerMayorDeEdad != null)
    'declaraSerMayorDeEdad': nadador.declaraSerMayorDeEdad,
  // **Una sola escritura para la ficha** (T020 de la 023).
  //
  // Esta colección tenía DOS escritores que no se conocían: este, con el
  // nombre que se muestra, y el servidor —`perfil.ts`, al dar de alta—, con el
  // nombre del enum. La lectura solo sabía de uno, así que tres de las cinco
  // categorías volvían nulas y él veía «tu entrenador debe completar tu
  // categoría» sobre una ficha que estaba completa.
  //
  // Se unifica **hacia el nombre del enum**, que es lo que escriben el
  // servidor y la siembra del emulador, porque es el que no se puede cambiar
  // desde aquí sin desplegar funciones. Lo ya guardado con la otra escritura
  // lo recoge `Categoria.porNombre`, que acepta las dos mientras queden datos
  // viejos.
  //
  // **Los planes no se tocan**: `planAJson` escribe `nombre` y la única
  // consulta que filtra planes por categoría —`repositorios_firestore.dart`—
  // busca `nombre`. Un escritor, una consulta, de acuerdo entre sí. Cambiarlo
  // «por coherencia» rompería esa consulta para todo lo ya guardado, que es
  // exactamente la forma de defecto que esta tarea viene a cerrar.
  if (nadador.categoria != null) 'categoria': nadador.categoria!.name,
  if (nadador.estiloObjetivo != null) 'estiloObjetivo': nadador.estiloObjetivo!.name,
  'pruebaObjetivo': nadador.pruebaObjetivo,
  'marcas': nadador.marcas
      .map(
        (m) => <String, dynamic>{
          'distancia': m.distancia,
          'estilo': m.estilo.nombre,
          'tiempoMilisegundos': m.tiempo.inMilliseconds,
          'fecha': m.fecha.toIso8601String().split('T').first,
        },
      )
      .toList(),
  'diagnosticoTecnico': nadador.diagnosticoTecnico,
  // **La pertenencia no se escribe desde el cliente** (feature 012, F6): la
  // regla lo prohíbe y el servidor es quien la pone. Va aquí para que quien
  // lea este mapa no la pierda al reescribir la ficha, y por eso se omite
  // cuando no la hay en vez de mandar un nulo que la borraría.
  if (nadador.comunidadId != null) 'comunidadId': nadador.comunidadId,
  if (nadador.miembroDesde != null)
    'miembroDesde': nadador.miembroDesde!.toIso8601String(),
  if (nadador.pertenenciaTerminadaEn != null)
    'pertenenciaTerminadaEn': nadador.pertenenciaTerminadaEn!.toIso8601String(),
};

/// La ficha **como se la lleva ella**, no como se guarda.
///
/// ## Dos propósitos que estaban en una sola función (T020 de la 023)
///
/// `nadadorAJson` servía para las dos cosas y las dos quieren lo contrario:
///
/// - **Guardar** quiere una escritura estable que el servidor y el cliente
///   compartan, porque dos escrituras distintas de un mismo hecho es lo que
///   hizo que tres categorías de cinco se perdieran calladas.
/// - **Exportar** es un derecho de la Ley 1581 y lo lee una persona. Darle
///   `altoRendimiento` en vez de «Alto Rendimiento» es darle el identificador
///   de un programador en lugar de su dato.
///
/// Unificar la escritura sin separar esto habría metido el identificador en lo
/// que ella se descarga. Lo delató una prueba que ya existía, no un
/// razonamiento.
Map<String, dynamic> nadadorParaExportar(Nadador nadador) {
  final datos = nadadorAJson(nadador);

  if (nadador.categoria != null) {
    datos['categoria'] = nadador.categoria!.nombre;
  }
  if (nadador.estiloObjetivo != null) {
    datos['estiloObjetivo'] = nadador.estiloObjetivo!.nombre;
  }

  return datos;
}

Nadador nadadorDesdeJson(Map<String, dynamic> json, {String? id}) {
  return Nadador(
    id: id,
    nombre: json['nombre'] as String? ?? '',
    fechaNacimiento: json['fechaNacimiento'] == null
        ? null
        : DateTime.tryParse(json['fechaNacimiento'] as String),
    declaraSerMayorDeEdad: json['declaraSerMayorDeEdad'] as bool?,
    categoria: Categoria.porNombre(json['categoria'] as String? ?? ''),
    estiloObjetivo: Estilo.porNombre(json['estiloObjetivo'] as String? ?? ''),
    pruebaObjetivo: json['pruebaObjetivo'] as String? ?? '',
    marcas: ((json['marcas'] as List<dynamic>?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (m) => Marca(
            distancia: m['distancia'] as int? ?? 0,
            estilo:
                Estilo.porNombre(m['estilo'] as String? ?? '') ?? Estilo.libre,
            tiempo: Duration(
              milliseconds: m['tiempoMilisegundos'] as int? ?? 0,
            ),
            fecha:
                DateTime.tryParse(m['fecha'] as String? ?? '') ??
                DateTime(2026),
          ),
        )
        .toList(),
    diagnosticoTecnico:
        ((json['diagnosticoTecnico'] as List<dynamic>?) ?? const [])
            .cast<String>(),
    // A quién pertenece, si pertenece a alguien (feature 012).
    comunidadId: json['comunidadId'] as String?,
    miembroDesde: fechaDeJson(json['miembroDesde']),
    pertenenciaTerminadaEn: fechaDeJson(json['pertenenciaTerminadaEn']),
  );
}

// ---------------------------------------------------------------------------
// Registros del nadador (feature 003)
// ---------------------------------------------------------------------------

/// Serializa un registro de sesión.
///
/// **No incluye ningún dato personal**: ni nombre, ni edad, ni marcas. Solo
/// identificadores opacos y la respuesta del nadador (FR-023, principio V).
Map<String, dynamic> registroAJson(RegistroDeSesion registro) =>
    <String, dynamic>{
      'id': registro.id,
      'nadadorId': registro.nadadorId,
      'planId': registro.planId,
      'sesionId': registro.sesionId,
      'versionDePlan': registro.versionDePlan,
      'realizada': registro.realizada,
      'registradoEn': registro.registradoEn.toIso8601String(),
      if (registro.recibidoEn != null)
        'recibidoEn': registro.recibidoEn!.toIso8601String(),
      if (registro.rpePercibido != null) 'rpePercibido': registro.rpePercibido,
      if (registro.observaciones.isNotEmpty)
        'observaciones': registro.observaciones,
      if (registro.tieneMolestia)
        'molestia': <String, dynamic>{
          'descripcion': registro.molestia!.descripcion,
          'zonaDelCuerpo': registro.molestia!.zonaDelCuerpo,
        },
    };

/// Una fecha venga como venga, **sin tumbar la lectura si viene rara**.
///
/// Hallazgo del recorrido de la 010 en el Pixel 7. `EnvioAFirestore` escribe
/// `recibidoEn` con `FieldValue.serverTimestamp()`, así que el servidor lo
/// guarda como `Timestamp`; esto lo leía con `as String?` y **todo registro que
/// había viajado al servidor se volvía ilegible**. La excepción subía por
/// `registrosDelLinaje` hasta la pantalla de la nadadora, que se quedaba
/// diciendo «0 de 39» con su respuesta ya en Firestore.
///
/// La app tenía el mismo defecto nombrado del revés en `molestias_firestore`:
/// «el `TypeError` de un `as Timestamp?` sobre texto es lo que dejó los
/// `Ajustes` de una nadadora girando para siempre en la feature 007».
///
/// **Aquí no se nombra `Timestamp`**, y es a propósito: este archivo lo usan el
/// almacén del dispositivo y las pruebas, y no puede saber de Firestore. Quien
/// sí lo sabe es `RegistrosFirestore`, que normaliza antes de llamar aquí. Esto
/// es el respaldo: lo que llegue sin forma de fecha deja un hueco, y el resto
/// del documento se lee.
DateTime? fechaDeJson(Object? valor) => switch (valor) {
  final DateTime fecha => fecha,
  final String texto => DateTime.tryParse(texto),
  _ => null,
};
RegistroDeSesion registroDesdeJson(Map<String, dynamic> json) {
  final molestia = json['molestia'] as Map<String, dynamic>?;

  return RegistroDeSesion(
    nadadorId: json['nadadorId'] as String? ?? '',
    planId: json['planId'] as String? ?? '',
    sesionId: json['sesionId'] as String? ?? '',
    versionDePlan: json['versionDePlan'] as String? ?? '',
    realizada: json['realizada'] as bool? ?? false,
    registradoEn: fechaDeJson(json['registradoEn']) ?? DateTime(2026),
    recibidoEn: fechaDeJson(json['recibidoEn']),
    rpePercibido: json['rpePercibido'] as int?,
    observaciones: json['observaciones'] as String? ?? '',
    molestia: molestia == null
        ? null
        : ReporteDeMolestia(
            descripcion: molestia['descripcion'] as String? ?? '',
            zonaDelCuerpo: molestia['zonaDelCuerpo'] as String? ?? '',
          ),
  );
}

/// Serializa una entrada de la bandeja de salida.
///
/// Solo vive en el dispositivo: no tiene sentido fuera de él.
Map<String, dynamic> envioAJson(EnvioPendiente envio) => <String, dynamic>{
  'registroId': envio.registroId,
  'estado': envio.estado.name,
  'intentos': envio.intentos,
  if (envio.ultimoIntento != null)
    'ultimoIntento': envio.ultimoIntento!.toIso8601String(),
  if (envio.ultimoError != null) 'ultimoError': envio.ultimoError,
};

EnvioPendiente envioDesdeJson(Map<String, dynamic> json) => EnvioPendiente(
  registroId: json['registroId'] as String? ?? '',
  estado: EstadoDeEnvio.values.firstWhere(
    (e) => e.name == json['estado'],
    // Ante un estado desconocido se vuelve a pendiente, nunca a enviado:
    // dar por enviado lo que no se sabe sería perder el dato en silencio.
    orElse: () => EstadoDeEnvio.pendiente,
  ),
  intentos: json['intentos'] as int? ?? 0,
  ultimoIntento: DateTime.tryParse(json['ultimoIntento'] as String? ?? ''),
  ultimoError: json['ultimoError'] as String?,
);

// ---------------------------------------------------------------------------
// Peticiones de feedback (feature 010)
// ---------------------------------------------------------------------------

/// Serializa una petición de feedback.
///
/// **No incluye ningún dato personal**: identificadores opacos y la pregunta
/// que el nadador escribió (FR-029, principio V).
///
/// **`video` se omite, no se escribe nulo.** La regla del servidor rechaza una
/// creación que *lleve* la clave `video`, y un `video: null` la lleva. Es la
/// diferencia entre un campo ausente y un campo vacío, y en el lenguaje de
/// reglas no es la misma cosa.
Map<String, dynamic> peticionDeFeedbackAJson(
  PeticionDeFeedback peticion,
) => <String, dynamic>{
  'id': peticion.id,
  'nadadorId': peticion.nadadorId,
  'planId': peticion.planId,
  'sesionId': peticion.sesionId,
  'pregunta': peticion.pregunta,
  'pedidaEn': peticion.pedidaEn.toIso8601String(),
  if (peticion.vistaEn != null) 'vistaEn': peticion.vistaEn!.toIso8601String(),
  // El vídeo, si adjuntó uno (feature 019).
  //
  // **La clave solo aparece cuando hay vídeo**, y eso no es un detalle de
  // estilo: la regla del servidor distingue un documento que no trae la clave
  // de uno que la trae valiendo nulo, y su comentario explica por qué —un
  // documento con `video: null` LLEVA la clave—. Escribirla siempre haría que
  // toda petición pareciera traer vídeo.
  //
  // Lo que se guarda es **dónde está y cuándo se subió**, no el vídeo: los
  // bytes viven en el bucket y aquí solo queda cómo llegar a ellos. Nada de
  // esto es un dato personal legible —ni nombre, ni marca, ni identificador de
  // sesión de nadie— por lo mismo que el resto de este documento.
  if (peticion.video != null)
    'video': <String, dynamic>{
      'ruta': peticion.video!.ruta,
      'subidoEn': peticion.video!.subidoEn.toIso8601String(),
    },
};

PeticionDeFeedback peticionDeFeedbackDesdeJson(Map<String, dynamic> json) =>
    PeticionDeFeedback(
      nadadorId: json['nadadorId'] as String? ?? '',
      planId: json['planId'] as String? ?? '',
      sesionId: json['sesionId'] as String? ?? '',
      pregunta: json['pregunta'] as String? ?? '',
      pedidaEn:
          DateTime.tryParse(json['pedidaEn'] as String? ?? '') ??
          DateTime(2026),
      vistaEn: DateTime.tryParse(json['vistaEn'] as String? ?? ''),
      video: _videoDesdeJson(json['video']),
    );

/// El vídeo de una petición, si el documento trae uno.
///
/// **Ante cualquier duda, nulo.** Una referencia a medias —sin ruta, o con una
/// fecha que no se entiende— no es un vídeo: es un documento roto, y
/// devolverla haría que la pantalla ofreciera reproducir algo que no está.
/// Nulo dice «no hay vídeo», que es lo que ella verá, y es cierto.
ReferenciaDeVideo? _videoDesdeJson(Object? valor) {
  if (valor is! Map) return null;

  final ruta = valor['ruta'];
  if (ruta is! String || ruta.isEmpty) return null;

  final subido = DateTime.tryParse(valor['subidoEn'] as String? ?? '');
  if (subido == null) return null;

  return ReferenciaDeVideo(ruta: ruta, subidoEn: subido);
}
