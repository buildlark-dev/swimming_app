/// La pantalla de la confirmación única (M1 a M7, FR-001 a FR-009).
///
/// **Esta es la pantalla que sostiene la enmienda de la constitución v2.0.0.**
/// Lo que el entrenador hace aquí, una vez, es lo único que la metodología no
/// deja derivar: modelar la prueba y modelar al nadador, pasos 2 y 3 de la
/// sección 4. Todo lo de abajo —mesociclos, microciclos, sesiones— se deriva
/// por construcción cuando pulsa confirmar.
///
/// Tres cosas que esta pantalla no puede hacer, y por qué:
///
/// 1. **No guarda nada antes de que él confirme** (M10). El esqueleto vive en
///    este `State` y en ningún otro sitio. Derivar son catorce llamadas al
///    motor y da la tentación de cachear el resultado; se vuelven a hacer,
///    porque son puras y rápidas, y porque el cerrojo de
///    `nada_se_guarda_antes_test.dart` mira el almacenamiento.
/// 2. **No rellena los dos modelos con nada que él no haya escrito.** Lo que
///    se ofrece sale de `sugerencias.dart`, que solo lee su ficha.
/// 3. **No bloquea por una duración fuera de lo publicado.** Avisa con la
///    fuente a la vista y genera igual (M5): la sección 12 dice que la
///    natación usa fases más largas que la literatura general.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/componentes/ancho_de_lectura.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/biblioteca/indice_terminos.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/macrociclo/derivar_macrociclo.dart';
import 'package:natacion_app/dominio/macrociclo/esqueleto_propuesto.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/macrociclo/guardar_macrociclo.dart';
import 'package:natacion_app/dominio/macrociclo/macrociclo.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/ui/componentes/margen_seguro.dart';
import 'package:natacion_app/ui/componentes/aviso.dart';
import 'package:natacion_app/ui/componentes/boton.dart';
import 'package:natacion_app/ui/componentes/cabecera_seccion.dart';
import 'package:natacion_app/ui/componentes/dias_de_entrenamiento.dart';
import 'package:natacion_app/ui/componentes/campo.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/ui/macrociclo/sugerencias.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:natacion_app/ui/tema/avisos.dart';

class PantallaEstructura extends StatefulWidget {
  const PantallaEstructura({
    super.key,
    required this.ficha,
    required this.biblioteca,
    required this.versionMetodologia,
    required this.hoy,
    required this.planes,

    required this.macrociclos,
    required this.alConfirmar,
    this.indiceTerminos,
    this.alVolver,
    this.desdeElGenerador,
    this.competenciaInicial,
    this.nadadores,
  });

  /// La fecha de la competencia, si ya se sabe al abrir.
  ///
  /// Sirve para dos cosas: que el entrenador que ya tiene la convocatoria no
  /// la vuelva a poner, y que el banco de pantallas de la feature 005 pueda
  /// medir **esta pantalla con contenido**. Sin ella el banco mediría el
  /// estado vacío, y la 005 aprendió que un banco solo mide los caminos que
  /// monta: con un plan sin fase ATR, media pantalla no se pintaba en ninguna
  /// prueba.
  final DateTime? competenciaInicial;

  /// Lo que él ya escribió en el generador, si viene de ahí (017, FR-004).
  ///
  /// **Tres campos y no siete.** `EstructuraConfirmada` tiene siete, y estos
  /// son los tres que la petición de generación ya contiene: los días, la
  /// duración y la piscina. De los cuatro que faltan, dos salen del esqueleto y
  /// del reloj — y **dos son suyos**: `modeloDeLaPrueba` y
  /// `modeloDelNadador`, que son los pasos 2 y 3 de la sección 4. El generador
  /// no los trae ni puede: que los trajera sería el software tomando su
  /// decisión, que es lo que el principio IV reserva.
  final PeticionGeneracion? desdeElGenerador;

  final Nadador ficha;

  /// Dónde se guarda lo que él complete desde aquí.
  ///
  /// **Nulo cierra la salida, no la abre a medias.** Sin sitio donde
  /// guardar, ofrecerle completar la ficha sería ofrecerle algo que se
  /// pierde al cerrar la pantalla: la negativa seguiría sin llevar a
  /// ninguna parte, pero con un botón de por medio. Es la misma cautela con
  /// la que el HUB apaga «Empezar un macrociclo» cuando no hay servidor
  /// (H12): una pantalla que no puede terminar lo que empieza no empieza.
  final RepositorioNadadores? nadadores;
  final Biblioteca biblioteca;
  final String versionMetodologia;
  final DateTime hoy;

  final RepositorioPlanes planes;

  final RepositorioMacrociclos macrociclos;
  final IndiceTerminos? indiceTerminos;

  /// Qué hacer con lo guardado: normalmente, abrir la revisión.
  final void Function(MacrocicloGuardado) alConfirmar;

  final VoidCallback? alVolver;

  @override
  State<PantallaEstructura> createState() => _PantallaEstructuraState();
}

class _PantallaEstructuraState extends State<PantallaEstructura> {
  /// La ficha con la que se trabaja.
  ///
  /// **Nace de `_ficha` y después es suya.** Sin esto, completar los
  /// campos desde el aviso no podía seguir: `_fichaDelMacrociclo` derivaba
  /// de un campo del widget, que esta pantalla no puede cambiar, así que lo
  /// que él escribiera no habría cambiado lo que la compuerta ve. Es el
  /// único obstáculo estructural de la feature 024 y por eso su historia va
  /// la última.
  late Nadador _ficha = widget.ficha;

  late final TextEditingController _nombre;
  late final TextEditingController _modeloDeLaPrueba;
  late final TextEditingController _modeloDelNadador;

  DateTime? _competencia;

  /// El esqueleto tal como él lo va dejando: fases y semanas. De aquí salen
  /// las fechas, nunca al revés.
  List<BloqueEditado> _bloques = const [];

  List<int> _diasPorSemana = const [1, 3, 5];
  int _duracion = 90;
  int _piscina = 25;

  /// Qué salida del déficit eligió, y **para qué fecha** (FR-011b).
  ///
  /// Va atada a la fecha a propósito: cambiar de competencia es un déficit
  /// distinto, con otras semanas y otro precio, y aplicarle lo que contestó
  /// para la anterior sería recordar una decisión que no tomó. Él dijo que
  /// aquí se pregunta **cada vez**.
  String? _salidaElegida;
  DateTime? _salidaElegidaPara;

  bool _trabajando = false;
  String? _problema;
  List<Impedimento> _impedimentos = const [];

  @override
  void initState() {
    super.initState();

    _competencia = widget.competenciaInicial;

    final sugerido = sugerenciasDesdeLaFicha(_ficha);

    _nombre = TextEditingController(
      text: _ficha.pruebaObjetivo.trim().isEmpty
          ? ''
          : 'Hacia ${_ficha.pruebaObjetivo.trim()}',
    );
    // **Lo que él ya escribió, de vuelta.** Nada más.
    _modeloDeLaPrueba = TextEditingController(text: sugerido.paraLaPrueba);
    _modeloDelNadador = TextEditingController(text: sugerido.paraElNadador);

    final categoria = _ficha.categoria;
    _diasPorSemana = categoria == null
        ? const [1, 3, 5]
        : _primerosDias(
            categoria.sesionesPorSemana > 7
                ? (categoria.sesionesPorSemana / 2).ceil()
                : categoria.sesionesPorSemana,
          );

    // **Lo del generador pisa lo de la categoría, y en ese orden.** Si viene de
    // ahí, él acaba de decirlo con la mano; el valor de la categoría es lo que
    // se ofrece cuando nadie ha dicho nada. Preguntárselo otra vez sería
    // preguntarle dos veces lo mismo, que es el defecto que la 017 arregla.
    final delGenerador = widget.desdeElGenerador;
    if (delGenerador != null) {
      _duracion = delGenerador.duracionSesionMinutos;
      _piscina = delGenerador.longitudPiscina;

      final dias =
          delGenerador.diasDisponibles.map((d) => d.weekday).toSet().toList()
            ..sort();
      if (dias.isNotEmpty) _diasPorSemana = dias;
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _modeloDeLaPrueba.dispose();
    _modeloDelNadador.dispose();
    super.dispose();
  }

  /// Los primeros `cuantos` días laborables de la semana, repartidos.
  ///
  /// Es un punto de partida editable, no una decisión: la categoría dice
  /// cuántas sesiones pide la metodología, y **qué días tiene piscina este
  /// nadador lo sabe él**.
  static List<int> _primerosDias(int cuantos) => switch (cuantos) {
    1 => const [3],
    2 => const [2, 4],
    3 => const [1, 3, 5],
    4 => const [1, 2, 4, 5],
    5 => const [1, 2, 3, 4, 5],
    6 => const [1, 2, 3, 4, 5, 6],
    _ => const [1, 2, 3, 4, 5, 6, 7],
  };

  /// La ficha con la que se construye el macrociclo.
  ///
  /// **El hallazgo 8 de su recorrido, y era una incoherencia de verdad.** La
  /// compuerta `faltasParaElMacrociclo` exige `estiloObjetivo` y
  /// `pruebaObjetivo` **en la ficha**; el generador los pregunta en su propio
  /// formulario y los guarda en la `PeticionGeneracion`, que es otro objeto.
  /// Pedir el macrociclo desde el generador llevaba los dos al mismo sitio y
  /// la compuerta solo miraba uno: «falta la prueba objetivo» sobre algo que
  /// él acababa de escribir dos pantallas antes.
  ///
  /// Y detrás había una discrepancia anterior a esta feature: **para los
  /// planes, el estilo sale de la petición** —medido en
  /// `test/dominio/auditoria/el_estilo_sale_de_la_peticion_test.dart`, y
  /// `nadador.dart` explica por qué exigir la prueba en la ficha era
  /// circular—. Para los macrociclos salía de la ficha. Las dos puertas no
  /// estaban de acuerdo sobre dónde vive el mismo hecho.
  ///
  /// ## Rellena el hueco; no pisa lo que él escribió
  ///
  /// Si la ficha ya trae estilo o prueba, **gana la ficha**. El generador solo
  /// aporta lo que falta. Su queja era el aviso de que falta algo que sí está,
  /// y eso se arregla rellenando; pisar una ficha que él llenó a conciencia es
  /// otra decisión y es suya, no mía.
  ///
  /// ## Lo que esto NO toca, a propósito
  ///
  /// `modeloDeLaPrueba` y `modeloDelNadador` siguen saliendo de
  /// `sugerenciasDesdeLaFicha(_ficha)` —la ficha cruda, sin esta
  /// mezcla— porque son los pasos 2 y 3 de la sección 4 y el principio IV los
  /// reserva para él. Lo mide la prueba que ya existe: nada de la petición
  /// aparece en esos dos campos. **Ampliar esta mezcla hasta ahí habría hecho
  /// pasar esa prueba por encima**, y una prueba constitucional no se ablanda
  /// para que quepa un arreglo.
  ///
  /// El nombre del macrociclo tampoco: sigue naciendo de la ficha, y vacío si
  /// ella no dice nada.
  Nadador get _fichaDelMacrociclo {
    final delGenerador = widget.desdeElGenerador;
    if (delGenerador == null) return _ficha;

    final faltaElEstilo = _ficha.estiloObjetivo == null;
    final faltaLaPrueba = _ficha.pruebaObjetivo.trim().isEmpty;
    if (!faltaElEstilo && !faltaLaPrueba) return _ficha;

    return _ficha.copiarCon(
      estiloObjetivo: faltaElEstilo ? delGenerador.estiloObjetivo : null,
      pruebaObjetivo: faltaLaPrueba ? delGenerador.pruebaObjetivo : null,
    );
  }

  /// Completa lo que falta de la ficha, **aquí y siguiendo**.
  ///
  /// Son sus palabras: «empezar un macrociclo debe dirigir a generarle un
  /// macrociclo a este deportista y ahí se define la prueba y el estilo
  /// objetivo». Así que no se vuelve a la lista: se guarda y la pantalla
  /// sigue, que es donde él ya estaba.
  ///
  /// **La compuerta no se afloja.** Lo que falta se sigue preguntando a
  /// `faltasParaElMacrociclo`, y si él deja algo sin poner, el aviso vuelve
  /// a salir con lo que siga faltando. Lo que cambia es que ahora hay por
  /// dónde ponerlo.
  Future<void> _completarLaFicha() async {
    final donde = widget.nadadores;
    if (donde == null) return;

    final completada = await showDialog<Nadador>(
      context: context,
      builder: (_) => _CompletarLaFicha(ficha: _ficha),
    );
    if (completada == null || !mounted) return;

    try {
      await donde.guardar(completada);
      if (!mounted) return;
      setState(() => _ficha = completada);
    } on FalloDeDatos catch (problema) {
      if (!mounted) return;
      // **No se queda con lo que no se guardó.** Enseñar la ficha
      // completada después de que el guardado fallara sería decirle que
      // está puesto cuando no lo está, y la compuerta volvería a negarse
      // mañana sin que él entienda por qué.
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(problema.mensaje)));
    }
  }

  List<FaltaEnPerfil> get _faltas =>
      faltasParaElMacrociclo(_fichaDelMacrociclo);

  Categoria get _categoria => _ficha.categoria ?? Categoria.iniciacion;

  /// El esqueleto propuesto para la fecha elegida. Se recalcula, no se guarda.
  EsqueletoPropuesto get _propuesto => esqueletoParaMacrociclo(
    fechaDeCompetencia: _competencia,
    hoy: widget.hoy,
    categoria: _categoria,
  );

  /// Cuántas sesiones va a crear esto (017, FR-014).
  ///
  /// **Es un techo, y por eso dice «hasta».** Cuenta los días marcados que
  /// caen dentro de los bloques, que es lo que la derivación recorre. Pero la
  /// derivación puede quedarse corta: medido el 2026-12-15, un macrociclo de
  /// 14 semanas con tres días marcados prometía 42 y creó 39 —21 en el primer
  /// bloque donde la cuenta da 24—, porque alguna semana no produjo sesión y
  /// la razón quedó en los avisos de la derivación. **Prometer un número
  /// exacto que luego no sale sería peor que no prometer nada**, así que se
  /// dice el techo y se dice que lo es. Queda anotado para su recorrido.
  int get _cuantasSesiones {
    if (_diasPorSemana.isEmpty) return 0;

    // **Día a día, no semanas redondas por días marcados.** Esa cuenta daba
    // 42 donde la derivación creaba 39: los bloques no empiezan en lunes ni
    // acaban en domingo, así que la primera y la última semana van partidas.
    // Un número que se pasa por tres es peor que ninguno, porque es con el que
    // él decide si pulsa.
    final marcados = _diasPorSemana.toSet();
    var sesiones = 0;

    for (final bloque in _bloquesActuales) {
      for (
        var dia = bloque.desde;
        !dia.isAfter(bloque.hasta);
        dia = dia.add(const Duration(days: 1))
      ) {
        if (marcados.contains(dia.weekday)) sesiones++;
      }
    }

    return sesiones;
  }

  /// Si el estilo objetivo no tiene fila en la tabla de priorización (FR-016).
  ///
  /// **Espalda no la tiene.** Es una decisión suya pendiente, anotada en el
  /// roadmap, y esta feature no la resuelve. Lo que no puede pasar es que se
  /// derive un macrociclo entero y el muro aparezca al aprobar: eso es trabajo
  /// tirado y una explicación que llega tarde.
  bool get _elEstiloNoTieneFila =>
      _fichaDelMacrociclo.estiloObjetivo != null &&
      PriorizacionEstilos.para(_fichaDelMacrociclo.estiloObjetivo!) == null;

  /// Los bloques de verdad: los de él si los tocó, los propuestos si no.
  List<BloqueConfirmado> get _bloquesActuales => _bloques.isEmpty
      ? _propuesto.bloques
      : recomponerElEsqueleto(
          bloques: _bloques,
          fechaDeCompetencia: _competencia!,
        );

  void _tomarLaPropuesta() {
    _bloques = [
      for (final bloque in _propuesto.bloques)
        (fase: bloque.fase, semanas: bloque.semanas),
    ];
  }

  Future<void> _elegirLaFecha() async {
    final elegida = await showDatePicker(
      context: context,
      initialDate: _competencia ?? widget.hoy.add(const Duration(days: 98)),
      firstDate: widget.hoy.add(const Duration(days: 1)),
      lastDate: widget.hoy.add(const Duration(days: 730)),
      helpText: 'Día de la competencia',
    );

    if (elegida == null) return;
    setState(() {
      _competencia = elegida;
      // Al cambiar la fecha se vuelve a la propuesta: mantener las semanas
      // que él puso para otra fecha dejaría un esqueleto que ya no cuadra con
      // el ancla, y él no lo habría pedido.
      _bloques = const [];
    });
  }

  /// Los avisos sobre los bloques que hay ahora, sean suyos o propuestos.
  List<String> get _avisos {
    if (_bloques.isEmpty) return _propuesto.avisos;

    return [
      for (final bloque in _bloquesActuales)
        if (!bloque.cabeEnLaVentanaPublicada && bloque.fase != null)
          '${bloque.fase!.nombre} de ${bloque.semanas} semanas: Issurin '
              '(2010) publica ${bloque.fase!.semanasSegunIssurin.$1} a '
              '${bloque.fase!.semanasSegunIssurin.$2}. La sección 12 anota '
              'que la natación usa fases más largas que la literatura '
              'general. Se avisa y decide usted.',
    ];
  }

  bool get _sePuedeConfirmar =>
      _faltas.isEmpty &&
      _competencia != null &&
      _bloquesActuales.isNotEmpty &&
      _nombre.text.trim().isNotEmpty &&
      _modeloDeLaPrueba.text.trim().isNotEmpty &&
      _modeloDelNadador.text.trim().isNotEmpty &&
      _diasPorSemana.isNotEmpty &&
      !_trabajando;

  Future<void> _confirmar() async {
    setState(() {
      _trabajando = true;
      _problema = null;
      _impedimentos = const [];
    });

    try {
      // **Aquí, y solo aquí, empieza a existir algo.**
      final estructura = EstructuraConfirmada(
        modeloDeLaPrueba: _modeloDeLaPrueba.text,
        modeloDelNadador: _modeloDelNadador.text,
        bloques: _bloquesActuales,
        confirmadaEn: widget.hoy,
        diasPorSemana: _diasPorSemana,
        duracionSesionMinutos: _duracion,
        longitudPiscina: _piscina,
      );

      final derivado = derivarMacrociclo(
        estructura: estructura,
        // La ficha con lo que el generador trajo: si la derivación recibiera
        // la cruda, repartiría el volumen sin saber hacia qué estilo.
        ficha: _fichaDelMacrociclo,
        biblioteca: widget.biblioteca,
        versionMetodologia: widget.versionMetodologia,
        nombre: _nombre.text.trim(),
        fechaDeCompetencia: _competencia!,
        indice: widget.indiceTerminos,
      );

      switch (derivado) {
        case DerivacionImposible(
          impedimentos: final impedimentos,
          enQueBloque: final donde,
        ):
          setState(() {
            _impedimentos = impedimentos;
            _problema = 'No se pudo derivar en $donde.';
            _trabajando = false;
          });

        case MacrocicloDerivado():
          final guardado = await guardarElMacrociclo(
            derivado: derivado,
            planes: widget.planes,

            macrociclos: widget.macrociclos,
          );
          if (!mounted) return;
          setState(() => _trabajando = false);
          widget.alConfirmar(guardado);
      }
    } on Object catch (problema) {
      if (!mounted) return;
      setState(() {
        _problema = problema.toString();
        _trabajando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final faltas = _faltas;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Estructura del macrociclo'),
        leading: widget.alVolver == null
            ? null
            : BackButton(onPressed: widget.alVolver),
      ),
      body: AnchoDeLectura(
        child: MargenSeguro(
          abajo: false,
          child: ListView(
            padding: const EdgeInsets.all(Espaciado.amplio),
            children: [
              if (faltas.isNotEmpty) ...[
                // M7, regla R3: se dice qué falta en lugar de proponer un
                // esqueleto construido sobre huecos.
                Aviso(
                  key: const Key('estructura-faltas'),
                  tono: TonoDeAviso.error,
                  titulo:
                      'Falta completar la ficha de '
                      '${_ficha.nombre.isEmpty ? 'este nadador' : _ficha.nombre}',
                  mensaje:
                      'El macrociclo se construye con lo que usted ya observó. '
                      'Sin esto no se propone nada.',
                  detalles: [
                    for (final falta in faltas)
                      LineaDeAviso(
                        icono: Icons.error_outline,
                        texto: falta.descripcion,
                      ),
                  ],
                  // **El hallazgo 10 era esto y nada más.** El aviso decía
                  // la verdad y la decía bien; lo que no tenía era salida,
                  // y él se quedaba mirando qué falta sin poder ponerlo.
                  acciones: [
                    if (widget.nadadores != null)
                      TextButton.icon(
                        key: const Key('completar-la-ficha'),
                        onPressed: _completarLaFicha,
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Completar la ficha'),
                      ),
                  ],
                ),
                const SizedBox(height: Espaciado.seccion),
              ],

              if (faltas.isEmpty) ...[
                _LaFecha(
                  competencia: _competencia,
                  hoy: widget.hoy,
                  alElegir: _elegirLaFecha,
                  alElegirSemanas: (semanas) => setState(() {
                    _competencia = widget.hoy.add(
                      Duration(days: semanas * 7 - 1),
                    );
                    _bloques = const [];
                    _salidaElegida = null;
                    _salidaElegidaPara = null;
                  }),
                  porQue: _propuesto.porQue,
                ),
                const SizedBox(height: Espaciado.seccion),

                if (_competencia != null) ...[
                  const CabeceraSeccion(
                    titulo: 'El esqueleto que propone la app',
                    icono: Icons.view_timeline_outlined,
                  ),
                  const SizedBox(height: Espaciado.corto),
                  Text(
                    'Son semanas contadas hacia atrás desde la competencia, con '
                    'las duraciones que cita la sección 12. Cámbielas: cada '
                    'bloque dice por qué salió así.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: Espaciado.normal),

                  for (var i = 0; i < _bloquesActuales.length; i++)
                    _BloqueEditable(
                      key: ValueKey('bloque-$i'),
                      indice: i,
                      bloque: _bloquesActuales[i],
                      usaAtr: _categoria.usaAtr,
                      alCambiarLaFase: (fase) => setState(() {
                        if (_bloques.isEmpty) _tomarLaPropuesta();
                        _bloques = [..._bloques]
                          ..[i] = (fase: fase, semanas: _bloques[i].semanas);
                      }),
                      alCambiarLasSemanas: (semanas) => setState(() {
                        if (_bloques.isEmpty) _tomarLaPropuesta();
                        _bloques = [..._bloques]
                          ..[i] = (fase: _bloques[i].fase, semanas: semanas);
                      }),
                      alQuitar: _bloquesActuales.length <= 1
                          ? null
                          : () => setState(() {
                              if (_bloques.isEmpty) _tomarLaPropuesta();
                              _bloques = [..._bloques]..removeAt(i);
                            }),
                    ),

                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('anadir-bloque'),
                      onPressed: () => setState(() {
                        if (_bloques.isEmpty) _tomarLaPropuesta();
                        _bloques = [
                          (
                            fase: _categoria.usaAtr
                                ? FaseAtr.acumulacion
                                : null,
                            semanas: 4,
                          ),
                          ..._bloques,
                        ];
                      }),
                      icon: const Icon(Icons.add),
                      label: const Text('Añadir un bloque al principio'),
                    ),
                  ),

                  // **El total, que los avisos por bloque no dicen** (FR-011).
                  //
                  // Los avisos de abajo se quejan bloque a bloque de salirse
                  // de la ventana publicada. Con cinco semanas y unas fases
                  // que piden ocho, eso son tres quejas sueltas de las que él
                  // tiene que deducir el número. Esto lo dice.
                  if (_propuesto.deficit case final falta?) ...[
                    const SizedBox(height: Espaciado.normal),
                    Aviso(
                      key: const Key('estructura-deficit'),
                      tono: TonoDeAviso.cuidado,
                      titulo:
                          'Hay ${falta.semanasQueHay} '
                          '${falta.semanasQueHay == 1 ? 'semana' : 'semanas'} '
                          'y las fases piden '
                          '${falta.semanasQuePidenLasFases}',
                      mensaje:
                          'Faltan ${falta.semanasQueFaltan}. No elijo por '
                          'usted: cada salida cuesta algo distinto y la '
                          'decisión es suya.',
                      detalles: [
                        for (final salida in falta.salidas)
                          LineaDeAviso(
                            icono: Icons.alt_route_outlined,
                            texto: '${salida.queHacer} — ${salida.queCuesta}',
                          ),
                      ],
                    ),
                    const SizedBox(height: Espaciado.corto),
                    for (final salida in falta.salidas)
                      Padding(
                        padding: const EdgeInsets.only(bottom: Espaciado.corto),
                        child: OutlinedButton(
                          key: Key(
                            'deficit-salida-${falta.salidas.indexOf(salida)}',
                          ),
                          onPressed: () => setState(() {
                            _salidaElegida = salida.queHacer;
                            _salidaElegidaPara = _competencia;
                          }),
                          child: Text(
                            _salidaElegida == salida.queHacer &&
                                    _salidaElegidaPara == _competencia
                                ? '✓ ${salida.queHacer}'
                                : salida.queHacer,
                          ),
                        ),
                      ),
                  ],

                  // **De dónde salieron las semanas que ningún cupo explica**
                  // (FR-010, su decisión del 2026-12-14). La aritmética ya era
                  // ésta; lo que faltaba era decirlo.
                  // Se mira **la propuesta**, no `_bloques`: eso último está
                  // vacío hasta que él toca algo, y la frase tiene que estar
                  // desde que se ve el esqueleto.
                  if (_propuesto.deficit == null &&
                      _propuesto.bloques.length > 1) ...[
                    const SizedBox(height: Espaciado.corto),
                    Text(
                      key: const Key('estructura-donde-van-las-que-sobran'),
                      'Lo que ningún lapso redondo explica se lo queda '
                      'Acumulación: afinación y transformación conservan las '
                      'duraciones que cita la sección 12.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],

                  if (_avisos.isNotEmpty) ...[
                    const SizedBox(height: Espaciado.normal),
                    Aviso(
                      tono: TonoDeAviso.cuidado,
                      titulo: 'Fuera de las duraciones publicadas',
                      mensaje:
                          'No impide generar. La metodología dice avisar, no '
                          'suspender.',
                      detalles: [
                        for (final aviso in _avisos)
                          LineaDeAviso(icono: Icons.info_outline, texto: aviso),
                      ],
                    ),
                  ],

                  const SizedBox(height: Espaciado.seccion),
                  _LosModelos(
                    prueba: _modeloDeLaPrueba,
                    nadador: _modeloDelNadador,
                    alEscribir: () => setState(() {}),
                  ),

                  const SizedBox(height: Espaciado.seccion),
                  _ComoEntrena(
                    dias: _diasPorSemana,
                    duracion: _duracion,
                    piscina: _piscina,
                    sesionesQuePideLaCategoria: _categoria.sesionesPorSemana,
                    alCambiarLosDias: (dias) =>
                        setState(() => _diasPorSemana = dias),
                    alCambiarLaDuracion: (minutos) =>
                        setState(() => _duracion = minutos),
                    alCambiarLaPiscina: (metros) =>
                        setState(() => _piscina = metros),
                  ),

                  const SizedBox(height: Espaciado.seccion),
                  Campo(
                    etiqueta: 'Nombre del macrociclo',
                    controlador: _nombre,
                    pista: 'Hacia el Departamental',
                    alCambiar: (_) => setState(() {}),
                  ),

                  if (_problema != null) ...[
                    const SizedBox(height: Espaciado.seccion),
                    Aviso(
                      tono: TonoDeAviso.error,
                      mensaje: _problema!,
                      claveDelMensaje: const Key('problema-al-confirmar'),
                      detalles: [
                        for (final impedimento in _impedimentos)
                          LineaDeAviso(
                            icono: Icons.block_outlined,
                            texto: impedimento.explicacion,
                          ),
                      ],
                    ),
                  ],

                  const SizedBox(height: Espaciado.seccion),
                  Text(
                    'Al confirmar se derivan los mesociclos, los microciclos y '
                    'todas las sesiones de una vez. No se le pedirá nada más '
                    'entre niveles. Hasta entonces no se ha guardado nada.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  // **Lo que cuesta, antes y no después** (FR-014, FR-015).
                  if (_cuantasSesiones > 0)
                    Text(
                      key: const Key('estructura-cuantas-sesiones'),
                      'Van a crearse hasta $_cuantasSesiones sesiones. Los '
                      'mesociclos que salgan de aquí no se pueden borrar uno '
                      'a uno todavía: para deshacerlo habría que reemplazar '
                      'el macrociclo entero.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),

                  // **El muro de espalda, dicho antes de derivar** (FR-016).
                  if (_elEstiloNoTieneFila) ...[
                    const SizedBox(height: Espaciado.corto),
                    Aviso(
                      key: const Key('estructura-estilo-sin-fila'),
                      tono: TonoDeAviso.cuidado,
                      titulo:
                          'La tabla de priorización no tiene fila para '
                          '${_fichaDelMacrociclo.estiloObjetivo!.nombre}',
                      mensaje:
                          'Se puede derivar, pero la auditoría de la sección '
                          '16 no podrá aprobar lo que salga hasta que usted '
                          'decida cómo se reparte el volumen para ese estilo. '
                          'Se lo decimos ahora y no al aprobar.',
                    ),
                  ],

                  const SizedBox(height: Espaciado.normal),
                  BotonPrincipal(
                    clave: const Key('confirmar-la-estructura'),
                    etiqueta: 'Confirmar la estructura y generar',
                    icono: Icons.check_circle_outline,
                    trabajando: _trabajando,
                    alPulsar: _sePuedeConfirmar ? _confirmar : null,
                  ),
                  const SizedBox(height: Espaciado.generoso),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LaFecha extends StatelessWidget {
  const _LaFecha({
    required this.competencia,
    required this.hoy,
    required this.alElegir,
    required this.alElegirSemanas,
    required this.porQue,
  });

  final DateTime? competencia;
  final DateTime hoy;
  final VoidCallback alElegir;
  final ValueChanged<int> alElegirSemanas;
  final String porQue;

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CabeceraSeccion(
            titulo: 'La competencia',
            icono: Icons.flag_outlined,
          ),
          const SizedBox(height: Espaciado.corto),
          Text(
            'Es el ancla: el macrociclo se cuenta hacia atrás desde ella.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: Espaciado.normal),
          // Las semanas primero, que es como se piensa una temporada: «el
          // Departamental es en catorce semanas». La fecha exacta está al
          // lado para cuando ya se sabe el día.
          Wrap(
            spacing: Espaciado.corto,
            runSpacing: Espaciado.corto,
            children: [
              for (final semanas in const [8, 12, 14, 16, 20, 24])
                ChoiceChip(
                  key: Key('competencia-$semanas'),
                  label: Text('En $semanas semanas'),
                  selected:
                      competencia != null &&
                      competencia == hoy.add(Duration(days: semanas * 7 - 1)),
                  onSelected: (_) => alElegirSemanas(semanas),
                ),
            ],
          ),
          const SizedBox(height: Espaciado.normal),
          OutlinedButton.icon(
            key: const Key('elegir-la-fecha'),
            onPressed: alElegir,
            icon: const Icon(Icons.event_outlined),
            label: Text(
              competencia == null
                  ? 'Elegir el día de la competencia'
                  : '${competencia!.day}/${competencia!.month}/${competencia!.year}',
            ),
          ),
          const SizedBox(height: Espaciado.corto),
          Text(
            porQue,
            key: const Key('por-que-el-esqueleto'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Un bloque, con su razón a la vista y todo cambiable (M2, M3).
class _BloqueEditable extends StatelessWidget {
  const _BloqueEditable({
    super.key,
    required this.indice,
    required this.bloque,
    required this.usaAtr,
    required this.alCambiarLaFase,
    required this.alCambiarLasSemanas,
    required this.alQuitar,
  });

  final int indice;
  final BloqueConfirmado bloque;
  final bool usaAtr;
  final ValueChanged<FaseAtr?> alCambiarLaFase;
  final ValueChanged<int> alCambiarLasSemanas;
  final VoidCallback? alQuitar;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: Espaciado.normal),
      child: Tarjeta(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Bloque ${indice + 1}', style: texto.titleMedium),
                ),
                if (alQuitar != null)
                  IconButton(
                    key: Key('quitar-bloque-$indice'),
                    onPressed: alQuitar,
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Quitar este bloque',
                  ),
              ],
            ),

            // **La razón, siempre legible** (M2). Un bloque cuya razón no se
            // puede leer es metodología decidida en silencio.
            Text(
              bloque.porQue,
              key: Key('por-que-bloque-$indice'),
              style: texto.bodyMedium,
            ),
            const SizedBox(height: Espaciado.corto),
            Text(
              'Del ${bloque.desde.day}/${bloque.desde.month} al '
              '${bloque.hasta.day}/${bloque.hasta.month}',
              style: texto.bodySmall,
            ),
            const SizedBox(height: Espaciado.normal),

            if (usaAtr)
              CampoDeOpciones<FaseAtr>(
                etiqueta: 'Fase',
                valor: bloque.fase,
                opciones: FaseAtr.values,
                nombreDe: (fase) => '${fase.nombre} · ${fase.objetivos}',
                alCambiar: alCambiarLaFase,
              )
            else
              Text(
                'Sin fase: esta categoría no trabaja por fases ATR.',
                key: Key('sin-fase-$indice'),
                style: texto.bodyMedium,
              ),

            CampoDeOpciones<int>(
              etiqueta: 'Semanas',
              valor: bloque.semanas,
              opciones: const [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 14, 16],
              nombreDe: (semanas) =>
                  '$semanas ${semanas == 1 ? 'semana' : 'semanas'}',
              alCambiar: (semanas) {
                if (semanas != null) alCambiarLasSemanas(semanas);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Los dos campos que son suyos y que ninguna fórmula deriva.
class _LosModelos extends StatelessWidget {
  const _LosModelos({
    required this.prueba,
    required this.nadador,
    required this.alEscribir,
  });

  final TextEditingController prueba;
  final TextEditingController nadador;
  final VoidCallback alEscribir;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CabeceraSeccion(
          titulo: 'Lo que pone usted',
          icono: Icons.edit_note_outlined,
        ),
        const SizedBox(height: Espaciado.corto),
        Text(
          'Pasos 2 y 3 de la sección 4. La app no los deriva de nada: si hay '
          'algo escrito, es lo que usted ya anotó en la ficha.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: Espaciado.normal),
        Campo(
          etiqueta: 'Modelo de la prueba',
          controlador: prueba,
          lineas: 4,
          ayuda: 'Las exigencias reales de la prueba objetivo.',
          pista: 'Qué pide esta prueba: ritmo, viraje, salida, final.',
          alCambiar: (_) => alEscribir(),
        ),
        const SizedBox(height: Espaciado.normal),
        Campo(
          etiqueta: 'Modelo del nadador',
          controlador: nadador,
          lineas: 5,
          ayuda:
              'Estilo dominante, errores, ritmo, tolerancia a la fatiga, '
              'recuperación, motivación.',
          pista: 'Cómo es este nadador, con lo que usted le ha visto.',
          alCambiar: (_) => alEscribir(),
        ),
      ],
    );
  }
}

/// Las tres entradas del motor que nadie puede suponer.
class _ComoEntrena extends StatelessWidget {
  const _ComoEntrena({
    required this.dias,
    required this.duracion,
    required this.piscina,
    required this.sesionesQuePideLaCategoria,
    required this.alCambiarLosDias,
    required this.alCambiarLaDuracion,
    required this.alCambiarLaPiscina,
  });

  final List<int> dias;
  final int duracion;
  final int piscina;
  final int sesionesQuePideLaCategoria;
  final ValueChanged<List<int>> alCambiarLosDias;
  final ValueChanged<int> alCambiarLaDuracion;
  final ValueChanged<int> alCambiarLaPiscina;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CabeceraSeccion(
          titulo: 'Cómo entrena',
          icono: Icons.calendar_month_outlined,
        ),
        const SizedBox(height: Espaciado.corto),
        Text(
          'Su categoría pide $sesionesQuePideLaCategoria sesiones por semana. '
          'Qué días tiene piscina lo sabe usted.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: Espaciado.normal),
        Wrap(
          spacing: Espaciado.corto,
          runSpacing: Espaciado.corto,
          children: [
            for (final dia in const [1, 2, 3, 4, 5, 6, 7])
              FilterChip(
                key: Key('dia-$dia'),
                label: Text(nombreCortoDelDia(dia)),
                selected: dias.contains(dia),
                onSelected: (elegido) {
                  final nuevos = [...dias];
                  if (elegido) {
                    nuevos.add(dia);
                  } else {
                    nuevos.remove(dia);
                  }
                  alCambiarLosDias(nuevos..sort());
                },
              ),
          ],
        ),
        const SizedBox(height: Espaciado.normal),
        CampoDeOpciones<int>(
          etiqueta: 'Duración de la sesión',
          valor: duracion,
          opciones: const [45, 60, 75, 90, 105, 120, 150],
          nombreDe: (minutos) => '$minutos minutos',
          alCambiar: (minutos) {
            if (minutos != null) alCambiarLaDuracion(minutos);
          },
        ),
        CampoDeOpciones<int>(
          etiqueta: 'Piscina',
          valor: piscina,
          opciones: const [25, 50],
          nombreDe: (metros) => '$metros metros',
          alCambiar: (metros) {
            if (metros != null) alCambiarLaPiscina(metros);
          },
        ),
      ],
    );
  }
}

/// Los dos campos que al macrociclo le faltan, **los mismos que la ficha**.
///
/// `CampoDeOpciones` y `Campo` son los que `pantalla_perfiles.dart` usa, con
/// las mismas claves y las mismas opciones. Escribir aquí unos campos propios
/// habría dejado dos sitios donde el estilo objetivo se puede validar
/// distinto, y uno de ellos acabaría aceptando lo que el otro niega.
class _CompletarLaFicha extends StatefulWidget {
  const _CompletarLaFicha({required this.ficha});

  final Nadador ficha;

  @override
  State<_CompletarLaFicha> createState() => _CompletarLaFichaState();
}

class _CompletarLaFichaState extends State<_CompletarLaFicha> {
  late Estilo? _estilo = widget.ficha.estiloObjetivo;
  late final TextEditingController _prueba = TextEditingController(
    text: widget.ficha.pruebaObjetivo,
  );

  @override
  void dispose() {
    _prueba.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Completar la ficha'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'El macrociclo se construye sobre esto. Lo que ponga aquí queda en '
          'su ficha.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: Espaciado.normal),
        CampoDeOpciones<Estilo>(
          key: const Key('perfil-estilo'),
          etiqueta: 'Estilo objetivo',
          valor: _estilo,
          opciones: const [
            Estilo.libre,
            Estilo.espalda,
            Estilo.pecho,
            Estilo.mariposa,
            Estilo.combinado,
          ],
          nombreDe: (e) => e.nombre,
          alCambiar: (valor) => setState(() => _estilo = valor),
        ),
        const SizedBox(height: Espaciado.corto),
        Campo(
          key: const Key('perfil-prueba'),
          etiqueta: 'Prueba objetivo',
          controlador: _prueba,
          pista: '100 Libre',
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        key: const Key('guardar-y-seguir'),
        onPressed: () => Navigator.of(context).pop(
          widget.ficha.copiarCon(
            estiloObjetivo: _estilo,
            pruebaObjetivo: _prueba.text.trim(),
          ),
        ),
        child: const Text('Guardar y seguir'),
      ),
    ],
  );
}
