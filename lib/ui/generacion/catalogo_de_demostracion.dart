/// El catálogo del mes de demostración, por categoría (feature 013, US1).
///
/// **Esta pantalla es la que mantiene intacto el principio IV.** Un mes que
/// alguien recibe sin que él la conozca solo es defendible si lo que recibe es
/// una estructura que él firmó por adelantado, y la constitución lo respalda
/// con una frase concreta:
///
/// > fijada esa estructura, mesociclos, microciclos y sesiones se derivan por
/// > construcción: ahí no queda criterio que delegar.
///
/// Aquí se fija. Tres estructuras por categoría, ni dos ni cuatro: con dos, el
/// catálogo no se ofrece; con cuatro, ella elegiría entre opciones que él no
/// contó. Lo que distingue a las tres es **el componente acentuado** (FR-008), y
/// lo que ella lee de cada una es un texto que él escribe (FR-007).
///
/// ---
///
/// **Los tres estados del catálogo son tres pantallas distintas** (FR-005), y
/// eso es lo único que esta pantalla hace con cuidado especial:
///
/// - *Faltan N*: definitivo. Él tiene trabajo que hacer.
/// - *Se ofrece*: tres, confirmadas.
/// - *No se pudo leer*: **ni lo uno ni lo otro**, y con un botón para volver a
///   intentarlo.
///
/// Confundir el tercero con el primero le diría «todavía no hay nada» sobre un
/// catálogo que sí existe y que su teléfono no alcanzó. El proyecto ha pagado
/// cuatro veces por ese defecto; esta es la pantalla donde se vería.
///
/// **Y confirmar no se hace aquí.** Lo que se guarda es su firma, y una firma
/// que escribe el cliente no es una firma: va por [AlConfirmarEstructura], que
/// llama al servidor. Sin servidor no hay botón, y se dice por qué.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/demostracion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/tres_propuestas.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/ui/componentes/aviso.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

/// Lo que él confirma, **a través del servidor**.
///
/// Sin `diasPorSemana`: es el de la categoría y no una decisión suya
/// (FR-016). Sin `confirmadaPor` ni `confirmadaEn`: son del servidor
/// (garantía S2), y no tener dónde ponerlos es más firme que acordarse de no
/// ponerlos.
typedef AlConfirmarEstructura =
    Future<void> Function({
      required Categoria categoria,
      required String componenteAcentuado,
      required FaseAtr? faseAtr,
      required String titulo,
      required String paraQueSirve,
      required Estilo estiloObjetivo,
      required String pruebaObjetivo,
      required int duracionSesionMinutos,
      String? reemplazaA,
    });

/// La duración mínima que una sesión de esta categoría necesita.
///
/// No es una invención de la pantalla: es la comprobación que
/// `ValidacionPeticion` hace con [EstimacionDuracion], y si él pusiera menos, el
/// motor se negaría a componer cada sesión del mes. Se redondea hacia arriba a
/// cinco minutos para que el número que sale por omisión sea uno de verdad.

class CatalogoDelEntrenador extends StatefulWidget {
  const CatalogoDelEntrenador({
    super.key,
    required this.demostracion,
    required this.versionMetodologia,
    this.alConfirmar,
  });

  /// De donde se lee lo confirmado. Nulo no se contempla: sin repositorio no
  /// hay nada que decir, y la pantalla no se monta.
  final RepositorioDemostracion demostracion;

  final String versionMetodologia;

  /// Confirma, pasando por el servidor. **Nulo sin servidor**, y entonces no
  /// hay botón de confirmar.
  final AlConfirmarEstructura? alConfirmar;

  @override
  State<CatalogoDelEntrenador> createState() => _CatalogoDelEntrenadorState();
}

class _CatalogoDelEntrenadorState extends State<CatalogoDelEntrenador> {
  /// Lo leído, por categoría. Vacío mientras se lee.
  Map<Categoria, CatalogoDeDemostracion> _catalogos = const {};
  bool _cargando = true;

  /// Cuál está abierta. Nula = la lista de las cinco.
  Categoria? _abierta;

  /// Qué versión se está editando, si se está editando alguna.
  String? _editando;

  final _titulo = TextEditingController();
  final _acento = TextEditingController();
  final _paraQueSirve = TextEditingController();
  final _prueba = TextEditingController();
  final _duracion = TextEditingController();
  FaseAtr? _fase;
  Estilo _estilo = Estilo.libre;

  bool _faltaAlgo = false;
  bool _confirmando = false;
  String? _noSePudoConfirmar;

  @override
  void initState() {
    super.initState();
    _leer();
  }

  @override
  void dispose() {
    _titulo.dispose();
    _acento.dispose();
    _paraQueSirve.dispose();
    _prueba.dispose();
    _duracion.dispose();
    super.dispose();
  }

  Future<void> _leer() async {
    setState(() => _cargando = true);

    final leidos = <Categoria, CatalogoDeDemostracion>{};
    for (final categoria in Categoria.values) {
      leidos[categoria] = await widget.demostracion.catalogoDe(categoria);
    }

    if (!mounted) return;
    setState(() {
      _catalogos = leidos;
      _cargando = false;
    });
  }

  void _empezarDeCero(Categoria categoria) {
    _editando = null;
    _titulo.text = '';
    _acento.text = '';
    _paraQueSirve.text = '';
    _prueba.text = '';
    _duracion.text = duracionMinimaDe(categoria).toString();
    // En las categorías que usan ATR la fase es obligatoria, así que sale una
    // puesta y no un hueco (FR-008b).
    _fase = categoria.usaAtr ? FaseAtr.acumulacion : null;
    _estilo = Estilo.libre;
    _faltaAlgo = false;
    _noSePudoConfirmar = null;
  }

  /// Rellena el formulario con la siguiente propuesta que falte.
  ///
  /// **Rellena, no confirma**, y la diferencia es el principio IV entero: lo
  /// que queda en pantalla es un borrador que él lee, corrige y firma. FR-002
  /// lo dice con todas las letras —una propuesta que no se puede ver ni
  /// corregir no es una propuesta, es una decisión— y es la misma forma que
  /// `esqueletoParaMacrociclo` ya usa.
  ///
  /// Propone **la siguiente que falta**, comparando por acento con lo que ya
  /// está confirmado: si él ya firmó la de técnica, el botón ofrece la
  /// siguiente y no le repite una que el servidor rechazaría (S4).
  void _proponer(Categoria categoria) {
    final yaEstan = _loQueHay(
      _catalogos[categoria],
    ).map((e) => e.componenteAcentuado.trim().toLowerCase()).toSet();

    final pendientes = tresPropuestasPara(categoria)
        .where((p) => !yaEstan.contains(p.componenteAcentuado.toLowerCase()))
        .toList();
    if (pendientes.isEmpty || _cuantasQuedanPorProponer(categoria) == 0) {
      return;
    }

    setState(() {
      final propuesta = pendientes.first;
      _editando = null;
      _titulo.text = propuesta.titulo;
      _acento.text = propuesta.componenteAcentuado;
      // **Desde el principio.** Asignar `.text` deja el cursor al final y el
      // campo desplazado con él, así que lo primero que se leía era la última
      // línea del texto propuesto.
      _ponerDesdeElPrincipio(_paraQueSirve, propuesta.paraQueSirve);
      _prueba.text = propuesta.pruebaObjetivo;
      _duracion.text = propuesta.duracionSesionMinutos.toString();
      _fase = propuesta.faseAtr;
      _estilo = propuesta.estiloObjetivo;
      _faltaAlgo = false;
      _noSePudoConfirmar = null;
    });
  }

  /// Cuántas de las tres propuestas quedan por firmar en esta categoría.
  /// Pone el texto **y deja el cursor al principio**, para que lo primero
  /// que se lea sea la primera línea y no la última.
  void _ponerDesdeElPrincipio(TextEditingController campo, String texto) {
    campo.value = TextEditingValue(
      text: texto,
      selection: const TextSelection.collapsed(offset: 0),
    );
  }

  int _cuantasQuedanPorProponer(Categoria categoria) {
    // **Lo menor de dos cosas**, y la segunda importa: las propuestas que
    // faltan por acento, y los huecos que quedan de los tres. Si él ya firmó
    // una con un acento suyo —uno que no está entre los tres propuestos—,
    // ofrecerle tres más lo llevaría a confirmar una cuarta, y el servidor la
    // rechaza sin hacer sitio (S3). Un botón que termina en una negativa es
    // peor que no tener botón.
    final loQueHay = _loQueHay(_catalogos[categoria]);
    final huecos = estructurasQueHacenFalta - loQueHay.length;
    if (huecos <= 0) return 0;

    final yaEstan = loQueHay
        .map((e) => e.componenteAcentuado.trim().toLowerCase())
        .toSet();
    final pendientes = tresPropuestasPara(categoria)
        .where((p) => !yaEstan.contains(p.componenteAcentuado.toLowerCase()))
        .length;

    return pendientes < huecos ? pendientes : huecos;
  }

  void _abrir(Categoria categoria) {
    setState(() {
      _abierta = categoria;
      _empezarDeCero(categoria);
    });
  }

  void _editar(EstructuraDeDemostracion estructura) {
    setState(() {
      _editando = estructura.id;
      _titulo.text = estructura.titulo;
      _acento.text = estructura.componenteAcentuado;
      _ponerDesdeElPrincipio(_paraQueSirve, estructura.paraQueSirve);
      _prueba.text = estructura.pruebaObjetivo;
      _duracion.text = estructura.duracionSesionMinutos.toString();
      _fase = estructura.faseAtr;
      _estilo = estructura.estiloObjetivo;
      _faltaAlgo = false;
      _noSePudoConfirmar = null;
    });
  }

  Future<void> _confirmar(Categoria categoria) async {
    final alConfirmar = widget.alConfirmar;
    if (alConfirmar == null || _confirmando) return;

    final titulo = _titulo.text.trim();
    final acento = _acento.text.trim();
    final texto = _paraQueSirve.text.trim();
    final prueba = _prueba.text.trim();
    final duracion = int.tryParse(_duracion.text.trim()) ?? 0;

    // **Nada a medias.** El servidor lo negaría igual; decirlo aquí le ahorra
    // el viaje y le dice qué falta.
    if (titulo.isEmpty ||
        acento.isEmpty ||
        texto.isEmpty ||
        prueba.isEmpty ||
        duracion < duracionMinimaDe(categoria)) {
      setState(() => _faltaAlgo = true);
      return;
    }

    setState(() {
      _faltaAlgo = false;
      _confirmando = true;
      _noSePudoConfirmar = null;
    });

    try {
      await alConfirmar(
        categoria: categoria,
        componenteAcentuado: acento,
        // Exactamente donde el motor la admite: obligatoria si la categoría usa
        // ATR, prohibida si no (FR-008b).
        faseAtr: categoria.usaAtr ? (_fase ?? FaseAtr.acumulacion) : null,
        titulo: titulo,
        paraQueSirve: texto,
        estiloObjetivo: _estilo,
        pruebaObjetivo: prueba,
        duracionSesionMinutos: duracion,
        reemplazaA: _editando,
      );
      if (!mounted) return;
      setState(() {
        _confirmando = false;
        _empezarDeCero(categoria);
      });
      await _leer();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _confirmando = false;
        // Lo que diga el servidor, que ya viene en español y pensado para
        // quien lo lee.
        _noSePudoConfirmar = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(Espaciado.generoso),
          child: CircularProgressIndicator(key: Key('cargando-catalogo')),
        ),
      );
    }

    final abierta = _abierta;
    return SingleChildScrollView(
      key: const Key('catalogo-de-demostracion'),
      padding: const EdgeInsets.all(Espaciado.amplio),
      child: abierta == null
          ? _lasCinco(context)
          : _laAbierta(context, abierta),
    );
  }

  Widget _lasCinco(BuildContext context) {
    final alguno = _catalogos.values.any((c) => c is NoSePudoLeer);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Mes de demostración',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: Espaciado.corto),
        const Text(
          'Quien entra sin entrenador puede armar un mes gratis, eligiendo '
          'entre tres estructuras de su categoría. Las tres las confirmas tú, '
          'una vez por categoría, y lo que recibe lleva tu nombre.',
        ),
        if (alguno) ...[
          const SizedBox(height: Espaciado.amplio),
          Aviso(
            tono: TonoDeAviso.error,
            titulo: 'No se pudo leer el catálogo',
            mensaje:
                'Esto no quiere decir que no haya nada confirmado: quiere '
                'decir que no se pudo leer. Vuelve a intentarlo.',
            acciones: [
              TextButton(
                key: const Key('reintentar-catalogo'),
                onPressed: _leer,
                child: const Text('Volver a intentarlo'),
              ),
            ],
          ),
        ],
        const SizedBox(height: Espaciado.amplio),
        for (final categoria in Categoria.values) ...[
          _TarjetaDeCategoria(
            categoria: categoria,
            catalogo: _catalogos[categoria],
            alAbrir: () => _abrir(categoria),
          ),
          const SizedBox(height: Espaciado.normal),
        ],
      ],
    );
  }

  Widget _laAbierta(BuildContext context, Categoria categoria) {
    final catalogo = _catalogos[categoria];
    final vigentes = catalogo is HayTres
        ? catalogo.estructuras
        : <EstructuraDeDemostracion>[];
    final faltan = catalogo is NoHaySuficientes ? catalogo.cuantasFaltan : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('volver-al-catalogo'),
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Volver',
              onPressed: () => setState(() => _abierta = null),
            ),
            const SizedBox(width: Espaciado.corto),
            Expanded(
              child: Text(
                categoria.nombre,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: Espaciado.corto),
        Text(
          '${categoria.sesionesPorSemana} sesiones por semana, '
          '${categoria.volumenPorSesion} por sesión. '
          '${categoria.usaAtr ? 'Planifica por fases ATR.' : 'No usa el modelo ATR.'}',
        ),
        const SizedBox(height: Espaciado.amplio),

        if (catalogo is NoSePudoLeer)
          Aviso(
            tono: TonoDeAviso.error,
            titulo: 'No se pudo leer el catálogo',
            mensaje: catalogo.porque,
            acciones: [
              TextButton(
                onPressed: _leer,
                child: const Text('Volver a intentarlo'),
              ),
            ],
          )
        else ...[
          for (final estructura in _loQueHay(catalogo)) ...[
            _TarjetaDeEstructura(
              estructura: estructura,
              alEditar: widget.alConfirmar == null
                  ? null
                  : () => _editar(estructura),
            ),
            const SizedBox(height: Espaciado.normal),
          ],
          if (vigentes.isEmpty && faltan > 0)
            Text(
              faltan == 1
                  ? 'Falta 1 estructura para poder ofrecer esta categoría.'
                  : 'Faltan $faltan estructuras para poder ofrecer esta '
                        'categoría.',
            ),
          const SizedBox(height: Espaciado.seccion),
          _formulario(context, categoria),
        ],
      ],
    );
  }

  List<EstructuraDeDemostracion> _loQueHay(CatalogoDeDemostracion? catalogo) =>
      switch (catalogo) {
        HayTres(estructuras: final e) => e,
        NoHaySuficientes(vigentes: final v) => v,
        _ => const <EstructuraDeDemostracion>[],
      };

  Widget _formulario(BuildContext context, Categoria categoria) {
    if (widget.alConfirmar == null) {
      return Aviso(
        key: const Key('sin-servidor'),
        tono: TonoDeAviso.informativo,
        titulo: 'Aquí no se puede confirmar',
        mensaje:
            'Lo que se guarda es tu firma, y eso pasa por el servidor. En modo '
            'local se puede ver el catálogo, no confirmarlo.',
      );
    }

    final editando = _editando;

    return Tarjeta(
      holgada: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            editando == null
                ? 'Añadir una estructura'
                : 'Editar una estructura',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (editando != null) ...[
            const SizedBox(height: Espaciado.corto),
            const Text(
              'Esto crea una versión nueva. La anterior se retira y no cambia: '
              'quien ya tiene un mes derivado de ella sigue con el que '
              'recibió.',
            ),
          ],
          const SizedBox(height: Espaciado.amplio),

          // **El atajo**, y solo cuando quede algo que proponer.
          //
          // Llenar las quince a mano —cinco categorías por tres— es lo que
          // hacía que el catálogo se quedara vacío. Esto pone delante lo que
          // la metodología ya dice para esta categoría, y lo que él hace
          // después es lo de siempre: leerlo, cambiar lo que quiera y firmar.
          if (editando == null && _cuantasQuedanPorProponer(categoria) > 0) ...[
            OutlinedButton.icon(
              key: const Key('proponer-la-siguiente'),
              onPressed: () => _proponer(categoria),
              icon: const Icon(Icons.auto_awesome_outlined),
              // **Dice qué cuenta.** Antes decía «quedan 3 de 3» también
              // después de rellenar el formulario —cuenta confirmadas, que es
              // correcto— y se leía como que el botón no había hecho nada.
              label: Text(
                'Proponer una · '
                '${_cuantasQuedanPorProponer(categoria)} sin confirmar',
              ),
            ),
            const SizedBox(height: Espaciado.corto),
            Text(
              key: const Key('la-propuesta-es-tuya'),
              'Rellena el formulario con lo que la metodología dice para '
              '${categoria.nombre}. Cámbialo todo lo que quieras: no se '
              'ofrece nada hasta que lo confirmes.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: Espaciado.amplio),
          ],

          TextField(
            key: const Key('campo-titulo'),
            controller: _titulo,
            decoration: const InputDecoration(
              labelText: 'Título',
              helperText: 'Lo primero que ella lee.',
            ),
          ),
          const SizedBox(height: Espaciado.normal),
          TextField(
            key: const Key('campo-acento'),
            controller: _acento,
            decoration: const InputDecoration(
              labelText: 'Componente acentuado',
              helperText:
                  'Lo que distingue a esta de las otras dos. No se repite '
                  'dentro de la misma categoría.',
            ),
          ),
          const SizedBox(height: Espaciado.normal),
          TextField(
            key: const Key('campo-para-que-sirve'),
            controller: _paraQueSirve,
            // **Crece con lo que tiene dentro**, hasta ocho líneas.
            //
            // Con tres fijas, el texto propuesto —cuatro— no cabía, y el
            // campo aparecía además desplazado al final: lo primero que leía
            // el entrenador era «final. El mes trabaja el fondo…», a mitad de
            // frase. FR-002 pide que pueda **verlo y corregirlo** antes de
            // firmar: «una propuesta que no se puede ver ni corregir no es
            // una propuesta, es una decisión». Lo encontró el recorrido en el
            // Pixel 7.
            minLines: 3,
            maxLines: 8,
            decoration: const InputDecoration(
              labelText: 'Para qué sirve',
              helperText:
                  'Escrito para ella: qué gana con este mes y en qué se '
                  'diferencia de los otros dos.',
            ),
          ),
          const SizedBox(height: Espaciado.normal),
          TextField(
            key: const Key('campo-prueba'),
            controller: _prueba,
            decoration: const InputDecoration(
              labelText: 'Prueba objetivo',
              helperText:
                  'La de la estructura, no la de ella: quien llega sin '
                  'entrenador no tiene ninguna.',
            ),
          ),
          const SizedBox(height: Espaciado.normal),
          DropdownButtonFormField<Estilo>(
            key: const Key('campo-estilo'),
            initialValue: _estilo,
            decoration: const InputDecoration(labelText: 'Estilo objetivo'),
            items: [
              for (final estilo in Estilo.values)
                DropdownMenuItem(value: estilo, child: Text(estilo.nombre)),
            ],
            onChanged: (estilo) =>
                setState(() => _estilo = estilo ?? Estilo.libre),
          ),
          if (categoria.usaAtr) ...[
            const SizedBox(height: Espaciado.normal),
            DropdownButtonFormField<FaseAtr>(
              key: const Key('campo-fase'),
              initialValue: _fase ?? FaseAtr.acumulacion,
              decoration: const InputDecoration(
                labelText: 'Fase ATR',
                helperText: 'Obligatoria en esta categoría.',
              ),
              items: [
                for (final fase in FaseAtr.values)
                  DropdownMenuItem(value: fase, child: Text(fase.nombre)),
              ],
              onChanged: (fase) => setState(() => _fase = fase),
            ),
          ],
          const SizedBox(height: Espaciado.normal),
          TextField(
            key: const Key('campo-duracion'),
            controller: _duracion,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Duración de la sesión (minutos)',
              helperText:
                  'Al menos ${duracionMinimaDe(categoria)}: con menos, el '
                  'volumen mínimo de la categoría no cabe.',
            ),
          ),
          if (_faltaAlgo) ...[
            const SizedBox(height: Espaciado.amplio),
            Aviso(
              key: const Key('falta-algo'),
              tono: TonoDeAviso.cuidado,
              mensaje:
                  'Falta algo: título, componente acentuado, el texto para '
                  'ella, la prueba objetivo y una duración de al menos '
                  '${duracionMinimaDe(categoria)} minutos.',
            ),
          ],
          if (_noSePudoConfirmar != null) ...[
            const SizedBox(height: Espaciado.amplio),
            Aviso(
              key: const Key('no-se-pudo-confirmar'),
              tono: TonoDeAviso.error,
              titulo: 'No se confirmó',
              mensaje: _noSePudoConfirmar!,
            ),
          ],
          const SizedBox(height: Espaciado.amplio),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (editando != null)
                TextButton(
                  key: const Key('cancelar-edicion'),
                  onPressed: () => setState(() => _empezarDeCero(categoria)),
                  child: const Text('Cancelar'),
                ),
              const SizedBox(width: Espaciado.corto),
              FilledButton(
                key: const Key('confirmar-estructura'),
                onPressed: _confirmando ? null : () => _confirmar(categoria),
                child: Text(
                  editando == null ? 'Confirmar' : 'Confirmar cambio',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Una categoría, con su estado. **Los tres estados son tres cosas distintas.**
class _TarjetaDeCategoria extends StatelessWidget {
  const _TarjetaDeCategoria({
    required this.categoria,
    required this.catalogo,
    required this.alAbrir,
  });

  final Categoria categoria;
  final CatalogoDeDemostracion? catalogo;
  final VoidCallback alAbrir;

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  categoria.nombre,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: Espaciado.minimo),
                _estado(context),
              ],
            ),
          ),
          TextButton(
            key: Key('abrir-${categoria.name}'),
            onPressed: alAbrir,
            child: const Text('Abrir'),
          ),
        ],
      ),
    );
  }

  Widget _estado(BuildContext context) => switch (catalogo) {
    // **Ni «faltan tres» ni «se ofrece».** Esto se arregla esperando; lo otro
    // es trabajo suyo.
    NoSePudoLeer() => Row(
      key: Key('no-se-pudo-leer-${categoria.name}'),
      children: [
        const Icon(Icons.cloud_off_outlined, size: 18),
        const SizedBox(width: Espaciado.minimo),
        const Expanded(child: Text('No se pudo leer')),
      ],
    ),
    HayTres() => Row(
      key: Key('se-ofrece-${categoria.name}'),
      children: [
        const Icon(Icons.check_circle_outline, size: 18),
        const SizedBox(width: Espaciado.minimo),
        const Expanded(child: Text('Se ofrece: tres estructuras')),
      ],
    ),
    NoHaySuficientes(cuantasFaltan: final faltan, sobran: final sobran) => Row(
      key: Key('faltan-${categoria.name}'),
      children: [
        const Icon(Icons.hourglass_empty, size: 18),
        const SizedBox(width: Espaciado.minimo),
        Expanded(
          child: Text(
            sobran
                ? 'Hay más de tres: revísalo'
                : faltan == 1
                ? 'Falta 1 — todavía no se ofrece'
                : 'Faltan $faltan — todavía no se ofrece',
          ),
        ),
      ],
    ),
    // Nulo solo mientras se lee, y entonces esta tarjeta no se monta.
    _ => const SizedBox.shrink(),
  };
}

class _TarjetaDeEstructura extends StatelessWidget {
  const _TarjetaDeEstructura({required this.estructura, this.alEditar});

  final EstructuraDeDemostracion estructura;
  final VoidCallback? alEditar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;

    return Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(estructura.titulo, style: tema.titleMedium)),
              if (alEditar != null)
                TextButton(
                  key: Key('editar-${estructura.id}'),
                  onPressed: alEditar,
                  child: const Text('Editar'),
                ),
            ],
          ),
          const SizedBox(height: Espaciado.minimo),
          // El eje que distingue a las tres, a la vista y solo (FR-008).
          Text(estructura.componenteAcentuado, style: tema.labelLarge),
          if (estructura.faseAtr != null) ...[
            const SizedBox(height: Espaciado.minimo),
            Text('Fase ${estructura.faseAtr!.nombre}', style: tema.bodySmall),
          ],
          const SizedBox(height: Espaciado.corto),
          Text(estructura.paraQueSirve),
          const SizedBox(height: Espaciado.corto),
          Text(
            '${estructura.pruebaObjetivo} · '
            '${estructura.duracionSesionMinutos} min por sesión · '
            'versión ${estructura.version}',
            style: tema.bodySmall,
          ),
          const SizedBox(height: Espaciado.minimo),
          // Su nombre, no su identificador (FR-009a, principio V).
          Text(
            'Confirmada por ${estructura.confirmadaPor}',
            style: tema.bodySmall,
          ),
        ],
      ),
    );
  }
}
