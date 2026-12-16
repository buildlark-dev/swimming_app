/// Formulario de generación: el protocolo de inicio de la sección 5.
///
/// El entrenador declara sus datos y obtiene el microciclo. Si algo falta o se
/// contradice, ve el panel de impedimentos en lugar de un plan a medias.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/componentes/ancho_de_lectura.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/biblioteca/diagnosticos_ofrecidos.dart';
import 'package:natacion_app/dominio/biblioteca/indice_terminos.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/macrociclo/macrociclo.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/ui/componentes/campo.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:natacion_app/ui/generacion/panel_impedimentos.dart';

class PantallaPeticion extends StatefulWidget {
  const PantallaPeticion({
    super.key,
    required this.biblioteca,
    required this.alGenerar,
    this.indiceTerminos,
    this.cargarNadadores,
    this.macrocicloEnCurso,
    this.alPedirMacrociclo,
  });

  final Biblioteca biblioteca;

  /// Vocabulario de diagnóstico del entrenador. Sin él, un diagnóstico se
  /// reporta como vacío de Biblioteca en lugar de resolverse a ojo.
  final IndiceTerminos? indiceTerminos;

  /// Qué hacer con el microciclo generado: normalmente, abrirlo en el editor.
  final void Function(MicrocicloGenerado) alGenerar;

  /// A quién se le puede pedir un macrociclo (017).
  ///
  /// Un macrociclo es **de un nadador**: `derivarMacrociclo` pide una ficha y
  /// `faltasParaElMacrociclo` existe para que no se derive para alguien a quien
  /// el entrenador no ha modelado. La petición de generación no nombra a nadie,
  /// así que pedir el macrociclo desde aquí obliga a decir para quién.
  ///
  /// **Se lee al pedirlo, no al pintar la pantalla, y es deliberado.** El HUB
  /// mantiene vivos sus destinos y cada uno lee su lista una vez; el recorrido
  /// de la 018 midió tres listas que se quedaban viejas así, y encontró una
  /// cuarta en `UnAjuste`. Una nadadora aceptada con esta pestaña abierta
  /// tiene que poder recibir un macrociclo sin reiniciar la app.
  final Future<List<Nadador>> Function()? cargarNadadores;

  /// Si esa nadadora ya tiene uno en curso, cuál (017, FR-018).
  ///
  /// **Borradores incluidos, y ahí está el caso que importa.** Uno empezado
  /// hace una hora y todavía sin entregar es justo el que se pisaría sin
  /// darse cuenta. `macrocicloPorNadador` no filtra por estado, a propósito y
  /// con la razón escrita en su código.
  final Future<Macrociclo?> Function(String nadadorId)? macrocicloEnCurso;

  /// Pedir el macrociclo entero (017).
  ///
  /// **Esta pantalla no navega.** Avisa a quien tiene los repositorios —el
  /// HUB—, que es quien ya abre `PantallaEstructura` desde la lista de
  /// nadadores. Es la misma puerta, literalmente la misma llamada: si esta
  /// pantalla construyera la suya, habría dos, y dos divergen.
  final void Function(Nadador, PeticionGeneracion)? alPedirMacrociclo;

  @override
  State<PantallaPeticion> createState() => _PantallaPeticionState();
}

class _PantallaPeticionState extends State<PantallaPeticion> {
  late final Generador _generador = Generador(
    biblioteca: widget.biblioteca,
    indice: widget.indiceTerminos,
  );

  Categoria _categoria = Categoria.precompetitivo;
  Estilo _estilo = Estilo.libre;
  FaseAtr? _fase = FaseAtr.acumulacion;
  int _piscina = 25;
  int _duracion = 90;
  int _dias = 3;
  AlcancePedido _alcance = AlcancePedido.unosDias;
  String? _paraQuien;
  List<Nadador>? _aQuienes;
  bool _leyendoNadadores = false;

  /// Leer a quiénes **ahora**, que es cuando se va a usar.
  Future<void> _mirarAQuienes() async {
    final cargar = widget.cargarNadadores;
    if (cargar == null) return;

    setState(() => _leyendoNadadores = true);
    try {
      final leidos = await cargar();
      if (mounted) setState(() => _aQuienes = leidos);
    } finally {
      if (mounted) setState(() => _leyendoNadadores = false);
    }
  }

  final TextEditingController _prueba = TextEditingController(
    text: '100 Libre',
  );
  final TextEditingController _componente = TextEditingController(
    text: 'Técnica de eficiencia',
  );
  final TextEditingController _diagnostico = TextEditingController();
  final TextEditingController _lesiones = TextEditingController();

  List<Impedimento> _impedimentos = const [];
  MicrocicloGenerado? _ultimoGenerado;

  @override
  void dispose() {
    _prueba.dispose();
    _componente.dispose();
    _diagnostico.dispose();
    _lesiones.dispose();
    super.dispose();
  }

  /// Abre el catálogo y añade lo elegido **tal cual**.
  ///
  /// Sin retocar, sin recortar por el punto y coma: lo que llega al motor
  /// tiene que ser la frase del catálogo, porque si la pantalla la reescribiera
  /// volveríamos al problema de partida —una frase que el índice no reconoce—.
  Future<void> _elegirDeLaLista() async {
    final indice = widget.indiceTerminos;
    final elegida = await showDialog<String>(
      context: context,
      builder: (_) => _CatalogoDeDiagnosticos(
        ofrecidos: diagnosticosOfrecidos(
          indice: indice ?? IndiceTerminos.vacio(),
          biblioteca: widget.biblioteca,
        ),
      ),
    );

    if (elegida == null || !mounted) return;

    final actual = _diagnostico.text.trimRight();
    final yaEsta = _lineas(
      _diagnostico,
    ).any((l) => l.toLowerCase() == elegida.toLowerCase());
    if (yaEsta) return;

    setState(() {
      _diagnostico.text = actual.isEmpty ? elegida : '$actual\n$elegida';
    });
  }

  List<String> _lineas(TextEditingController controlador) => controlador.text
      .split('\n')
      .map((linea) => linea.trim())
      .where((linea) => linea.isNotEmpty)
      .toList();

  PeticionGeneracion get _peticion => PeticionGeneracion(
    categoria: _categoria,
    estiloObjetivo: _estilo,
    pruebaObjetivo: _prueba.text,
    faseAtr: _categoria.usaAtr ? _fase : null,
    componenteAcentuado: _componente.text,
    diasDisponibles: List.generate(
      _dias,
      (i) => DateTime.now().add(Duration(days: i)),
    ),
    longitudPiscina: _piscina,
    duracionSesionMinutos: _duracion,
    diagnosticoTecnico: _lineas(_diagnostico),
    lesiones: _lineas(_lesiones),
    alcance: _alcance,
  );

  /// Pedir el macrociclo: avisar, sin navegar y sin derivar nada aquí.
  Future<void> _pedirElMacrociclo() async {
    final alPedir = widget.alPedirMacrociclo;
    if (alPedir == null || _paraQuien == null) return;

    final ficha = (_aQuienes ?? const <Nadador>[]).firstWhere(
      (n) => n.id == _paraQuien,
    );

    // **Si ya tiene uno, se pregunta antes de nada** (FR-018). Reemplazar es
    // un acto deliberado suyo, nunca un efecto de haber pedido.
    // `Nadador.id` es opcional: una ficha sin guardar no tiene. Sin id no
    // hay a quién preguntarle, y preguntar con un id inventado daría siempre
    // que no tiene ninguno, que es peor que no preguntar.
    final suId = ficha.id;
    final enCurso = suId == null
        ? null
        : await widget.macrocicloEnCurso?.call(suId);
    if (enCurso != null) {
      if (!mounted) return;
      final reemplazar = await _preguntarSiReemplaza(enCurso, ficha);
      // Declinar deja el de antes intacto y no deriva nada (FR-018b).
      if (reemplazar != true) return;
    }

    if (!mounted) return;

    // **Nada se deriva aquí.** Lo que sale de esta pantalla es una petición y
    // un nombre; la estructura la confirma él, una sola vez, en la pantalla de
    // siempre (FR-006, FR-007).
    alPedir(ficha, _peticion);
  }

  /// Decir **qué** se reemplaza antes de que conteste (FR-018a).
  Future<bool?> _preguntarSiReemplaza(Macrociclo enCurso, Nadador ficha) {
    // **Las semanas que ya lleva, no las sesiones que ya nadó.** Saber cuántas
    // sesiones marcó pide cargar sus mesociclos y sus registros, que es media
    // pantalla de Análisis para pintar un diálogo. Las semanas transcurridas
    // salen de la estructura que ya está aquí y dicen lo mismo que él necesita
    // para decidir: cuánto lleva andado lo que va a tirar.
    final bloques = enCurso.estructura.bloques;
    final desde = bloques.isEmpty ? null : bloques.first.desde;
    final semanas = desde == null
        ? null
        : (DateTime.now().difference(desde).inDays / 7).floor();

    return showDialog<bool>(
      context: context,
      builder: (contextoDelDialogo) => AlertDialog(
        key: const Key('peticion-ya-tiene-uno'),
        title: Text('${ficha.nombre} ya tiene un macrociclo'),
        content: Text(
          '«${enCurso.nombre}», hacia el '
          '${enCurso.fechaDeCompetencia.day}/'
          '${enCurso.fechaDeCompetencia.month}/'
          '${enCurso.fechaDeCompetencia.year}.'
          '${semanas == null || semanas < 0 ? '' : semanas == 0 ? ' Empezó esta semana.' : ' Lleva $semanas ${semanas == 1 ? 'semana' : 'semanas'} andadas.'}'
          '\n\nPedir uno nuevo lo reemplaza. Lo andado no se recupera.',
        ),
        actions: [
          TextButton(
            key: const Key('peticion-no-reemplazar'),
            onPressed: () => Navigator.of(contextoDelDialogo).pop(false),
            child: const Text('Dejarlo como está'),
          ),
          TextButton(
            key: const Key('peticion-si-reemplazar'),
            onPressed: () => Navigator.of(contextoDelDialogo).pop(true),
            child: const Text('Reemplazarlo'),
          ),
        ],
      ),
    );
  }

  void _generar() {
    final resultado = _generador.generar(_peticion);

    setState(() {
      switch (resultado) {
        case GeneracionImposible(:final impedimentos):
          _impedimentos = impedimentos;
          _ultimoGenerado = null;
        case MicrocicloGenerado():
          _impedimentos = const [];
          _ultimoGenerado = resultado;
      }
    });

    if (resultado is MicrocicloGenerado) widget.alGenerar(resultado);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Generar microciclo')),
      floatingActionButton: _alcance == AlcancePedido.macrociclo
          ? (_paraQuien == null
                ? null
                : FloatingActionButton.extended(
                    key: const Key('peticion-pedir-macrociclo'),
                    // Etiqueta propia: el HUB tiene varias pantallas vivas a
                    // la vez y sus botones flotantes comparten la etiqueta por
                    // defecto. Ver `pantalla_plan.dart`.
                    heroTag: 'pedir-el-macrociclo',
                    onPressed: _pedirElMacrociclo,
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: const Text('Pedir el macrociclo'),
                  ))
          : FloatingActionButton.extended(
              heroTag: 'generar-la-semana',
              onPressed: _generar,
              icon: const Icon(Icons.auto_awesome_outlined),
              label: const Text('Generar la semana'),
            ),
      body: AnchoDeLectura(
        child: ListView(
          // **Sitio abajo para que el último campo salga de debajo del botón.**
          //
          // Un `FloatingActionButton.extended` no empuja nada: flota sobre el
          // `body`. Con el relleno igual por los cuatro lados, «Generar la
          // semana» tapaba parte de «Longitud de piscina», el último campo de la
          // lista. Los 96 px son los 56 del botón más sus 16 de margen y aire.
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            PanelImpedimentos(impedimentos: _impedimentos),
            if (_impedimentos.isNotEmpty) const SizedBox(height: 16),

            if (_ultimoGenerado != null) ...[
              PanelAvisosGeneracion(resultado: _ultimoGenerado!),
              const SizedBox(height: 16),
            ],

            // **El alcance va aquí dentro y no como quinta subpestaña.**
            //
            // La tira de `Generar` ya pide 331 px de texto en los 380 de un
            // Pixel 7, y el recorrido del quickstart de la 013 encontró
            // «Demostración» cortada incluso con los iconos quitados. Un quinto
            // segmento empujaría más allá del borde justo en la pantalla donde
            // la 018 midió que lo cortado no se ve al abrir.
            _Bloque(
              titulo: '¿Qué estás pidiendo?',
              children: [
                SegmentedButton<AlcancePedido>(
                  segments: const [
                    ButtonSegment(
                      value: AlcancePedido.unosDias,
                      label: Text('Unos días'),
                    ),
                    ButtonSegment(
                      value: AlcancePedido.macrociclo,
                      label: Text('El macrociclo'),
                    ),
                  ],
                  selected: {_alcance},
                  onSelectionChanged: (cual) {
                    setState(() => _alcance = cual.first);
                    if (cual.first == AlcancePedido.macrociclo) {
                      _mirarAQuienes();
                    }
                  },
                ),
                if (_alcance == AlcancePedido.macrociclo) ...[
                  const SizedBox(height: 12),
                  if (_leyendoNadadores)
                    const Text('Mirando a quiénes…')
                  else if ((_aQuienes ?? const <Nadador>[]).isEmpty)
                    const Text(
                      key: Key('peticion-sin-nadadores'),
                      'Un macrociclo es de un nadador, y todavía no hay '
                      'ninguno en tu comunidad a quien pedírselo.',
                    )
                  else ...[
                    const Text('¿Para quién?'),
                    const SizedBox(height: 8),
                    // **`ListTile` y no `RadioListTile`.** El Radio de Material
                    // está en transición a `RadioGroup` y su API intermedia
                    // obliga a `// ignore: deprecated_member_use` en cada uso.
                    // Una lista de la que se elige uno se dice igual de claro
                    // con `selected`, y no deja deuda que limpiar luego.
                    for (final quien in _aQuienes ?? const <Nadador>[])
                      ListTile(
                        key: Key('peticion-nadador-${quien.id}'),
                        title: Text(quien.nombre),
                        selected: _paraQuien == quien.id,
                        leading: Icon(
                          _paraQuien == quien.id
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                        ),
                        onTap: () => setState(() => _paraQuien = quien.id),
                      ),
                  ],
                ],
              ],
            ),

            _Bloque(
              titulo: 'El nadador o el grupo',
              children: [
                CampoDeOpciones<Categoria>(
                  etiqueta: 'Categoría',
                  valor: _categoria,
                  opciones: Categoria.values,
                  nombreDe: (c) =>
                      '${c.nombre} · ${c.volumenPorSesion} · '
                      '${c.sesionesPorSemana} sesiones',
                  alCambiar: (valor) => setState(() {
                    if (valor == null) return;
                    _categoria = valor;
                    _fase = valor.usaAtr
                        ? (_fase ?? FaseAtr.acumulacion)
                        : null;
                    _dias = valor.sesionesPorSemana > 7
                        ? (valor.sesionesPorSemana / 2).ceil()
                        : valor.sesionesPorSemana;
                  }),
                ),
                CampoDeOpciones<Estilo>(
                  etiqueta: 'Estilo objetivo',
                  valor: _estilo,
                  opciones: const [
                    Estilo.libre,
                    Estilo.espalda,
                    Estilo.pecho,
                    Estilo.mariposa,
                  ],
                  nombreDe: (e) => e.nombre,
                  alCambiar: (valor) =>
                      setState(() => _estilo = valor ?? _estilo),
                ),
                TextField(
                  controller: _prueba,
                  decoration: const InputDecoration(
                    labelText: 'Prueba objetivo',
                    hintText: '100 Libre',
                  ),
                ),
              ],
            ),

            _Bloque(
              titulo: 'La semana',
              children: [
                if (_categoria.usaAtr)
                  CampoDeOpciones<FaseAtr>(
                    etiqueta: 'Fase ATR',
                    valor: _fase,
                    opciones: FaseAtr.values,
                    nombreDe: (f) =>
                        '${f.nombre} · ${f.porcentajeTecnico}% técnico',
                    alCambiar: (valor) => setState(() => _fase = valor),
                  )
                else
                  const ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.info_outline),
                    title: Text('Esta categoría no usa el modelo ATR'),
                  ),
                TextField(
                  controller: _componente,
                  decoration: const InputDecoration(
                    labelText: 'Componente acentuado de la semana',
                    hintText: 'Técnica de eficiencia, ritmo competitivo…',
                    helperText:
                        'Da nombre al microciclo. Cambiarlo cambia el '
                        'plan: es lo que hace que dos semanas no salgan iguales.',
                  ),
                  maxLines: 2,
                ),
                _Numero(
                  etiqueta: 'Días disponibles',
                  valor: _dias,
                  minimo: 1,
                  maximo: 7,
                  alCambiar: (v) => setState(() => _dias = v),
                ),
                _Numero(
                  etiqueta: 'Duración de sesión (minutos)',
                  valor: _duracion,
                  minimo: 15,
                  maximo: 240,
                  paso: 15,
                  alCambiar: (v) => setState(() => _duracion = v),
                ),
                CampoDeOpciones<int>(
                  etiqueta: 'Longitud de piscina',
                  valor: _piscina,
                  opciones: const [25, 50],
                  nombreDe: (m) => '$m m',
                  alCambiar: (valor) =>
                      setState(() => _piscina = valor ?? _piscina),
                ),
              ],
            ),

            _Bloque(
              titulo: 'Diagnóstico y limitaciones',
              children: [
                TextField(
                  key: const Key('diagnostico-texto-libre'),
                  controller: _diagnostico,
                  decoration: const InputDecoration(
                    labelText: 'Errores técnicos observados, uno por línea',
                    helperText:
                        'Sin diagnóstico se sigue la progresión técnica '
                        'estándar. No se inventan errores.',
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 8),
                // **La lista del catálogo, al lado y no en lugar del campo**
                // (hallazgo 9 de la 018). El índice de términos no deduce: una
                // frase que no esté declarada se reporta como vacío de
                // Biblioteca en vez de resolverse a ojo, y eso está bien. Lo
                // que no estaba bien es que la pantalla no dijera **cuáles**
                // existen: escribir «codo caído» donde el índice declara «codo
                // caido» no prescribía nada y no había forma de saberlo.
                //
                // El texto libre se queda: es la salida que él pidió
                // conservar para un defecto que el catálogo no sabe nombrar.
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const Key('diagnostico-de-la-lista'),
                    onPressed: _elegirDeLaLista,
                    icon: const Icon(Icons.list_alt_outlined),
                    label: const Text('Elegir del catálogo'),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _lesiones,
                  decoration: const InputDecoration(
                    labelText: 'Lesiones o limitaciones, una por línea',
                    helperText:
                        'Se registran y se avisan, pero NO modifican el '
                        'plan: la Biblioteca declara qué corrige cada ejercicio, '
                        'no qué está contraindicado. Adaptarlo es tu criterio.',
                  ),
                  maxLines: 3,
                ),
              ],
            ),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

class _Bloque extends StatelessWidget {
  const _Bloque({required this.titulo, required this.children});

  final String titulo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          // **Separados, o se pisan las etiquetas.**
          //
          // Un campo con borde dibuja su etiqueta **sobre su propio borde
          // superior**. Pegados uno a otro, esa etiqueta cae justo encima del
          // borde inferior del de arriba, y lo que se ve es «Estilo objetivo»
          // tachado. El recorrido en el Pixel 7 lo encontró en tres campos de
          // la pantalla que más usa el entrenador.
          spacing: Espaciado.normal,
          children: [
            Text(titulo, style: Theme.of(context).textTheme.titleMedium),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _Numero extends StatelessWidget {
  const _Numero({
    required this.etiqueta,
    required this.valor,
    required this.minimo,
    required this.maximo,
    required this.alCambiar,
    this.paso = 1,
  });

  final String etiqueta;
  final int valor;
  final int minimo;
  final int maximo;
  final int paso;
  final void Function(int) alCambiar;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text('$etiqueta: $valor')),
        IconButton(
          onPressed: valor - paso >= minimo
              ? () => alCambiar(valor - paso)
              : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        IconButton(
          onPressed: valor + paso <= maximo
              ? () => alCambiar(valor + paso)
              : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}

/// El catálogo de diagnósticos, con buscador.
///
/// Son unas cien frases entre los términos declarados y los «error que
/// corrige» de los setenta ejercicios, así que una lista sin buscador no
/// serviría de nada. El buscador filtra por texto contenido, **sin tolerancia
/// de parecido**: la misma razón por la que el índice no deduce.
class _CatalogoDeDiagnosticos extends StatefulWidget {
  const _CatalogoDeDiagnosticos({required this.ofrecidos});

  final List<DiagnosticoOfrecido> ofrecidos;

  @override
  State<_CatalogoDeDiagnosticos> createState() =>
      _CatalogoDeDiagnosticosState();
}

class _CatalogoDeDiagnosticosState extends State<_CatalogoDeDiagnosticos> {
  String _busca = '';

  @override
  Widget build(BuildContext context) {
    final filtradas = widget.ofrecidos.where((d) {
      if (_busca.trim().isEmpty) return true;
      final aguja = _busca.toLowerCase();
      return d.frase.toLowerCase().contains(aguja) ||
          d.deQuien.toLowerCase().contains(aguja);
    }).toList();

    return AlertDialog(
      title: const Text('Diagnósticos del catálogo'),
      content: SizedBox(
        width: 520,
        height: 420,
        child: Column(
          children: [
            TextField(
              key: const Key('diagnostico-buscar'),
              decoration: const InputDecoration(
                labelText: 'Buscar',
                helperText: 'Solo lo que el catálogo nombra. No se adivina.',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (valor) => setState(() => _busca = valor),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filtradas.isEmpty
                  ? const Center(
                      key: Key('diagnostico-sin-coincidencias'),
                      child: Text(
                        'El catálogo no nombra eso. Escríbelo a mano en el '
                        'campo: se registra, y se avisa de que la Biblioteca '
                        'no tiene ejercicio para él.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtradas.length,
                      itemBuilder: (_, i) {
                        final d = filtradas[i];
                        return ListTile(
                          title: Text(d.frase),
                          subtitle: Text('${d.origen.nombre} · ${d.deQuien}'),
                          onTap: () => Navigator.of(context).pop(d.frase),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}
