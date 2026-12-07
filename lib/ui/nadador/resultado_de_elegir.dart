/// Cómo acabó su elección: **tres respuestas y no dos**.
///
/// Elegir el mes es una escritura que solo puede ocurrir una vez, así que las
/// dos mentiras posibles cuestan caro:
///
/// - decirle que no se guardó cuando sí se guardó la deja intentándolo otra vez
///   y encontrándose una negativa que no entiende;
/// - decirle que se guardó cuando no se sabe le pone delante un mes que no
///   tiene, y su sesión de hoy no encontraría nada.
///
/// De ahí [NoSeSupoSiLlego], que es la respuesta que las features 003 y 011 ya
/// tuvieron que inventar dos veces: el SDK de Firestore **no lanza** cuando no
/// hay red —acepta la escritura en su cola y deja el Future abierto—, así que
/// «falló» y «no contestó» son dos hechos distintos y hay que decirlos distinto.
library;

import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';

// El plazo vive en la capa de datos, con los otros tres del proyecto: un
// plazo es fontanería y no vive en la carpeta de lo que ella lee.
export 'package:natacion_app/datos/demostracion/con_plazo.dart'
    show loQueSeEsperaAlElegir;

/// Las piscinas entre las que puede elegir. Las mismas dos que la pantalla de
/// pedir un plan: no hay una tercera medida estándar.
const List<int> piscinasQueHay = [25, 50];

/// La que viene marcada, igual que en la pantalla de pedir un plan.
const int piscinaPorOmision = 25;

sealed class ResultadoDeElegir {
  const ResultadoDeElegir();
}

/// Está guardado y es suyo.
class YaEsTuyo extends ResultadoDeElegir {
  const YaEsTuyo(this.mes);

  final MesDeDemostracion mes;
}

/// Ya tenía uno (FR-021, FR-033).
///
/// **Lleva con qué explicárselo.** Una negativa que no se puede contar acaba
/// siendo un botón gris, y un botón gris no dice por qué.
class YaHabiasElegido extends ResultadoDeElegir {
  const YaHabiasElegido({required this.cualTiene, required this.cuando});

  final String cualTiene;
  final DateTime cuando;
}

/// El servidor contestó, y contestó que no.
class NoLlego extends ResultadoDeElegir {
  const NoLlego(this.porque);

  final String porque;
}

/// **El servidor no contestó, y no se sabe si llegó.**
///
/// No es un fallo: es una duda. Lo que se le ofrece no es reintentar a ciegas
/// —reintentar podría ser el segundo mes que la regla niega— sino volver a
/// mirar, que es lo que de verdad resuelve el caso.
class NoSeSupoSiLlego extends ResultadoDeElegir {
  const NoSeSupoSiLlego();
}

/// El motor no pudo componer el mes con lo que la estructura dice.
///
/// No debería pasar: el servidor valida la estructura antes de guardarla. Si
/// pasa, se dice en lugar de dejarla delante de una pantalla quieta.
class NoSePudoComponer extends ResultadoDeElegir {
  const NoSePudoComponer(this.impedimentos);

  final List<Impedimento> impedimentos;
}
