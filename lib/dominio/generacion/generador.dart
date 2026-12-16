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
import 'package:natacion_app/dominio/entidades/tramo.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/generacion/implementos.dart';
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

    // **Lo que avisa y no impide** (su hallazgo 3, 2026-12-15). El volumen
    // mínimo de la categoría dejó de bloquear y pasó a decirse: el plan se
    // genera y él decide si recorta el volumen o alarga la sesión.
    for (final aviso in _validacion.avisos(peticion)) {
      avisos.add(aviso.explicacion);
    }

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
      final admiteTecnica =
          bloque.tipo == TipoParte.inicial ||
          bloque.esPreSet ||
          _laPrincipalAdmiteTecnica(peticion.categoria);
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
        esLaPrincipal: esLaPrincipal,
        esCierre: bloque.tipo == TipoParte.cierre,
      );

      for (final serie in series) {
        if (serie.esTecnica) tecnicosColocados += serie.metros;
      }

      partes[bloque.tipo]!.addAll(series);
    }

    _conFinalFuerte(partes);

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
  /// Escribe las series de un bloque.
  ///
  /// **El orden importa y es el de su hoja**: se abre nadando, luego el trabajo
  /// técnico, y después el nado de la sesión.
  ///
  /// Lo que esto viene a quitar es la fragmentación de fondo. El bloque se
  /// trocea por zona y por estilo antes de escribirse, y la técnica se repartía
  /// **dentro de cada trozo**, así que la rotación de cuatro drills arrancaba de
  /// nuevo en cada uno y salían líneas de 50 y de 25 del mismo ejercicio una
  /// detrás de otra:
  ///
  /// ```
  /// 50 BAND (A1)      ← el mismo ejercicio
  /// 25 BAND (A1)      ← partido por dónde cayó el corte de zona
  /// 50 RUT L (A1)
  /// 25 RUT L (A1)
  /// ```
  ///
  /// Ahora la técnica se reparte **una vez por bloque**, en la zona más suave y
  /// en el estilo objetivo, que es donde un drill tiene sentido: un ejercicio
  /// técnico en AT no es un ejercicio técnico. El nado se queda con lo que
  /// sobra, y ese sí se trocea por zonas, porque las zonas son del nado.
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
    required bool esLaPrincipal,
  }) {
    final series = <Serie>[];

    // Lo que queda por repartir de cada zona. Se va gastando: primero la
    // apertura, luego la técnica, y el nado se lleva el resto.
    final disponible = <Zona, int>{};
    for (final zona in Zona.values) {
      final metros = bloque.metrosPorZona[zona] ?? 0;
      if (metros > 0) disponible[zona] = metros;
    }
    if (disponible.isEmpty) return series;

    // La zona más suave del bloque: donde van los drills y donde se abre.
    final laMasSuave = disponible.keys.first;

    // **La apertura se reserva antes de repartir la técnica.**
    //
    // Al contrario daba un largo suelto: la técnica se quedaba con toda la zona
    // más suave y a la apertura no le sobraba nada. Su hoja abre con 300 sobre
    // una inicial de 800, así que esos metros no son de la técnica, y la que no
    // cabe aquí se coloca en los otros bloques, que también la admiten.
    final apertura = bloque.tipo == TipoParte.inicial
        ? _laApertura(enLaZona: disponible[laMasSuave]!, unidad: unidad)
        : 0;

    // **Cuánta técnica lleva este bloque, y de qué zonas sale.**
    //
    // De la más suave primero, y de la siguiente solo cuando la primera se
    // acaba. Con la técnica encerrada en A1 el trabajo técnico de la sesión se
    // quedaba en el 41% frente al 50% que él declara: su A1 de Acumulación no
    // da para la mitad de la sesión **y además** los 300 de apertura. Un drill
    // en A2 se sostiene —su `8×50 TEC E / 20"` no es un paseo—; uno en AT no, y
    // ahí no llega nunca porque las zonas se recorren de suave a dura.
    final libreParaTecnica = <Zona, int>{
      for (final entrada in disponible.entries)
        entrada.key: entrada.key == laMasSuave
            ? entrada.value - apertura
            : entrada.value,
    };
    final tecnicosPorZona = ejercicios.isEmpty
        ? const <Zona, int>{}
        : _reparteEnZonas(
            metros: metrosTecnicosPendientes,
            disponible: libreParaTecnica,
            unidad: unidad,
            paso: unidad * 2,
          );
    final tecnicos = tecnicosPorZona.values.fold(0, (a, b) => a + b);

    // **El nado de apertura, y va primero.**
    //
    // Sus hojas empiezan la inicial nadando: `300 Nado Libre (A1)`, y solo
    // después viene la técnica. El motor metía la técnica en la primera línea,
    // así que la sesión arrancaba con un drill en frío. La metodología lo
    // respalda —la parte inicial prepara antes de exigir— y él eligió que la
    // apertura sea **proporcional al volumen** y no una cifra fija, así que
    // sale de los metros de la zona más suave y no de un 300 copiado.
    //
    // Solo en la inicial: un pre-set no abre nada, y el bloque principal
    // tampoco.
    if (bloque.tipo == TipoParte.inicial) {
      if (apertura > 0) {
        series.addAll(
          _escribir(
            metros: apertura,
            distancias: distanciasDelNado,
            unidad: unidad,
            zona: laMasSuave,
            estilo: estilo,
            parte: bloque.tipo,
            peticion: peticion,
            cerradoSiCabe: true,
          ),
        );
        disponible[laMasSuave] = disponible[laMasSuave]! - apertura;
      }
    }

    // Lo que la técnica ya nadó del estilo complementario. El nado se lleva lo
    // que falte, y ni un largo más: el porcentaje es del bloque entero.
    var complementarioPuesto = 0;

    // **La técnica, una vez y con un ejercicio por trozo.**
    //
    // Su `8×50 TEC E` recorre cuatro ejercicios con dos repeticiones cada uno.
    // El reparto va primero y la escritura después: a cada ejercicio le toca su
    // trozo, y cada trozo se escribe entero.
    if (tecnicos > 0) {
      // **Y el estilo complementario también hace técnica.** Su `8×50 TEC E` en
      // una sesión de Libre es exactamente eso: el trabajo técnico del estilo
      // que acompaña. Así que el porcentaje del complementario se cobra aquí
      // antes que del nado, en un tramo entero y no serie a serie, que era de
      // donde salían las migas.
      final deComplementario = complementario == null
          ? 0
          : cuantizar(
              (tecnicos * porcentajeComplementario / 100).round(),
              unidad * 2,
            );
      var indiceEjercicio = 0;

      // Lo del complementario se cobra de las zonas más duras de la técnica,
      // que son las últimas, para que el estilo objetivo se quede con lo más
      // suave y con lo primero que se nada.
      // De las zonas más duras de la técnica, que son las últimas: el estilo
      // objetivo se queda con lo más suave y con lo primero que se nada.
      var faltaComplementario = deComplementario;
      final delComplementarioPorZona = <Zona, int>{};
      for (final entrada in tecnicosPorZona.entries.toList().reversed) {
        if (faltaComplementario < unidad) break;

        final toma = faltaComplementario < entrada.value
            ? faltaComplementario
            : entrada.value;
        delComplementarioPorZona[entrada.key] = toma;
        faltaComplementario -= toma;
        complementarioPuesto += toma;
      }

      for (final esDelComplementario in [false, true]) {
        if (esDelComplementario && deComplementario <= 0) break;

        for (final entrada in tecnicosPorZona.entries) {
          final suyos = delComplementarioPorZona[entrada.key] ?? 0;
          final metrosTramo = esDelComplementario
              ? suyos
              : entrada.value - suyos;
          if (metrosTramo <= 0) continue;

          for (final chunk in comoSeRepartenLosDrills(
            metros: metrosTramo,
            distancias: distanciasTecnicas(categoria, peticion.longitudPiscina),
            unidad: unidad,
            cuantos: ejercicios.length,
            repeticionesPares: !bandasQueAdmitenImpares.contains(entrada.key),
          )) {
            final ejercicio = ejercicios[indiceEjercicio % ejercicios.length];
            indiceEjercicio++;

            for (final escrita in chunk) {
              series.addAll(
                _seriesDe(
                  escrita: escrita,
                  zona: entrada.key,
                  parte: bloque.tipo,
                  estilo: esDelComplementario ? complementario! : estilo,
                  peticion: peticion,
                  ejercicio: ejercicio,
                ),
              );
            }
          }
        }
      }

      for (final entrada in tecnicosPorZona.entries) {
        disponible[entrada.key] = disponible[entrada.key]! - entrada.value;
      }
    }

    // **El estilo complementario, en un trozo y no en migas.**
    //
    // Antes se le quitaba su porcentaje a **cada zona**, así que de un bloque
    // con tres zonas salían tres restos de espalda de 25 metros sueltos entre
    // las series de libre. Su hoja lo escribe de una vez:
    // `6×100 Nado Libre A2  +  2×50 Nado Espalda A1`. Así que se calcula sobre
    // el bloque entero y se cobra de una sola zona, la más gruesa de las que
    // le quedan al nado, que es la que lo absorbe sin deformarse.
    final delComplementario = complementario == null
        ? const <Zona, int>{}
        : _reparteElComplementario(
            bloque: bloque,
            disponible: disponible,
            porcentaje: porcentajeComplementario,
            unidad: unidad,
            yaPuesto: complementarioPuesto,
          );

    // **La serie principal sí va por repeticiones, y solo ella.**
    //
    // Es la zona más dura del bloque central: ahí está el estímulo y sus hojas
    // lo escriben `6×100 Nado Libre A2 / 1'40"`. Todo lo demás —el relleno
    // suave del mismo bloque, el cierre, la apertura— es nado seguido y se
    // escribe cerrado.
    final laMasDura = disponible.keys.last;

    // Y el nado, por zonas, con lo que quedó.
    for (final zona in Zona.values) {
      final metros = disponible[zona] ?? 0;
      if (metros <= 0) continue;

      final paraComplementario = delComplementario[zona] ?? 0;

      for (final tramo in [
        (estilo, metros - paraComplementario),
        if (paraComplementario > 0) (complementario!, paraComplementario),
      ]) {
        if (tramo.$2 <= 0) continue;

        series.addAll(
          _escribir(
            metros: tramo.$2,
            distancias: distanciasDelNado,
            unidad: unidad,
            zona: zona,
            estilo: tramo.$1,
            parte: bloque.tipo,
            peticion: peticion,
            cerradoSiCabe: !(esLaPrincipal && zona == laMasDura),
            modificadores: esCierre
                ? const [Modificador.recuperacion]
                : const [],
          ),
        );
      }
    }

    return _conTransferencias(series);
  }

  /// Convierte parte del trabajo técnico en repeticiones de transferencia.
  ///
  /// `6x50 L (25 ROZAR SUPERFICIE + 25N)`: la nadadora siente la corrección 25
  /// metros y tiene otros 25 para mantenerla nadando normal, **sin pararse**. En
  /// palabras del entrenador, *«esto lo utilizo mucho en transferencia de
  /// ejercicios al nado completo»*. Escribirlo en dos líneas destruiría el
  /// sentido: la transferencia ocurre porque no hay pausa.
  ///
  /// **Con tope, y el tope es la mitad.** Una sesión entera de repeticiones
  /// partidas es el defecto de legibilidad que este proyecto ya entregó una vez.
  /// Él puede escribir las que quiera a mano; el motor se contiene.
  /// El calentamiento acaba despertando el cuerpo, cuando hace falta.
  ///
  /// **La forma es la de su propia línea**: `4x50 (35N + 15A3)`. Setenta por
  /// ciento nadando y treinta acelerando al final, así que el último largo de
  /// la parte inicial deja a la nadadora lista para un bloque central que
  /// aprieta en vez de entrar en frío.
  ///
  /// Y los 35 y los 15 no caen en ninguna pared de una piscina de 50 ni de 25.
  /// Eso es a propósito y es suyo: el cambio de ritmo pasa a mitad de
  /// piscina, donde él lo pone, no donde la pared obliga.
  ///
  /// **Solo cuando el bloque central lo pide** (FR-025). Si la sesión es toda
  /// A1, forzar un final fuerte sería el motor decidiendo la intensidad de un
  /// día que el entrenador dejó suave. Y **nunca más de uno** (FR-023a): una
  /// sesión entera de repeticiones partidas es el defecto de legibilidad que
  /// este proyecto ya entregó una vez.
  void _conFinalFuerte(Map<TipoParte, List<Serie>> partes) {
    final inicial = partes[TipoParte.inicial]!;
    final central = partes[TipoParte.central]!;
    if (inicial.isEmpty || central.isEmpty) return;

    // ¿Aprieta el bloque central? Se lee de los tramos también, que si no la
    // transferencia de la US3 escondería el A3 de una compuesta.
    final umbral = Zona.values.indexOf(Zona.a3);
    Zona? laMasDura;
    for (final serie in central) {
      for (final aporte in serie.repartoPorZona) {
        final zona = aporte.zona;
        if (zona == null) continue;
        final donde = Zona.values.indexOf(zona);
        if (donde < umbral) continue;
        if (laMasDura == null || donde > Zona.values.indexOf(laMasDura)) {
          laMasDura = zona;
        }
      }
    }
    if (laMasDura == null) return;

    // **Por encima de A3 el calentamiento cierra con 25 m y una sola vez.**
    //
    // Él lo decidió el 2026-12-09 mirando `75 Nado Espalda (50N + 25Velocidad)`
    // que el motor le puso delante: «25 Velocidad para cerrar un calentamiento
    // no es mucho siempre y cuando sólo sea una repetición». Las dos mitades de
    // esa frase son regla, y el 25 es la cifra que juzgó, no un ejemplo.
    //
    // La proporción del 30% no la respetaba: en un `200 Nado Libre` daba
    // `140N + 60Velocidad`, sesenta metros de velocidad, más del doble de lo
    // que él aprobó; y en un `25` daba `15N + 10Velocidad`, que no es ni su
    // línea ni su cifra. Así que para esas bandas el tramo fuerte es 25 fijos
    // y la repetición es una.
    //
    // En A2 y A3 sigue mandando la proporción, porque ahí la línea es suya:
    // `4x50 (35N + 15A3)`, cuatro repeticiones y quince metros.
    final pideMesura =
        Zona.values.indexOf(laMasDura) >= Zona.values.indexOf(Zona.at);

    // La última que se pueda partir, mirando hacia atrás: el estímulo va al
    // final de la parte, que es donde enlaza con el bloque central.
    for (var i = inicial.length - 1; i >= 0; i--) {
      final serie = inicial[i];
      if (serie.tramos.isNotEmpty) continue;
      if (serie.esTecnica) continue;
      if (serie.zona == null) continue;
      // Tiene que abrir más suave de lo que cierra, o no hay estímulo.
      if (Zona.values.indexOf(serie.zona!) >= Zona.values.indexOf(laMasDura)) {
        continue;
      }
      if (pideMesura && serie.repeticiones != 1) continue;

      // El tramo fuerte es el 30% redondeado a cinco metros, que en un 50 da
      // sus 15 exactos. Salvo en las bandas que piden mesura: ahí son sus 25.
      var fuerte = ((serie.distancia * 3) / 10).round();
      fuerte = (fuerte / 5).round() * 5;
      if (pideMesura) fuerte = 25;
      if (fuerte < 5 || fuerte >= serie.distancia) continue;
      final suave = serie.distancia - fuerte;
      if (suave < 5) continue;
      // **Se acelera al final, no se nada medio rápido.** El tramo suave tiene
      // que ser el más largo o esto deja de ser un cierre y pasa a ser otra
      // serie. Con los 25 fijos de las bandas duras, eso quiere decir que el
      // cierre no cabe por debajo de 75 m: un `50` daría `25N + 25Velocidad`,
      // mitad y mitad. Y 75 es justo la repetición que él juzgó.
      if (suave <= fuerte) continue;

      inicial[i] = Serie(
        repeticiones: serie.repeticiones,
        distancia: serie.distancia,
        tiempoSalida: serie.tiempoSalida,
        implementos: serie.implementos,
        modificadores: serie.modificadores,
        estilo: serie.estilo,
        bloqueTecnico: serie.bloqueTecnico,
        respiracionCada: serie.respiracionCada,
        origen: serie.origen,
        camposCorregidos: serie.camposCorregidos,
        textoOriginal: serie.textoOriginal,
        tramos: [
          // El primero nada completo y conserva la zona que la serie tenía, así
          // que esos metros siguen contando donde contaban (T061).
          Tramo(distancia: suave, esNormal: true, zona: serie.zona),
          Tramo(distancia: fuerte, zona: laMasDura),
        ],
      );
      return;
    }
  }

  List<Serie> _conTransferencias(List<Serie> series) {
    final tecnicos = series
        .where((serie) => serie.esTecnica)
        .fold(0, (total, serie) => total + serie.metros);
    if (tecnicos == 0) return series;

    // La zona más suave que la parte lleva de verdad, que es a la que resuelve
    // un tramo escrito `N` (FR-007a). Se lee de la parte ya construida y nunca
    // de lo que la fase permitiría.
    Zona? laMasSuave;
    for (final serie in series) {
      for (final aporte in serie.repartoPorZona) {
        final zona = aporte.zona;
        if (zona == null) continue;
        if (laMasSuave == null ||
            Zona.values.indexOf(zona) < Zona.values.indexOf(laMasSuave)) {
          laMasSuave = zona;
        }
      }
    }

    // **El tope es un quinto, y la cifra la decidió su hoja.**
    //
    // Una transferencia convierte la mitad de su drill en nado, así que cada
    // metro transferido quita medio metro de técnica. Con el tope en la mitad
    // de lo técnico, la técnica caía un 25% —del ~50% que él declara en su
    // `Macrociclo - Precompetitivo Agosto` al 38,75%—, y la prueba que compara
    // lo generado con su hoja lo cazó. Con un quinto, la técnica pierde un 10%
    // y se queda dentro del margen que él mismo marca.
    //
    // La alternativa era repartir más metros al bloque técnico para compensar,
    // y eso cambia el presupuesto de la sesión: es una decisión suya, no una
    // que el motor pueda tomar solo.
    final tope = tecnicos ~/ 5;
    var convertidos = 0;
    final resultado = <Serie>[];

    for (final serie in series) {
      final esCandidata =
          serie.esTecnica &&
          serie.tramos.isEmpty &&
          serie.ejercicio != null &&
          convertidos + serie.metros <= tope;

      // Dos formas de llegar a una repetición de 50 con dos tramos de 25.
      //
      // En piscina larga el drill ya mide 50 y se parte por la mitad. En
      // piscina de 25 el drill mide 25, así que se **emparejan dos**: un
      // `4×25 DELFINEO` se convierte en `2×50 (25 DELFINEO + 25N)`, que es
      // literalmente su `6x50 L (25 Rozando superficie + 25N)` —un largo
      // corrigiendo y el siguiente nadando—. Los metros no cambian.
      final sePuedePartir =
          esCandidata && serie.distancia >= 50 && serie.distancia.isEven;
      // **Emparejar no puede dejar una cuenta impar.** La regla de la 014 es
      // física: en piscina de 50 un `7×50` deja a la nadadora en el extremo
      // contrario al de su botella y sus aletas. Una compuesta no cambia nada
      // de eso —las veces que se separa de la pared son las mismas—, así que un
      // `6×25` no se puede emparejar: daría `3×50`. Hacen falta múltiplos de
      // cuatro, salvo en las bandas donde él mismo admite impares porque entre
      // sprint y sprint se vuelve andando.
      final admiteImpares = bandasQueAdmitenImpares.contains(serie.zona);
      final sePuedeEmparejar =
          esCandidata &&
          serie.distancia < 50 &&
          serie.repeticiones >= 2 &&
          serie.repeticiones.isEven &&
          (admiteImpares || serie.repeticiones % 4 == 0);

      if (!sePuedePartir && !sePuedeEmparejar) {
        resultado.add(serie);
        continue;
      }

      final mitad = sePuedePartir ? serie.distancia ~/ 2 : serie.distancia;

      // **El ejercicio se muda al tramo y sale de la serie.** Si se quedara en
      // las dos, el renderizador escribiría
      // `2×50 COORD PL-BP (25 COORD PL-BP + 25N)`: el mismo dato dos veces, y
      // una línea que dice que los 50 son del drill cuando solo lo son 25.
      resultado.add(
        Serie(
          repeticiones: sePuedePartir
              ? serie.repeticiones
              : serie.repeticiones ~/ 2,
          distancia: sePuedePartir ? serie.distancia : serie.distancia * 2,
          tiempoSalida: serie.tiempoSalida,
          implementos: serie.implementos,
          modificadores: serie.modificadores,
          estilo: serie.estilo ?? serie.ejercicio?.estilo,
          bloqueTecnico: serie.bloqueTecnico,
          // **Sin zona de serie: las zonas de una compuesta viven en sus
          // tramos.** El renderizador no escribe la zona de la serie cuando hay
          // tramos —decir dos cifras sobre los mismos metros—, así que dejarla
          // aquí la perdía al releer la línea. Lo cazó el viaje redondo de un
          // microciclo entero: la serie volvía sin zona.
          respiracionCada: serie.respiracionCada,
          origen: serie.origen,
          camposCorregidos: serie.camposCorregidos,
          textoOriginal: serie.textoOriginal,
          tramos: [
            // El ejercicio primero: eso es lo que la hace transferencia.
            Tramo(
              distancia: mitad,
              ejercicio: serie.ejercicio,
              zona: serie.zona,
            ),
            Tramo(distancia: mitad, esNormal: true, zona: laMasSuave),
          ],
        ),
      );
      convertidos += serie.metros;
    }

    return resultado;
  }

  /// Reparte unos metros entre las zonas de un bloque, de suave a dura.
  ///
  /// A cada zona se le deja un largo, y no es estética: sin esa reserva la
  /// técnica se queda zonas enteras, toda ella del estilo objetivo, y la
  /// sesión se va por encima del 85% prescrito para el estilo de la prueba. La
  /// puerta de aprobación lo mide y lo rechaza. El precio es algún largo
  /// suelto detrás de los drills, que es el resto de la reserva.
  Map<Zona, int> _reparteEnZonas({
    required int metros,
    required Map<Zona, int> disponible,
    required int unidad,
    int? paso,
  }) {
    if (metros <= 0) return const {};

    // **El paso puede ser mayor que el largo de la piscina**, y para la técnica
    // lo es: dos largos. Un trozo de un número impar de largos no tiene forma
    // par, y salía `2×50 + 25` con el 25 colgando del mismo ejercicio. Lo que
    // no cabe en pasos enteros se queda para el nado, que sí lo sabe escribir.
    final salto = paso ?? unidad;
    var falta = metros;
    final reparto = <Zona, int>{};

    for (final zona in Zona.values) {
      if (falta < salto) break;

      final tope = (disponible[zona] ?? 0) - unidad;
      if (tope < salto) continue;

      final toma = cuantizar(falta < tope ? falta : tope, salto);
      if (toma < salto) continue;

      reparto[zona] = toma;
      falta -= toma;
    }

    return reparto;
  }

  /// Los metros de apertura: la fracción de la zona más suave de la inicial.
  ///
  /// La proporción sale de su hoja —300 sobre una inicial de 800— y él eligió
  /// que fuera proporción y no cifra, así que lo que se guarda es la fracción.
  ///
  /// Nunca baja de un largo ni se lleva la zona entera: una inicial que solo
  /// abre no prepara nada, y una que no abre arranca en frío.
  int _laApertura({required int enLaZona, required int unidad}) {
    final deseada = cuantizar((enLaZona * fraccionDeApertura).round(), unidad);
    final apertura = deseada > unidad ? deseada : unidad;
    final tope = enLaZona - unidad;

    return apertura < tope ? apertura : (tope > 0 ? tope : 0);
  }

  /// Escribe unos metros de nado como las series que se leen.
  List<Serie> _escribir({
    required int metros,
    required List<int> distancias,
    required int unidad,
    required Zona zona,
    required Estilo estilo,
    required TipoParte parte,
    required PeticionGeneracion peticion,
    bool cerradoSiCabe = false,
    List<Modificador> modificadores = const [],
  }) {
    final series = <Serie>[];

    // **Las bandas de velocidad no se cierran nunca.** Un nado seguido se
    // escribe cerrado, pero un `100 (Vel)` continuo no existe: la velocidad y
    // lo explosivo viven de la repetición y de lo que se para entre una y
    // otra, y escribirlos de corrido los convertiría en otra cosa.
    final sePuedeCerrar =
        cerradoSiCabe && zona != Zona.velocidad && zona != Zona.explosivo;

    for (final escrita in comoSeEscribe(
      metros: metros,
      distancias: distancias,
      unidad: unidad,
      cerradoSiCabe: sePuedeCerrar,
      repeticionesPares: !bandasQueAdmitenImpares.contains(zona),
    )) {
      series.addAll(
        _seriesDe(
          escrita: escrita,
          zona: zona,
          estilo: estilo,
          parte: parte,
          peticion: peticion,
          modificadores: modificadores,
        ),
      );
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
  /// [parte] decide si se escribe implemento: en el bloque central no se
  /// escribe ninguno automáticamente, por decisión suya del 2026-12-09.
  List<Serie> _seriesDe({
    required SerieEscrita escrita,
    required Zona zona,
    required Estilo estilo,
    required TipoParte parte,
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
      // **El implemento que él declaró para este ejercicio** (hallazgo 10 de
      // la 018). La decisión está en los datos: clasificó los setenta a mano.
      // Lo que `implementoPara` añade son las dos cosas que un dato por
      // ejercicio no puede saber —en qué estilo se nada esta serie y en qué
      // bloque va—, y solo puede quitar, nunca poner.
      //
      // Sin ejercicio no hay implemento: un nado llano no lo lleva por su
      // cuenta. Por eso `_escribir`, que nunca pasa ejercicio, no cambia.
      implementos: switch (ejercicio) {
        // **Sin ejercicio, nada, ni siquiera con `PN`.** Su decisión habla de
        // «un ejercicio que marqué sin implemento», no de un nado llano. Un
        // `4x50 PN` a secas no es un caso que él contestara, y la lectura
        // conservadora es no inventarle implemento a lo que nadie nombró.
        null => const <Implemento>[],
        final suyo => switch (implementoPara(
          ejercicio: suyo,
          estiloDeLaSerie: estilo,
          parte: parte,
          // `PN` rellena el hueco cuando el ejercicio no declara implemento
          // (decisión suya del 2026-12-12). Hoy no se dispara nunca desde
          // aquí: este generador no escribe patada en ninguna parte, y una
          // prueba lo vigila. Se pasa igual para que el día que la escriba,
          // la regla ya esté enchufada en vez de quedarse dormida — que es
          // exactamente el defecto que esta feature persigue.
          modificadores: modificadores,
        )) {
          null => const <Implemento>[],
          final implemento => [implemento],
        },
      },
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
  /// Si el bloque principal puede llevar trabajo técnico.
  ///
  /// **Lo decidió el entrenador el 2026-12-08**, y no es una decisión de
  /// reparto sino de metodología: en Precompetitivo y por debajo, sí; en
  /// Competitivo y Alto Rendimiento no hace falta.
  ///
  /// Tiene una consecuencia medible, y es la razón de que exista: con la
  /// técnica encerrada en la inicial y el pre-set, las dos cosas que su propia
  /// hoja hace —abrir nadando 300 y declarar la mitad de la sesión como
  /// técnica— no caben juntas en un Precompetitivo. Abriendo el bloque
  /// principal, caben.
  ///
  /// Iniciación y Tecnificación entran por el mismo lado y con más razón: su
  /// sesión es técnica de principio a fin, y dejar el bloque central sin
  /// técnica ahí sería lo contrario de lo que la categoría es.
  bool _laPrincipalAdmiteTecnica(Categoria categoria) => switch (categoria) {
    Categoria.iniciacion ||
    Categoria.tecnificacion ||
    Categoria.precompetitivo => true,
    Categoria.competitivo || Categoria.altoRendimiento => false,
  };

  /// Cuántos metros de cada zona se nadan en el estilo complementario.
  ///
  /// **De las zonas más gruesas primero, y de las menos que se pueda.** El
  /// porcentaje es del bloque entero —así lo dice la priorización de estilos y
  /// la puerta de aprobación lo mide— pero de dónde sale no es indiferente:
  /// repartirlo por igual entre todas daba migas de 25 metros sueltas entre las
  /// series del estilo objetivo. Cobrándolo de la más gruesa sale una serie
  /// sola, y solo cuando esa no llega se baja a la siguiente.
  ///
  /// A cada zona se le deja siempre un largo del estilo objetivo: dejar una
  /// zona entera en el complementario sería cambiar de qué va el bloque.
  Map<Zona, int> _reparteElComplementario({
    required ReparteParte bloque,
    required Map<Zona, int> disponible,
    required int porcentaje,
    required int unidad,
    required int yaPuesto,
  }) {
    if (porcentaje <= 0) return const {};

    // Lo que la técnica ya nadó de complementario no se cobra dos veces.
    final delBloque = cuantizar(
      (bloque.metros * porcentaje / 100).round(),
      unidad,
    );

    var falta = delBloque - yaPuesto;
    if (falta < unidad) return const {};

    final deMasAMenos = disponible.keys.toList()
      ..sort((a, b) => disponible[b]!.compareTo(disponible[a]!));

    final reparto = <Zona, int>{};
    for (final zona in deMasAMenos) {
      if (falta < unidad) break;

      // Sin reservarle un largo al estilo objetivo: el porcentaje del
      // complementario es del bloque y la puerta de aprobación lo mide sobre
      // la sesión. Reservando, una zona corta dejaba la sesión por debajo del
      // 15% prescrito por un solo largo.
      final tope = disponible[zona]!;
      if (tope < unidad) continue;

      final cobrados = falta < tope ? falta : tope;
      reparto[zona] = cobrados;
      falta -= cobrados;
    }

    return reparto;
  }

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

  /// El objetivo técnico de la sesión, **o el sitio vacío donde él lo pone**.
  ///
  /// El entrenador lo decidió el 2026-12-09, comparando la semana generada con
  /// su `Sem 04-08 Ago`. El suyo dice *por qué* ese estilo —«Rolido y
  /// coordinación en espalda (transfiere el eje al libre)»— y el del motor solo
  /// decía cuál: «Base aerobia en Mariposa». Se le preguntó si prefería que el
  /// motor intentara la frase o que dejara el hueco, y contestó: «Sí, que deje
  /// el sitio».
  ///
  /// Y es el principio IV en una línea. Esa frase es el paso 2 de la sección 4
  /// —modelar la prueba y al nadador— y es suya. Una frase compuesta de la zona
  /// y el estilo **parece** una intención sin serlo, y eso es peor que un hueco:
  /// un hueco se ve y se llena, una frase sosa se queda.
  ///
  /// Cuando él sí dio un diagnóstico, la frase no se inventa: se repite lo que
  /// él observó, que es información suya y no del motor.
  String _objetivoTecnico(PeticionGeneracion peticion, Estilo estilo) {
    if (peticion.tieneDiagnostico) {
      return 'Corregir ${peticion.diagnosticoTecnico.first} en '
          '${estilo.nombre}';
    }

    // **El hecho sí, la intención no.**
    //
    // Antes salía «Base aerobia en Mariposa», que mezclaba la zona con el
    // estilo y **parecía** un objetivo sin serlo. Ahora dice lo que la sesión
    // es —técnica de ese estilo— y nada más. El *por qué* lo escribe él en el
    // editor, donde el campo lleva su pista.
    //
    // Se probó a dejarlo literalmente vacío y costaba dos cosas que él no
    // había pedido: el plan nacía sin poder entregarse hasta que escribiera, y
    // **la rotación de estilos se volvía invisible** en la cabecera de la
    // sesión, porque viajaba justo en este campo. Con el hecho dentro, la
    // rotación se sigue leyendo y el sitio de su idea sigue esperándole.
    return 'Técnica de ${estilo.nombre}';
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
