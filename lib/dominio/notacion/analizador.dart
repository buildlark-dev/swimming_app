/// Analizador de la notación del entrenador.
///
/// Contrato: `specs/001-editor-planes-auditoria/contracts/notacion.md`.
///
/// **Garantía fundamental**: nunca lanza una excepción. Ante cualquier entrada
/// devuelve las series que sí pudo interpretar más la lista de fragmentos que
/// no, cada uno con su posición exacta en el texto original. Es lo que permite
/// que el entrenador siga escribiendo aunque la app no entienda una parte
/// (FR-036).
library;

import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/tramo.dart';
import 'package:natacion_app/dominio/notacion/glosario.dart';
import 'package:natacion_app/dominio/notacion/tokenizador.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';

/// Lo que devuelve el analizador: series interpretadas y lo que quedó
/// pendiente.
class ResultadoAnalisis {
  const ResultadoAnalisis({
    required this.series,
    required this.pendientes,
    this.avisos = const <String>[],
  });

  final List<Serie> series;
  final List<FragmentoPendiente> pendientes;

  /// Información que no impide nada, como notación en desuso ignorada.
  final List<String> avisos;

  int get metros => series.fold(0, (total, serie) => total + serie.metros);

  bool get tienePendientes => pendientes.isNotEmpty;
}

class Analizador {
  Analizador({required this.biblioteca, Glosario? glosario})
    : glosario = glosario ?? Glosario();

  final Biblioteca biblioteca;
  final Glosario glosario;

  final Tokenizador _tokenizador = Tokenizador();

  /// Interpreta un texto de serie o de parte completa.
  ResultadoAnalisis analizar(String texto) {
    if (texto.trim().isEmpty) {
      return const ResultadoAnalisis(series: [], pendientes: []);
    }

    final series = <Serie>[];
    final pendientes = <FragmentoPendiente>[];
    final avisos = <String>[];

    // Una forma de nado prohibida invalida el fragmento entero (sección 8).
    final prohibida = Glosario.formaProhibidaEn(texto);
    if (prohibida != null) {
      final posicion = texto.toLowerCase().indexOf(prohibida);
      pendientes.add(
        FragmentoPendiente(
          texto: texto.substring(posicion, posicion + prohibida.length),
          posicionInicio: posicion,
          posicionFin: posicion + prohibida.length,
          motivo: MotivoPendiente.nomenclaturaProhibida,
          detalle: 'Use un ejercicio de la Biblioteca antes del nado completo',
        ),
      );
    }

    for (final trozo in _dividirEnSeries(texto)) {
      final resultado = _analizarSerie(trozo.texto, trozo.desplazamiento);
      series.addAll(resultado.series);
      pendientes.addAll(resultado.pendientes);
      avisos.addAll(resultado.avisos);
    }

    return ResultadoAnalisis(
      series: series,
      pendientes: pendientes,
      avisos: avisos,
    );
  }

  /// Divide el texto de una parte en las series que la componen.
  ///
  /// El entrenador separa con saltos de línea, con `+` entre tareas del
  /// calentamiento, o numerando `1)`, `2)`. Se conserva el desplazamiento de
  /// cada trozo para que las posiciones de los pendientes sigan refiriéndose al
  /// texto original.
  List<_Trozo> _dividirEnSeries(String texto) {
    final trozos = <_Trozo>[];

    // Solo se parte por salto de línea o por `<br>`.
    //
    // La numeración `1)`, `2)` se quita después, y solo al principio de la
    // línea. Antes se incluía en este patrón, y eso partía por la mitad
    // cualquier serie que llevara la zona escrita: en `200 N (A1)\n...`, el
    // `1)` de `(A1)` seguido del salto casaba con el patrón y la serie perdía
    // su zona en silencio.
    final patron = RegExp(r'(\n|<br>)');

    var inicio = 0;
    for (final coincidencia in patron.allMatches(texto)) {
      final fragmento = texto.substring(inicio, coincidencia.start);
      if (fragmento.trim().isNotEmpty) {
        trozos.add(_sinNumeracion(fragmento, inicio));
      }
      inicio = coincidencia.end;
    }
    final ultimo = texto.substring(inicio);
    if (ultimo.trim().isNotEmpty) {
      trozos.add(_sinNumeracion(ultimo, inicio));
    }

    // El `+` de nivel superior separa tareas solo si no está dentro de un
    // paréntesis. Se parte cada trozo respetando el anidamiento.
    final finales = <_Trozo>[];
    for (final trozo in trozos) {
      finales.addAll(_partirPorMasDeNivelSuperior(trozo));
    }
    return finales;
  }

  /// Posiciones de `+` que forman parte del nombre de un ejercicio de la
  /// Biblioteca y por tanto **no** separan series.
  ///
  /// Hay ejercicios cuyo nombre lleva un `+`: `3+3 PATADA LATERAL`,
  /// `CLAVADO + FLECHA ESTÁTICA`, `CLAVADO + SUB + 6 BRAZADAS`. Partir ahí
  /// destruiría el nombre y el ejercicio quedaría marcado como inventado. El
  /// nombre de la Biblioteca manda sobre la puntuación.
  Set<int> _masProtegidos(String texto) {
    final protegidos = <int>{};
    final enMayusculas = texto.toUpperCase();

    for (final nombre in _nombresConMas) {
      var desde = 0;
      while (true) {
        final posicion = enMayusculas.indexOf(nombre, desde);
        if (posicion == -1) break;
        for (var i = posicion; i < posicion + nombre.length; i++) {
          if (texto[i] == '+') protegidos.add(i);
        }
        desde = posicion + 1;
      }
    }

    return protegidos;
  }

  /// Posiciones de los caracteres que **parecen** separador de tramos pero
  /// están dentro de un nombre de la Biblioteca.
  ///
  /// Los nombres de la Biblioteca llevan separadores dentro, y de tres clases
  /// distintas: `CLAVADO + FLECHA ESTÁTICA` lleva un más,
  /// `BRAZADA CORTA – CODOS JUNTOS` una raya corta y `COORD PL-BP` un guion. Si
  /// alguno de ellos partiera el grupo, el ejercicio se perdería y sus trozos
  /// se reportarían como términos desconocidos. Los tres los cazó el viaje
  /// redondo de un microciclo entero, uno por pasada.
  ///
  /// Se protege por posición y no por carácter: así da igual qué signo use la
  /// Biblioteca mañana.
  Set<int> _separadoresProtegidos(String texto) {
    final protegidos = <int>{};
    final enMayusculas = texto.toUpperCase();

    for (final nombre in _nombresConSeparador) {
      var desde = 0;
      while (true) {
        final posicion = enMayusculas.indexOf(nombre, desde);
        if (posicion == -1) break;
        for (var i = posicion; i < posicion + nombre.length; i++) {
          if (_pareceSeparador(texto[i])) protegidos.add(i);
        }
        desde = posicion + 1;
      }
    }

    return protegidos;
  }

  static bool _pareceSeparador(String caracter) =>
      caracter == '+' ||
      caracter == '-' ||
      caracter == '\u2013' ||
      caracter == '\u2014' ||
      caracter == '\u2212';

  late final List<String> _nombresConSeparador =
      biblioteca.todos
          .map((e) => e.nombreBase.toUpperCase())
          .where((nombre) => nombre.split('').any(_pareceSeparador))
          .toSet()
          .toList()
        ..sort((a, b) => b.length.compareTo(a.length));

  late final List<String> _nombresConMas =
      biblioteca.todos
          .map((e) => e.nombreBase.toUpperCase())
          .where((nombre) => nombre.contains('+'))
          .toSet()
          .toList()
        ..sort((a, b) => b.length.compareTo(a.length));

  /// Quita la numeración `1)`, `2)` del principio de una línea.
  ///
  /// Solo al principio: dentro de la línea, `1)` puede ser el cierre de una
  /// zona escrita como `(A1)`.
  static _Trozo _sinNumeracion(String texto, int desplazamiento) {
    final coincidencia = RegExp(r'^\s*\d+\)\s*').firstMatch(texto);
    if (coincidencia == null) return _Trozo(texto, desplazamiento);

    return _Trozo(
      texto.substring(coincidencia.end),
      desplazamiento + coincidencia.end,
    );
  }

  List<_Trozo> _partirPorMasDeNivelSuperior(_Trozo trozo) {
    final partes = <_Trozo>[];
    final protegidos = _masProtegidos(trozo.texto);
    var profundidad = 0;
    var inicio = 0;

    for (var i = 0; i < trozo.texto.length; i++) {
      final c = trozo.texto[i];
      if (c == '(') profundidad++;
      if (c == ')') profundidad--;
      if (c == '+' && profundidad == 0 && !protegidos.contains(i)) {
        final fragmento = trozo.texto.substring(inicio, i);
        if (fragmento.trim().isNotEmpty) {
          partes.add(_Trozo(fragmento, trozo.desplazamiento + inicio));
        }
        inicio = i + 1;
      }
    }
    final ultimo = trozo.texto.substring(inicio);
    if (ultimo.trim().isNotEmpty) {
      partes.add(_Trozo(ultimo, trozo.desplazamiento + inicio));
    }
    return partes.isEmpty ? [trozo] : partes;
  }

  /// Interpreta una sola serie. Nunca lanza: ante lo que no entiende devuelve
  /// un fragmento pendiente.
  ResultadoAnalisis _analizarSerie(String texto, int desplazamiento) {
    final pendientes = <FragmentoPendiente>[];
    final avisos = <String>[];

    final tokens = _tokenizador.tokenizar(texto);
    if (tokens.isEmpty) {
      return const ResultadoAnalisis(series: [], pendientes: []);
    }

    var repeticiones = 1;
    int? distancia;
    Duration? tiempoSalida;
    final implementos = <Implemento>[];
    final modificadores = <Modificador>[];
    Estilo? estilo;
    Estilo? bloqueTecnico;
    Zona? zona;
    int? respiracionCada;
    final nombresCandidatos = <Token>[];

    // Los tramos se recogen en crudo aquí y se resuelven **después** del bucle,
    // cuando el estilo de la serie ya es definitivo: `6x50 L (...)` trae la `L`
    // antes del paréntesis, pero no todas sus líneas lo hacen, y resolver un
    // ejercicio sin saber el estilo lo deja ambiguo sin motivo.
    List<_GrupoDeTramos>? grupoDeTramos;
    var inicioDelGrupo = -1;
    var finDelGrupo = -1;

    var i = 0;

    // Las series del entrenador suelen venir precedidas de una etiqueta:
    // "Pre-set: 4x50 ...", "Principal: 6x100 ...". Se salta lo que haya antes
    // del primer número, para no perder la serie entera.
    //
    // Sin esto, una línea con etiqueta se descartaba en silencio, que es peor
    // que no entenderla: los metros desaparecían sin aviso.
    final inicioCabecera = tokens.indexWhere((t) => t.tipo == TipoToken.numero);
    if (inicioCabecera > 0) {
      i = inicioCabecera;
    }

    // Cabecera: `N x D` o `D`.
    if (i < tokens.length && tokens[i].tipo == TipoToken.numero) {
      final primero = tokens[i].valorNumerico!;
      if (i + 2 < tokens.length &&
          tokens[i + 1].tipo == TipoToken.por &&
          tokens[i + 2].tipo == TipoToken.numero) {
        repeticiones = primero;
        distancia = tokens[i + 2].valorNumerico;
        i += 3;
      } else {
        distancia = primero;
        i += 1;
      }
    }

    // Resto de la serie.
    while (i < tokens.length) {
      final token = tokens[i];

      switch (token.tipo) {
        case TipoToken.barra:
          // Tiempo de salida tras `/`.
          if (i + 1 < tokens.length && tokens[i + 1].tipo == TipoToken.tiempo) {
            tiempoSalida = tokens[i + 1].duracion;
            i += 2;
            continue;
          }
          i++;
          continue;

        case TipoToken.tiempo:
          tiempoSalida ??= token.duracion;
          i++;
          continue;

        case TipoToken.palabra:
          final palabra = token.texto;

          if (glosario.estaEnDesuso(palabra)) {
            avisos.add(
              'Se ignoró "$palabra": notación en desuso (sección 10).',
            );
            i++;
            continue;
          }

          final implemento = glosario.implemento(palabra);
          if (implemento != null) {
            implementos.add(implemento);
            i++;
            continue;
          }

          final modificador = glosario.modificador(palabra);
          if (modificador != null) {
            modificadores.add(modificador);
            i++;
            continue;
          }

          // Hipóxico: `Hyp 5`.
          if (palabra.toUpperCase() == 'HYP') {
            modificadores.add(Modificador.hipoxico);
            if (i + 1 < tokens.length &&
                tokens[i + 1].tipo == TipoToken.numero) {
              respiracionCada = tokens[i + 1].valorNumerico;
              i += 2;
              continue;
            }
            i++;
            continue;
          }

          // Etiqueta de bloque técnico: `TEC L`, `TEC E`, `TEC EST`
          // (sección 8). Válida solo como etiqueta de bloque, nunca como
          // nombre de un nado completo.
          if (palabra.toUpperCase() == 'TEC') {
            if (i + 1 < tokens.length &&
                tokens[i + 1].tipo == TipoToken.palabra) {
              final etiqueta = 'TEC ${tokens[i + 1].texto.toUpperCase()}';
              final estiloEtiqueta = Glosario.etiquetasTecnicas[etiqueta];
              if (estiloEtiqueta != null) {
                bloqueTecnico = estiloEtiqueta;
                estilo ??= estiloEtiqueta == Estilo.general
                    ? null
                    : estiloEtiqueta;
                i += 2;
                continue;
              }
            }
            // `TEC` sin estilo reconocible no es una etiqueta válida.
            pendientes.add(
              FragmentoPendiente(
                texto: palabra,
                posicionInicio: desplazamiento + token.inicio,
                posicionFin: desplazamiento + token.fin,
                motivo: MotivoPendiente.estructuraNoReconocida,
                detalle:
                    'Etiqueta de bloque técnico sin estilo: use '
                    'TEC L, TEC E, TEC P, TEC M o TEC EST',
              ),
            );
            i++;
            continue;
          }

          // Nado completo: `N` suelto, o `Nado Libre`.
          if (palabra.toUpperCase() == 'N' || palabra.toUpperCase() == 'NADO') {
            i++;
            continue;
          }

          // Zona escrita explícitamente (`A1`, `A2`, `AT`, `Máx`, `Vel`).
          //
          // El analizador NO adivina la zona (FR-011): la asigna el
          // entrenador. Pero si él ya la escribió en el texto, recogerla no es
          // adivinar, es leer lo que puso.
          final zonaLeida = Zona.porAbreviatura(palabra);
          if (zonaLeida != null) {
            zona ??= zonaLeida;
            i++;
            continue;
          }

          final estiloLeido = glosario.estilo(palabra);
          if (estiloLeido != null) {
            estilo ??= estiloLeido;
            i++;
            continue;
          }

          // Puede ser el inicio del nombre de un ejercicio.
          nombresCandidatos.add(token);
          i++;
          continue;

        case TipoToken.abreParentesis:
          // **Los paréntesis ya significaban «la zona»** desde la 001: `200 N
          // (A1)`. Así que un grupo es una lista de tramos solo cuando su
          // contenido lleva al menos una distancia —un número—, y `(A1)` no
          // lleva ninguna. Se decide con el contenido, sin pedirle al
          // entrenador puntuación nueva.
          final cierre = _cierreDe(tokens, i);

          if (cierre == null) {
            // Un grupo sin cerrar no se traga: se reporta. Perder un tramo en
            // silencio es justo lo que la app hacía antes del 2026-12-09.
            pendientes.add(
              FragmentoPendiente(
                texto: texto.substring(token.inicio).trim(),
                posicionInicio: desplazamiento + token.inicio,
                posicionFin: desplazamiento + texto.length,
                motivo: MotivoPendiente.estructuraNoReconocida,
                detalle: 'falta cerrar el paréntesis de los tramos',
              ),
            );
            // Se salta hasta el final: si no, lo que hay dentro del grupo roto
            // se cuela como zona o estilo de la serie, y una línea mal escrita
            // acabaría cambiando el plan en silencio.
            i = tokens.length;
            continue;
          }

          final dentro = tokens.sublist(i + 1, cierre);

          // **Dos cosas, no una.** Un grupo es lista de tramos solo si lleva
          // una distancia —un número— **y** un separador de tramos.
          //
          // Pedir solo el número no bastaba, y lo cazó su propio corpus:
          // `8x50 (1L 1Estilo 1>4)` lleva tres números y no son metros, son
          // largos de una rotación. Sin exigir el separador, esa línea suya se
          // leía como tramos y el ejercicio inexistente «L Estilo >» quedaba
          // pendiente. El `+` es lo que compone tramos —lo dice el propio
          // tokenizador— y con dos tramos o más tiene que haber uno.
          final llevaDistancia = dentro.any((t) => t.tipo == TipoToken.numero);
          final llevaSeparador = dentro.any(_separaTramos);

          if (!llevaDistancia || !llevaSeparador) {
            // Es una zona entre paréntesis, o una rotación por largos. Se deja
            // pasar para que el resto del bucle lo lea como siempre.
            i++;
            continue;
          }

          // **Los `+` que están dentro de un nombre de la Biblioteca no
          // separan.** `CLAVADO + FLECHA ESTÁTICA` es un ejercicio, no dos
          // tramos. El analizador de series ya protegía esas posiciones para no
          // partir la línea; aquí hace falta por lo mismo, y lo cazó el viaje
          // redondo de Alto Rendimiento.
          grupoDeTramos = _partirEnTramos(
            dentro,
            _separadoresProtegidos(texto),
          );
          inicioDelGrupo = token.inicio;
          finDelGrupo = tokens[cierre].fin;
          i = cierre + 1;
          continue;

        case TipoToken.numero:
        case TipoToken.cierraParentesis:
        case TipoToken.mas:
        case TipoToken.guion:
        case TipoToken.igual:
        case TipoToken.por:
        case TipoToken.separador:
          i++;
          continue;

        case TipoToken.desconocido:
          pendientes.add(
            FragmentoPendiente(
              texto: token.texto,
              posicionInicio: desplazamiento + token.inicio,
              posicionFin: desplazamiento + token.fin,
              motivo: MotivoPendiente.terminoDesconocido,
              detalle: 'Carácter no reconocido',
            ),
          );
          i++;
          continue;
      }
    }

    // Resolver el nombre del ejercicio.
    //
    // Primero sobre el texto crudo, porque hay nombres de la Biblioteca que el
    // tokenizador parte en pedazos: `3+3 PATADA LATERAL`, `BRAZA 1-2-3`,
    // `2-2-2`, `CLAVADO + SUB + 6 BRAZADAS`. Buscarlos por palabras sueltas
    // los daría por inexistentes.
    // **El grupo de tramos se tapa antes de buscar el ejercicio de la serie.**
    // `_buscarEnTextoCrudo` barre la línea entera, así que en
    // `6x50 L (25 ROZAR SUPERFICIE + 25N)` encontraba el ejercicio del tramo y
    // lo ponía también en la serie: el nombre salía dos veces y el estilo `L`
    // desaparecía debajo de él.
    final textoParaElEjercicio = inicioDelGrupo < 0
        ? texto
        : texto.substring(0, inicioDelGrupo) +
              ' ' * (finDelGrupo - inicioDelGrupo) +
              texto.substring(finDelGrupo);

    var resolucion = _buscarEnTextoCrudo(
      textoParaElEjercicio,
      desplazamiento,
      estilo,
    );

    // Si el texto crudo no dio nada, se intenta con las palabras sobrantes.
    resolucion ??= _resolverEjercicio(
      nombresCandidatos,
      texto,
      desplazamiento,
      estilo,
    );
    pendientes.addAll(resolucion.pendientes);

    if (distancia == null) {
      // Sin distancia no hay serie medible. Si además no hubo nada más
      // reconocible, se reporta la estructura completa como no interpretada.
      if (resolucion.ejercicio == null && implementos.isEmpty) {
        pendientes.add(
          FragmentoPendiente(
            texto: texto.trim(),
            posicionInicio: desplazamiento,
            posicionFin: desplazamiento + texto.length,
            motivo: MotivoPendiente.estructuraNoReconocida,
            detalle: 'No se encontró la distancia de la serie',
          ),
        );
      }
      return ResultadoAnalisis(
        series: const [],
        pendientes: pendientes,
        avisos: avisos,
      );
    }

    // Los tramos, ya con el estilo definitivo. Si algo en ellos no se puede
    // resolver, la serie se queda en su forma simple y el problema se reporta:
    // nunca se guarda una compuesta a medias.
    var tramos = const <Tramo>[];
    if (grupoDeTramos != null) {
      final leidos = _resolverTramos(
        grupos: grupoDeTramos,
        texto: texto,
        desplazamiento: desplazamiento,
        estilo: estilo ?? resolucion.ejercicio?.estilo,
        distanciaDeLaRepeticion: distancia,
      );
      pendientes.addAll(leidos.pendientes);
      tramos = leidos.tramos;
    }

    final serie = Serie(
      repeticiones: repeticiones,
      distancia: distancia,
      tiempoSalida: tiempoSalida,
      implementos: implementos,
      modificadores: modificadores,
      ejercicio: resolucion.ejercicio,
      estilo: estilo ?? resolucion.ejercicio?.estilo,
      bloqueTecnico: bloqueTecnico,
      zona: zona,
      respiracionCada: respiracionCada,
      textoOriginal: texto.trim(),
      tramos: tramos,
    );

    return ResultadoAnalisis(
      series: [serie],
      pendientes: pendientes,
      avisos: avisos,
    );
  }

  /// Todos los nombres base de la Biblioteca, del más largo al más corto.
  ///
  /// El orden importa: `ROLIDO CON 1 BRAZO` debe probarse antes que `ROLIDO`,
  /// o el nombre largo nunca se reconocería.
  late final List<String> _nombresOrdenados =
      biblioteca.todos.map((e) => e.nombreBase.toUpperCase()).toSet().toList()
        ..sort((a, b) => b.length.compareTo(a.length));

  /// Busca un nombre de la Biblioteca directamente en el texto de la serie.
  ///
  /// Exige frontera de palabra a ambos lados, para que `N` no coincida dentro
  /// de cualquier palabra. Devuelve `null` si no encuentra nada, para que el
  /// llamante pruebe la resolución por palabras.
  _Resolucion? _buscarEnTextoCrudo(
    String texto,
    int desplazamiento,
    Estilo? estilo,
  ) {
    final enMayusculas = texto.toUpperCase();

    for (final nombre in _nombresOrdenados) {
      if (nombre.length < 3) continue;

      final posicion = enMayusculas.indexOf(nombre);
      if (posicion == -1) continue;
      if (!_tieneFronteraDePalabra(enMayusculas, posicion, nombre.length)) {
        continue;
      }

      final resultado = biblioteca.buscar(nombre, estilo: estilo);

      if (resultado is EjercicioEncontrado) {
        return _Resolucion(resultado.ejercicio, const []);
      }
      if (resultado is EjercicioAmbiguo) {
        return _Resolucion(null, [
          FragmentoPendiente(
            texto: nombre,
            posicionInicio: desplazamiento + posicion,
            posicionFin: desplazamiento + posicion + nombre.length,
            motivo: MotivoPendiente.ambiguo,
            detalle:
                'Existe en '
                '${resultado.estilosPosibles.map((e) => e.nombre).join(', ')}. '
                'Indique el estilo',
          ),
        ]);
      }
    }

    return null;
  }

  /// Índice del `)` que cierra el `(` que está en [desde], o nulo si no cierra.
  static int? _cierreDe(List<Token> tokens, int desde) {
    var profundidad = 0;
    for (var j = desde; j < tokens.length; j++) {
      if (tokens[j].tipo == TipoToken.abreParentesis) profundidad++;
      if (tokens[j].tipo == TipoToken.cierraParentesis) {
        profundidad--;
        if (profundidad == 0) return j;
      }
    }
    return null;
  }

  /// Verdadero si este token separa un tramo del siguiente.
  ///
  /// El `+` es el suyo. El menos largo `−` también, y así escribió
  /// `400 AL (75 Estilo − 25 UW)`.
  ///
  /// **El guion corto `-` no separa nada.** El tokenizador los mete a los dos
  /// en `guion`, y tomarlo por separador partía los nombres de la Biblioteca
  /// que lo llevan dentro: `25 COORD PL-BP + 25N` se leía como tres tramos
  /// —`25 COORD PL`, `BP` y `25N`—, el ejercicio se perdía y `PL` acababa
  /// reportado como implemento. Lo cazó el viaje redondo de un microciclo
  /// entero.
  static bool _separaTramos(Token token) {
    if (token.tipo == TipoToken.mas) return true;
    if (token.tipo != TipoToken.guion) return false;
    return token.texto != '-';
  }

  /// Parte el contenido de un grupo por los separadores de tramo.
  static List<_GrupoDeTramos> _partirEnTramos(
    List<Token> dentro,
    Set<int> masProtegidos,
  ) {
    final grupos = <_GrupoDeTramos>[];
    var actual = <Token>[];

    for (final token in dentro) {
      if (_separaTramos(token) && !masProtegidos.contains(token.inicio)) {
        grupos.add(_GrupoDeTramos(actual));
        actual = <Token>[];
        continue;
      }
      actual.add(token);
    }
    grupos.add(_GrupoDeTramos(actual));

    return grupos;
  }

  /// Convierte los tramos en crudo en tramos de verdad.
  ///
  /// **Reporta sus propios fallos**, en vez de apoyarse en la comprobación de
  /// palabras sospechosas de más abajo.
  ///
  /// Se escribió así cuando esa comprobación solo miraba tokens enteramente en
  /// mayúsculas, y por eso `(25 Rozando superficie + 25N)` desaparecía sin
  /// aviso mientras `(25 ROZANDO SUPERFICIE + 25N)` sí se reportaba. **La
  /// feature 018 quitó ese filtro**, así que las dos puertas dicen ya lo
  /// mismo y esto dejó de ser un parche: sigue siendo lo correcto —quien lee
  /// un tramo sabe mejor qué le faltó que una pasada posterior sobre palabras
  /// sueltas— y ya no compensa nada de nadie.
  _TramosLeidos _resolverTramos({
    required List<_GrupoDeTramos> grupos,
    required String texto,
    required int desplazamiento,
    required Estilo? estilo,
    required int distanciaDeLaRepeticion,
  }) {
    final pendientes = <FragmentoPendiente>[];
    final tramos = <Tramo>[];

    for (final grupo in grupos) {
      if (grupo.tokens.isEmpty) {
        pendientes.add(
          FragmentoPendiente(
            texto: texto.trim(),
            posicionInicio: desplazamiento,
            posicionFin: desplazamiento + texto.length,
            motivo: MotivoPendiente.estructuraNoReconocida,
            detalle: 'falta un tramo entre los separadores',
          ),
        );
        return _TramosLeidos(const [], pendientes);
      }

      final desde = desplazamiento + grupo.tokens.first.inicio;
      final hasta = desplazamiento + grupo.tokens.last.fin;
      final suyo = texto.substring(
        grupo.tokens.first.inicio,
        grupo.tokens.last.fin,
      );

      final numero = grupo.tokens.firstWhere(
        (t) => t.tipo == TipoToken.numero,
        orElse: () => grupo.tokens.first,
      );

      if (numero.tipo != TipoToken.numero) {
        pendientes.add(
          FragmentoPendiente(
            texto: suyo,
            posicionInicio: desde,
            posicionFin: hasta,
            motivo: MotivoPendiente.estructuraNoReconocida,
            detalle: 'un tramo empieza por sus metros',
          ),
        );
        return _TramosLeidos(const [], pendientes);
      }

      // **El nombre de la Biblioteca se busca en el texto crudo, primero.**
      // `COORD PL-BP` lleva `PL` dentro, que es la abreviatura de las palas:
      // partiendo en tokens, ese `PL` se leía como un implemento y el ejercicio
      // se perdía. El analizador de series ya resolvía esto buscando los
      // nombres completos antes de interpretar palabras sueltas, y aquí hace
      // falta por lo mismo.
      final enCrudo = _buscarEnTextoCrudo(suyo, desde, estilo);
      final yaResuelto = enCrudo?.ejercicio;
      final nombreYaResuelto = yaResuelto?.nombreBase.toUpperCase();

      Zona? zonaDelTramo;
      Estilo? estiloDelTramo;
      final modificadoresDelTramo = <Modificador>[];
      var esNormal = false;
      final candidatos = <Token>[];

      // **«Nado» delante de un estilo es el prefijo del nado, no la marca `N`.**
      // El renderizador escribe `75 Nado CI`, y al releerlo «Nado» se tomaba
      // como `N` de nado completo: el tramo volvía con un `N` que él no había
      // escrito y el viaje redondo dejaba de ser redondo.
      final llevaEstiloEscrito = grupo.tokens.any(
        (t) =>
            t.tipo == TipoToken.palabra &&
            glosario.estilo(t.texto) != null &&
            !(t.texto.toUpperCase() == 'M' && t.inicio == numero.fin),
      );

      for (final token in grupo.tokens) {
        if (token.tipo != TipoToken.palabra) continue;

        final palabra = token.texto.toUpperCase();

        // **La `m` de «25m» es la unidad, no mariposa.** En
        // `200 AL (25m Pn E FLECHA + 75 N)` el tokenizador separa `25` de `m`,
        // y `M` es mariposa en el glosario: sin esto, el tramo salía de
        // mariposa por una letra que solo decía «metros». Se distingue por la
        // posición: pegada al número, es unidad.
        if (palabra == 'M' && token.inicio == numero.fin) continue;

        // Lo que ya forma parte del nombre resuelto no se vuelve a interpretar.
        if (nombreYaResuelto != null &&
            nombreYaResuelto.contains(palabra) &&
            palabra.length > 1) {
          continue;
        }

        if (palabra == 'N') {
          esNormal = true;
          continue;
        }

        if (palabra == 'NADO') {
          if (!llevaEstiloEscrito) esNormal = true;
          continue;
        }

        // Modificador propio del tramo: `UW`, `PN`, `BR`. Lo pidió su corpus,
        // en `400 AL (75 Estilo − 25 UW)`.
        final modificadorDelTramo = glosario.modificador(token.texto);
        if (modificadorDelTramo != null) {
          modificadoresDelTramo.add(modificadorDelTramo);
          continue;
        }

        // Estilo propio del tramo, por lo mismo: los 75 de esa línea son de
        // estilos y los 25 no.
        final estiloDelTramoLeido = glosario.estilo(token.texto);
        if (estiloDelTramoLeido != null) {
          estiloDelTramo = estiloDelTramoLeido;
          continue;
        }

        // **Un implemento sí se queda fuera.** En todo su corpus no hay ninguno
        // puesto en una sola mitad, y en esa misma línea las aletas son de la
        // serie entera. Pero tampoco se calla: decir que `AL` no está en la
        // Biblioteca sería mentir, porque es notación suya —solo que no aquí.
        if (glosario.implemento(token.texto) != null) {
          pendientes.add(
            FragmentoPendiente(
              texto: token.texto,
              posicionInicio: desde,
              posicionFin: hasta,
              motivo: MotivoPendiente.estructuraNoReconocida,
              detalle:
                  'un tramo no lleva implementos todavía: ponlo en la serie',
            ),
          );
          return _TramosLeidos(const [], pendientes);
        }

        final zonaLeida = Zona.porAbreviatura(token.texto);
        if (zonaLeida != null) {
          zonaDelTramo = zonaLeida;
          continue;
        }

        candidatos.add(token);
      }

      Ejercicio? ejercicio = yaResuelto;
      if (ejercicio == null && candidatos.isNotEmpty) {
        final nombre = candidatos.map((t) => t.texto).join(' ');

        // **Con el estilo del tramo primero.** En
        // `200 AL (25m Pn E FLECHA + 75 N)` la `E` es del tramo y `FLECHA`
        // existe en los cuatro estilos: buscarla con el estilo de la serie
        // —que ahí no hay— la dejaba ambigua teniendo la respuesta al lado.
        final resultado = biblioteca.buscar(
          nombre,
          estilo: estiloDelTramo ?? estilo,
        );

        if (resultado is EjercicioEncontrado) {
          ejercicio = resultado.ejercicio;
        } else if (resultado is EjercicioAmbiguo) {
          pendientes.add(
            FragmentoPendiente(
              texto: nombre,
              posicionInicio: desde,
              posicionFin: hasta,
              motivo: MotivoPendiente.ambiguo,
              detalle:
                  'Existe en '
                  '${resultado.estilosPosibles.map((e) => e.nombre).join(', ')}. '
                  'Indica el estilo del tramo.',
            ),
          );
          return _TramosLeidos(const [], pendientes);
        } else {
          pendientes.add(
            FragmentoPendiente(
              texto: nombre,
              posicionInicio: desde,
              posicionFin: hasta,
              motivo: MotivoPendiente.ejercicioFueraDeBiblioteca,
              detalle: 'No está en la Biblioteca Oficial (sección 19)',
            ),
          );
          return _TramosLeidos(const [], pendientes);
        }
      }

      // `N` significa nado completo. Si además nombró un ejercicio, manda el
      // ejercicio y la `N` sobra: es más probable que escribiera `N` de nado
      // que que quisiera las dos cosas, y T2 prohíbe guardar ambas.
      if (ejercicio != null) esNormal = false;

      if (numero.valorNumerico == null || numero.valorNumerico! <= 0) {
        pendientes.add(
          FragmentoPendiente(
            texto: suyo,
            posicionInicio: desde,
            posicionFin: hasta,
            motivo: MotivoPendiente.estructuraNoReconocida,
            detalle: 'un tramo mide más de cero metros',
          ),
        );
        return _TramosLeidos(const [], pendientes);
      }

      tramos.add(
        Tramo(
          distancia: numero.valorNumerico!,
          zona: zonaDelTramo,
          ejercicio: ejercicio,
          estilo: estiloDelTramo,
          modificadores: List.unmodifiable(modificadoresDelTramo),
          esNormal: esNormal,
          textoOriginal: suyo.trim(),
        ),
      );
    }

    // S2: un tramo único es la forma simple, no una compuesta.
    if (tramos.length < 2) return _TramosLeidos(const [], pendientes);

    // S1: el patrón tiene que caber un número entero de veces. Si no cabe, la
    // serie se queda simple y él ve qué número falla.
    final suma = tramos.fold(0, (total, tramo) => total + tramo.distancia);
    if (suma > distanciaDeLaRepeticion || distanciaDeLaRepeticion % suma != 0) {
      pendientes.add(
        FragmentoPendiente(
          texto: texto.trim(),
          posicionInicio: desplazamiento,
          posicionFin: desplazamiento + texto.length,
          motivo: MotivoPendiente.estructuraNoReconocida,
          detalle:
              'los tramos suman $suma m y no caben un número entero de '
              'veces en los $distanciaDeLaRepeticion m de la repetición',
        ),
      );
      return _TramosLeidos(const [], pendientes);
    }

    return _TramosLeidos(List.unmodifiable(tramos), pendientes);
  }

  static bool _tieneFronteraDePalabra(String texto, int inicio, int longitud) {
    bool esAlfanumerico(String c) => RegExp(r'[A-Za-zÁÉÍÓÚÜÑ0-9]').hasMatch(c);

    if (inicio > 0 && esAlfanumerico(texto[inicio - 1])) return false;

    final fin = inicio + longitud;
    if (fin < texto.length && esAlfanumerico(texto[fin])) return false;

    return true;
  }

  /// Intenta formar el nombre de un ejercicio con las palabras sobrantes.
  ///
  /// Prueba primero la secuencia completa y va acortando, para reconocer
  /// nombres de varias palabras como `PUNTO MUERTO` o `TOCAR AXILA`.
  _Resolucion _resolverEjercicio(
    List<Token> candidatos,
    String texto,
    int desplazamiento,
    Estilo? estilo,
  ) {
    if (candidatos.isEmpty) {
      return const _Resolucion(null, []);
    }

    for (var longitud = candidatos.length; longitud >= 1; longitud--) {
      for (var inicio = 0; inicio + longitud <= candidatos.length; inicio++) {
        final grupo = candidatos.sublist(inicio, inicio + longitud);
        final nombre = grupo.map((t) => t.texto).join(' ');

        final resultado = biblioteca.buscar(nombre, estilo: estilo);

        if (resultado is EjercicioEncontrado) {
          return _Resolucion(resultado.ejercicio, const []);
        }
        if (resultado is EjercicioAmbiguo) {
          return _Resolucion(null, [
            FragmentoPendiente(
              texto: nombre,
              posicionInicio: desplazamiento + grupo.first.inicio,
              posicionFin: desplazamiento + grupo.last.fin,
              motivo: MotivoPendiente.ambiguo,
              detalle:
                  'Existe en ${resultado.estilosPosibles.map((e) => e.nombre).join(', ')}. '
                  'Indique el estilo',
            ),
          ]);
        }
      }
    }

    // Ninguna combinación coincidió. Si alguna palabra suelta parece un
    // ejercicio —no es notación conocida—, se reporta.
    //
    // **Y en minúscula también, cuando eran todo lo que la serie traía**
    // (hallazgo 6 de la 018).
    //
    // Hasta esta feature el filtro exigía `t.texto == t.texto.toUpperCase()`,
    // así que `25 ROZANDO SUPERFICIE` avisaba y `25 Rozando superficie`
    // desaparecía sin una palabra. El defecto era invisible porque **los
    // ejemplos de las pruebas están escritos en mayúsculas**, como la sección
    // 14 del documento; él escribe en su hoja con la primera en mayúscula.
    //
    // ## Y quitarlo a secas reportó de más, que es el otro modo de fallar
    //
    // Medido sobre su corpus: `100 Nado Espalda continuo (A1)` empezaba a
    // avisar de que `continuo` no está en la Biblioteca, y
    // `200 PU/Pp E (50 c/brazo)` de `c/brazo`. Las dos son suyas y las dos son
    // válidas: `continuo` describe el nado y `c/brazo` es «cada brazo».
    // Convertir un silencio en un muro de avisos sobre notación correcta no es
    // arreglarlo, porque un aviso que sale siempre no se lee.
    //
    // Resulta que el filtro de mayúsculas era un vocabulario disfrazado: «le
    // lo que él escribe en mayúsculas es un nombre de ejercicio». Acertaba
    // casi siempre y fallaba justo donde no escribe así.
    //
    // ## El discriminador, que no mira cómo teclea
    //
    // Si la serie **no declaró estilo**, estas palabras son todo lo que traía,
    // y entonces solo pueden haber querido ser el nombre de un ejercicio: se
    // reportan como vengan escritas. Si la serie sí declaró estilo, lo que
    // sobra son descriptores y se mantiene la regla de antes, que pide
    // mayúsculas.
    //
    // Es **aditivo a propósito**: nada de lo que se reportaba deja de
    // reportarse. Lo medido en el corpus entero confirma que no calla ninguno
    // de los que ya avísaba.
    //
    // Lo que sobra junto a un estilo declarado —si `continuo` y `c/brazo`
    // deberían entrar en el glosario en vez de pasar en silencio— es
    // vocabulario suyo, así que es decisión suya y queda preguntado.
    //
    // La guarda de longitud se queda, y no es lo mismo: `N`, `E`, `P` son
    // notación de una letra y reportarlas haría ilegible cualquier sesión.
    final largas = candidatos.where((t) => t.texto.length > 1).toList();
    final hayMayusculas = largas.any((t) => t.texto == t.texto.toUpperCase());
    final sospechosas = (hayMayusculas || estilo == null)
        ? largas
        : const <Token>[];

    if (sospechosas.isNotEmpty) {
      final nombre = sospechosas.map((t) => t.texto).join(' ');
      return _Resolucion(null, [
        FragmentoPendiente(
          texto: nombre,
          posicionInicio: desplazamiento + sospechosas.first.inicio,
          posicionFin: desplazamiento + sospechosas.last.fin,
          motivo: MotivoPendiente.ejercicioFueraDeBiblioteca,
          detalle: 'No está en la Biblioteca Oficial (sección 19)',
        ),
      ]);
    }

    return const _Resolucion(null, []);
  }
}

/// Un tramo sin resolver: los tokens que lo escriben, tal como vinieron.
class _GrupoDeTramos {
  const _GrupoDeTramos(this.tokens);

  final List<Token> tokens;
}

/// Lo que salió de leer un grupo de tramos.
class _TramosLeidos {
  const _TramosLeidos(this.tramos, this.pendientes);

  final List<Tramo> tramos;
  final List<FragmentoPendiente> pendientes;
}

class _Trozo {
  const _Trozo(this.texto, this.desplazamiento);

  final String texto;
  final int desplazamiento;
}

class _Resolucion {
  const _Resolucion(this.ejercicio, this.pendientes);

  final Ejercicio? ejercicio;
  final List<FragmentoPendiente> pendientes;
}
