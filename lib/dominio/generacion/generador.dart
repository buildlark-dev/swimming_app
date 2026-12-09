/// Generador determinista de microciclos.
///
/// Contrato: `specs/002-generador-microciclos/contracts/generacion.md`.
///
/// Compone el plan a partir de las reglas ya codificadas, de arriba hacia
/// abajo: volumen, zonas, técnica, estilos, partes y finalmente ejercicios.
/// El cumplimiento sale del reparto, no de comprobar al final.
///
/// **Sin azar.** Ninguna decisión depende de una semilla, del reloj ni del
/// orden de un mapa. Misma petición, mismo plan.
library;

import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/biblioteca/indice_terminos.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/generacion/como_se_escribe_una_serie.dart';
import 'package:natacion_app/dominio/generacion/como_se_lee_la_sesion.dart';
import 'package:natacion_app/dominio/generacion/compositor_sesion.dart';
import 'package:natacion_app/dominio/generacion/descansos.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/presupuesto.dart';
import 'package:natacion_app/dominio/generacion/reparto.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/generacion/ritmos.dart';
import 'package:natacion_app/dominio/generacion/selector_ejercicios.dart';
import 'package:natacion_app/dominio/generacion/validacion_peticion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/notacion/renderizador.dart';

class Generador {
  Generador({required this.biblioteca, IndiceTerminos? indice})
    : indice = indice ?? IndiceTerminos.vacio(),
      _selector = SelectorEjercicios(
        biblioteca,
        indice: indice ?? IndiceTerminos.vacio(),
      );

  final Biblioteca biblioteca;

  /// Vocabulario de diagnóstico del entrenador. Sin él, un diagnóstico se
  /// reporta como vacío en lugar de resolverse con un ejercicio aproximado.
  final IndiceTerminos indice;

  final SelectorEjercicios _selector;

  static const ValidacionPeticion _validacion = ValidacionPeticion();
  static const Renderizador _renderizador = Renderizador();

  /// Genera el microciclo, o explica por qué no se puede.
  ///
  /// Valida **antes** de repartir, para que ningún plan a medias llegue a
  /// existir.
  ResultadoGeneracion generar(PeticionGeneracion peticion) {
    final impedimentos = _validacion.validar(peticion);
    if (impedimentos.isNotEmpty) {
      return GeneracionImposible(impedimentos);
    }

    // **El presupuesto puede negarse desde la feature 014**: el objetivo de
    // una semana depende de dónde cae en su mesociclo, y un escalón que saca
    // el volumen del rango de la categoría es un impedimento. El motor no
    // recorta: una semana recortada deja de ser la que la regla pidió.
    final presupuestado = calcularPresupuesto(peticion);
    if (presupuestado is NoSePudoPresupuestar) {
      return GeneracionImposible(presupuestado.impedimentos);
    }

    final presupuesto = (presupuestado as PresupuestoListo).presupuesto;
    final supuestos = <Supuesto>[];
    final vacios = <VacioDeBiblioteca>[];
    final avisos = <String>[];

    // La comprobación de duración se apoya en una estimación nuestra, no en
    // una regla del entrenador: queda declarada dentro del plan.
    supuestos.add(
      const Supuesto(
        descripcion: 'Ritmo medio estimado por categoría',
        motivo: descripcionDelSupuesto,
      ),
    );

    // **Y el de los descansos, solo cuando se usa.** Con velocidad crítica
    // medida los tiempos se calculan y no hay nada que declarar; sin ella se
    // estiman, y el plan lo dice en lugar de que parezcan calculados.
    if (peticion.ritmoCriticoPor100 == null) {
      supuestos.add(
        const Supuesto(
          descripcion: 'Descanso estimado por zona, sin velocidad crítica',
          motivo: descripcionDelSupuestoDeDescanso,
        ),
      );
    }

    for (final lesion in peticion.lesiones) {
      avisos.add(
        'Lesión o limitación declarada: «$lesion». El plan NO se adaptó por '
        'ella: la Biblioteca declara qué corrige cada ejercicio, no qué está '
        'contraindicado.',
      );
    }

    final microciclo = Microciclo(
      id: 'mc-1',
      nombre: peticion.componenteAcentuado.trim(),
      orden: 1,
      objetivo: _objetivoDelMicrociclo(peticion),
    );

    final sesiones = <Sesion>[];
    for (var i = 0; i < presupuesto.sesiones; i++) {
      final resultado = _componerSesion(
        peticion,
        presupuesto,
        i,
        microciclo.id,
      );
      sesiones.add(resultado.sesion);
      vacios.addAll(resultado.vacios);
    }

    final plan = Plan(
      nombre: 'Microciclo: ${microciclo.nombre}',
      categoria: peticion.categoria,
      estiloObjetivo: peticion.estiloObjetivo,
      pruebaObjetivo: peticion.pruebaObjetivo,
      longitudPiscina: peticion.longitudPiscina,
      fechaInicio: peticion.diasEfectivos.isEmpty
          ? null
          : peticion.diasEfectivos.first,
      fechaFin: peticion.diasEfectivos.isEmpty
          ? null
          : peticion.diasEfectivos.last,
      faseAtr: peticion.faseAtr,
      microciclos: [microciclo],
      sesiones: sesiones,
      origen: OrigenPlan.automatico,
      // Viaja con el plan: la auditoría mide una semana contra el objetivo de
      // su semana, y sin esto mediría una primera semana de Acumulación
      // —A1-A2 pura a propósito— contra el envolvente del mesociclo entero.
      semanaDelMesociclo: peticion.semanaDelMesociclo,
      semanasDelMesociclo: peticion.semanasDelMesociclo,
    );

    return MicrocicloGenerado(
      plan: plan,
      supuestos: supuestos,
      vaciosDeBiblioteca: _sinRepetir(vacios),
      avisos: avisos,
    );
  }

  _SesionCompuesta _componerSesion(
    PeticionGeneracion peticion,
    Presupuesto presupuesto,
    int indice,
    String microcicloId,
  ) {
    final unidad = peticion.longitudPiscina;
    final volumen = presupuesto.metrosPorSesion[indice];
    final zonas = presupuesto.zonasDeSesion(indice);

    final estilo = _estiloDeSesion(peticion, presupuesto, indice);

    // **El foco técnico de esta sesión**, distinto del de sus hermanas
    // (hallazgo 7). La serie central sigue en el estilo objetivo.
    final estiloTecnico = _estiloTecnicoDeSesion(peticion, presupuesto, indice);

    final bloques = componerSesion(
      volumenSesion: volumen,
      zonasDeSesion: zonas,
      unidad: unidad,
    );

    // Presupuesto técnico de esta sesión, proporcional al total.
    final tecnicosSesion = cuantizar(
      (presupuesto.metrosTecnicos / presupuesto.sesiones).round(),
      unidad,
    );

    final vacios = <VacioDeBiblioteca>[];
    var tecnicosColocados = 0;

    final partes = <TipoParte, List<Serie>>{
      TipoParte.inicial: [],
      TipoParte.central: [],
      TipoParte.cierre: [],
    };

    for (final bloque in bloques) {
      final admiteTecnica = bloque.tipo == TipoParte.inicial || bloque.esPreSet;
      final faltanTecnicos = tecnicosSesion - tecnicosColocados;

      // **Cuatro drills, no dos.** Su `8×50 TEC E` recorre cuatro ejercicios
      // con dos repeticiones cada uno; con dos el motor repetía de más.
      final seleccion = admiteTecnica && faltanTecnicos > 0
          ? _selector.elegir(
              estilo: estiloTecnico,
              diagnostico: peticion.diagnosticoTecnico,
              cuantos: 4,
              desplazamiento: indice * 2 + (bloque.esPreSet ? 1 : 0),
            )
          : const SeleccionEjercicios(ejercicios: []);

      vacios.addAll(seleccion.vacios);

      // **En qué distancias se escribe este bloque.** La serie principal sale
      // de la prueba objetivo —modelar la prueba es suyo—; el resto, de lo que
      // la categoría sostiene, estrechado por la fase.
      final esLaPrincipal =
          bloque.tipo == TipoParte.central && !bloque.esPreSet;
      final deLaPrueba = distanciaDeLaPrincipal(
        peticion.pruebaObjetivo,
        peticion.categoria,
      );
      final distanciasDelNado = esLaPrincipal && deLaPrueba != null
          ? <int>[deLaPrueba, if (deLaPrueba > 50) 50]
          : distanciasPara(peticion.categoria, peticion.faseAtr);

      final series = _seriesDeBloque(
        bloque: bloque,
        estilo: estilo,
        peticion: peticion,
        categoria: peticion.categoria,
        distanciasDelNado: distanciasDelNado,
        complementario: _complementario(peticion),
        porcentajeComplementario: _porcentajeComplementario(peticion),
        unidad: unidad,
        ejercicios: seleccion.ejercicios,
        metrosTecnicosPendientes: faltanTecnicos,
        esCierre: bloque.tipo == TipoParte.cierre,
      );

      for (final serie in series) {
        if (serie.esTecnica) tecnicosColocados += serie.metros;
      }

      partes[bloque.tipo]!.addAll(series);
    }

    final compuestas = [
      for (final tipo in TipoParte.values)
        Parte(
          tipo: tipo,
          textoOriginal: _renderizador.series(partes[tipo]!),
          series: partes[tipo]!,
        ),
    ];

    // **La sesión se describe después de componerla, leyéndola.**
    //
    // Antes se describía desde `zonas`, el presupuesto de la sesión, por la
    // vía de la zona dominante: la banda con más metros. Esa es casi siempre
    // A1, así que una sesión con 1 500 m de A1 y 100 m de Máx se presentaba
    // como «técnica a muy baja intensidad». La cuenta era correcta y la frase
    // era falsa, y el entrenador la leyó así en su mes de prueba.
    //
    // Lo que cambia lo que ella tiene que hacer es la banda más dura, no la
    // más larga, y para saber cuál es hay que mirar las series que de verdad
    // quedaron compuestas.
    final sinDescribir = Sesion(microcicloId: microcicloId, partes: compuestas);
    final lectura = comoSeLeeLaSesion(sinDescribir, fase: peticion.faseAtr);

    final sesion = Sesion(
      microcicloId: microcicloId,
      fecha: indice < peticion.diasEfectivos.length
          ? peticion.diasEfectivos[indice]
          : null,
      objetivoTecnico: _objetivoTecnico(peticion, estiloTecnico),
      objetivoFisiologico: lectura.descripcion,
      rpePrevisto: lectura.rpePrevisto,
      variablesMonitoreo: const [
        'Cuenta de brazadas',
        'Splits parejos',
        'Técnica bajo fatiga',
      ],
      partes: compuestas,
    );

    return _SesionCompuesta(sesion, vacios);
  }

  /// Convierte los metros por zona de un bloque en series concretas.
  ///
  /// **El reparto de estilos ocurre dentro de la sesión, no entre sesiones.**
  /// Asignar un estilo a cada sesión completa hacía imposible el 80-85% que la
  /// sección 13 prescribe: el 82% de tres sesiones no es un número entero de
  /// sesiones, y salía el 100% del estilo objetivo. Sus propias sesiones
  /// mezclan los dos estilos en la misma serie central.
  List<Serie> _seriesDeBloque({
    required ReparteParte bloque,
    required Estilo estilo,
    required Estilo? complementario,
    required int porcentajeComplementario,
    required int unidad,
    required List<Ejercicio> ejercicios,
    required int metrosTecnicosPendientes,
    required bool esCierre,
    required Categoria categoria,
    required List<int> distanciasDelNado,
    required PeticionGeneracion peticion,
  }) {
    final series = <Serie>[];
    var tecnicosRestantes = metrosTecnicosPendientes;
    var indiceEjercicio = 0;

    for (final zona in ordenDeZonas) {
      var metros = bloque.metrosPorZona[zona] ?? 0;
      if (metros <= 0) continue;

      // **El nado de apertura, y va primero.**
      //
      // Sus hojas empiezan la inicial nadando: `300 Nado Libre (A1)`, y solo
      // después viene la técnica. El motor metía la técnica en la primera
      // línea, así que la sesión arrancaba con un drill en frío. La metodología
      // lo respalda —la parte inicial prepara antes de exigir—, y él eligió que
      // la apertura sea **proporcional al volumen** y no una cifra fija, así
      // que sale de los metros de A1 de esta parte y no de un 300 copiado.
      //
      // Solo en la inicial y solo en A1: un pre-set no abre nada, y abrir en AT
      // es lo contrario de abrir.
      if (bloque.tipo == TipoParte.inicial && zona == Zona.a1) {
        // **Y sale del nado, no de la técnica.** Al principio la apertura se
        // llevaba cuatro décimas de A1 sin mirar, y el trabajo técnico de la
        // sesión cayó del 50% que él declara al 36%: la técnica cabía en A1 y
        // la apertura la desalojaba. Su hoja abre nadando **y además** hace su
        // técnica, así que la apertura solo puede ocupar los metros de A1 que
        // la técnica no reclama.
        final sinReclamar = metros - tecnicosRestantes;
        final deseada = (metros * fraccionDeApertura).round();
        final cabe = deseada < sinReclamar ? deseada : sinReclamar;

        // **Un largo como mínimo, y de ahí no baja.** En Iniciación la técnica
        // reclama toda la parte inicial —su sesión entera es técnica— y sin
        // este mínimo la sesión de quien está aprendiendo a nadar arrancaba con
        // un ejercicio en frío, que es justo a quien peor le sienta. Un largo
        // es lo que cuesta, y lo paga la técnica solo en ese caso.
        final apertura = cuantizar(cabe > unidad ? cabe : unidad, unidad);
        if (apertura > 0) {
          for (final escrita in comoSeEscribe(
            metros: apertura,
            distancias: distanciasDelNado,
            unidad: unidad,
          )) {
            series.addAll(
              _seriesDe(
                escrita: escrita,
                zona: zona,
                estilo: estilo,
                peticion: peticion,
              ),
            );
          }
          metros -= apertura;
          if (metros <= 0) continue;
        }
      }

      // Parte de los metros de esta zona van al estilo complementario.
      final paraComplementario = complementario == null
          ? 0
          : cuantizar(
              (metros * porcentajeComplementario / 100).round(),
              unidad,
            );
      final paraObjetivo = metros - paraComplementario;

      for (final tramo in [
        (estilo, paraObjetivo),
        if (paraComplementario > 0) (complementario!, paraComplementario),
      ]) {
        final estiloTramo = tramo.$1;
        final metrosTramo = tramo.$2;
        if (metrosTramo <= 0) continue;

        // Los metros técnicos se cubren con ejercicios de la Biblioteca; el
        // resto es nado completo.
        final tecnicos = ejercicios.isEmpty
            ? 0
            : (tecnicosRestantes < metrosTramo
                  ? tecnicosRestantes
                  : metrosTramo);

        if (tecnicos > 0) {
          tecnicosRestantes -= tecnicos;

          // **Los drills rotan dentro de la serie.** Su `8×50 TEC E` recorre
          // cuatro ejercicios, dos repeticiones cada uno; el motor repetía
          // uno solo. Cada trozo de la compuesta se lleva el siguiente.
          for (final escrita in comoSeEscribe(
            metros: tecnicos,
            distancias: distanciasTecnicas(categoria),
            unidad: unidad,
          )) {
            final ejercicio = ejercicios[indiceEjercicio % ejercicios.length];
            indiceEjercicio++;

            series.addAll(
              _seriesDe(
                escrita: escrita,
                zona: zona,
                estilo: estiloTramo,
                peticion: peticion,
                ejercicio: ejercicio,
              ),
            );
          }
        }

        final restantes = metrosTramo - tecnicos;
        if (restantes > 0) {
          for (final escrita in comoSeEscribe(
            metros: restantes,
            distancias: distanciasDelNado,
            unidad: unidad,
          )) {
            series.addAll(
              _seriesDe(
                escrita: escrita,
                zona: zona,
                estilo: estiloTramo,
                peticion: peticion,
                modificadores: esCierre
                    ? const [Modificador.recuperacion]
                    : const [],
              ),
            );
          }
        }
      }
    }

    return series;
  }

  /// Convierte una serie escrita en la serie del plan.
  ///
  /// **La decisión de en qué distancia se escribe ya está tomada** por
  /// `comoSeEscribe`, que es quien sabe qué sostiene la categoría, qué acorta
  /// la fase y cómo se parte lo que no cabe. Aquí solo se viste.
  ///
  /// Devuelve una lista y no una serie porque lo que no cabe en una serie
  /// limpia **no se escribe como un resto suelto**: `comoSeEscribe` devuelve
  /// vacío, y un bloque sin forma se queda sin series en lugar de salir como
  /// un `575` colgando. Era de donde venían `650 O. KICK` y `11×50`.
  List<Serie> _seriesDe({
    required SerieEscrita escrita,
    required Zona zona,
    required Estilo estilo,
    required PeticionGeneracion peticion,
    Ejercicio? ejercicio,
    List<Modificador> modificadores = const [],
  }) => [
    Serie(
      repeticiones: escrita.repeticiones,
      distancia: escrita.distancia,
      zona: zona,
      estilo: estilo,
      ejercicio: ejercicio,
      modificadores: modificadores,
      tiempoSalida: _tiempoDeSalida(
        distancia: escrita.distancia,
        zona: zona,
        peticion: peticion,
      ),
    ),
  ];

  /// El tiempo de salida de una repetición, por los dos caminos.
  ///
  /// **Con velocidad crítica medida se calcula**: el ritmo de la zona es un
  /// porcentaje de ella, declarado en la sección 9, y de ahí sale lo que dura
  /// la repetición. **Sin ella se estima** con el ritmo medio de la categoría
  /// —que ya viaja declarado como supuesto dentro del plan— y se le suma el
  /// descanso de la zona.
  ///
  /// Una desconocida con mes de prueba no tiene marcas, así que va siempre por
  /// el segundo. Es su caso y no un respaldo.
  Duration? _tiempoDeSalida({
    required int distancia,
    required Zona zona,
    required PeticionGeneracion peticion,
  }) {
    final segundos = _segundosNadando(distancia, zona, peticion);
    if (segundos == null) return null;

    return tiempoDeSalida(segundosNadando: segundos, zona: zona);
  }

  double? _segundosNadando(
    int distancia,
    Zona zona,
    PeticionGeneracion peticion,
  ) {
    final critico = peticion.ritmoCriticoPor100;
    final ritmo = zona.ritmo;

    if (critico != null && ritmo != null) {
      // El porcentaje de velocidad crítica es de **velocidad**: nadar al 80%
      // de ella lleva 1/0,8 del tiempo, no 0,8.
      final porcentaje = (ritmo.minimo + (ritmo.maximo ?? ritmo.minimo)) / 2;
      if (porcentaje <= 0) return null;

      return critico * (distancia / 100) * (100 / porcentaje);
    }

    // **Sin velocidad crítica no hay tiempo, y eso lo destapó la tabla.**
    //
    // El único ritmo que el motor tiene sin ella es
    // `ritmoMedioMetrosPorMinuto`, y **no es un ritmo de nado**: es una media
    // por categoría que incluye las pausas de la sesión entera, hecha para
    // contestar si el volumen cabe en sesenta minutos. Usarla aquí daba un 50
    // de A1 saliendo cada 2'25", que es media sesión por repetición.
    //
    // La fracción de descanso está codificada y probada —`descansos.dart`— y
    // le falta un solo dato para servir: cuánto tarda en nadar un 100 una
    // nadadora típica de cada categoría. Ese número es del entrenador, y hasta
    // que lo dé la serie sale sin tiempo, que es como salía antes. Escribir
    // uno inventado sería peor que no escribir ninguno: se lee como una
    // instrucción.
    return null;
  }

  /// Estilo dominante de una sesión.
  ///
  /// Solo Tecnificación impone el estilo por sesión, por su regla de
  /// alternancia. En el resto, el estilo dominante es el objetivo y el
  /// complementario se reparte **dentro** de cada sesión.
  Estilo _estiloDeSesion(
    PeticionGeneracion peticion,
    Presupuesto presupuesto,
    int indice,
  ) {
    if (peticion.categoria.tieneAlternanciaObligatoria) {
      const secuencia = [Estilo.pecho, Estilo.mariposa];
      return secuencia[indice % secuencia.length];
    }

    return peticion.estiloObjetivo;
  }

  /// El estilo del trabajo técnico de esta sesión. **Rota.**
  ///
  /// Es la hoja «Rotación de estilos en la parte inicial» de su macrociclo,
  /// que recorre Libre, Espalda, Pecho y Mariposa a lo largo de las 39
  /// sesiones. La serie central sigue siendo del estilo objetivo: lo que rota
  /// es la técnica, no la prueba.
  ///
  /// **La cuenta sigue a lo largo del mesociclo**, no se reinicia cada semana:
  /// con la posición declarada, la sesión 1 de la semana 2 continúa donde
  /// acabó la semana 1. Sin posición —un microciclo suelto— cuenta desde el
  /// principio, que es todo lo que se puede saber.
  Estilo _estiloTecnicoDeSesion(
    PeticionGeneracion peticion,
    Presupuesto presupuesto,
    int indice,
  ) {
    if (peticion.categoria.tieneAlternanciaObligatoria) {
      return _estiloDeSesion(peticion, presupuesto, indice);
    }

    // **Con diagnóstico no se rota, y lo encontró una prueba.** La sección 15
    // dice que la selección de ejercicios técnicos parte del error observado;
    // un error visto en Libre se corrige con ejercicios de Libre. Rotar el
    // estilo técnico rompía ese vínculo: el motor pedía a la Biblioteca un
    // ejercicio de Espalda para un error de agarre y declaraba un vacío que
    // no existe.
    //
    // Su rotación de agosto es la de un trabajo técnico general, sin un error
    // concreto detrás. Donde él sí señaló uno, el trabajo se queda donde lo
    // vio.
    if (peticion.tieneDiagnostico) {
      return _estiloDeSesion(peticion, presupuesto, indice);
    }

    const rotacion = [
      Estilo.libre,
      Estilo.espalda,
      Estilo.pecho,
      Estilo.mariposa,
    ];

    final semana = peticion.semanaDelMesociclo ?? 1;
    final corrido = (semana - 1) * presupuesto.sesiones + indice;

    return rotacion[corrido % rotacion.length];
  }

  /// Estilo complementario del objetivo, según la sección 13.
  ///
  /// Nulo cuando la categoría no está sujeta a la priorización, o cuando el
  /// estilo objetivo no tiene una definida.
  Estilo? _complementario(PeticionGeneracion peticion) {
    if (peticion.categoria.tieneAlternanciaObligatoria) return null;
    if (!peticion.categoria.usaAtr) return null;

    final prioridad = PriorizacionEstilos.para(peticion.estiloObjetivo);
    if (prioridad == null || prioridad.estilosComplementarios.isEmpty) {
      return null;
    }

    return prioridad.estilosComplementarios.first;
  }

  /// Punto medio del rango complementario prescrito.
  int _porcentajeComplementario(PeticionGeneracion peticion) {
    final prioridad = PriorizacionEstilos.para(peticion.estiloObjetivo);
    if (prioridad == null) return 0;

    return ((prioridad.rangoComplementario.minimo +
                prioridad.rangoComplementario.maximo) /
            2)
        .round();
  }

  String _objetivoDelMicrociclo(PeticionGeneracion peticion) =>
      'Componente acentuado: ${peticion.componenteAcentuado.trim()}. '
      'Prueba objetivo: ${peticion.pruebaObjetivo.trim()}.';

  String _objetivoTecnico(PeticionGeneracion peticion, Estilo estilo) {
    if (peticion.tieneDiagnostico) {
      return 'Corregir ${peticion.diagnosticoTecnico.first} en '
          '${estilo.nombre}';
    }
    return '${peticion.componenteAcentuado.trim()} en ${estilo.nombre}';
  }

  List<VacioDeBiblioteca> _sinRepetir(List<VacioDeBiblioteca> vacios) {
    final vistos = <String>{};
    final resultado = <VacioDeBiblioteca>[];

    for (final vacio in vacios) {
      final clave = '${vacio.errorDiagnosticado}|${vacio.estilo.name}';
      if (vistos.add(clave)) resultado.add(vacio);
    }

    return resultado;
  }
}

class _SesionCompuesta {
  const _SesionCompuesta(this.sesion, this.vacios);

  final Sesion sesion;
  final List<VacioDeBiblioteca> vacios;
}
