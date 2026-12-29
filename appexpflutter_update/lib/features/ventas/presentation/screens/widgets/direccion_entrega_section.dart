import 'package:appexpflutter_update/config/theme/app_theme.dart';
import 'package:appexpflutter_update/features/cotizador_envio/data/repositories/shipping_repository.dart';
import 'package:appexpflutter_update/features/ventas/data/data_sources/direcciones_entrega_data_source.dart';
import 'package:appexpflutter_update/features/ventas/data/models/direccion_entrega.dart';
import 'package:appexpflutter_update/features/ventas/presentation/screens/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

/// CP de destino del envío cotizado ("Origen: ... -> Destino: 06600 ..."),
/// o '' si no se cotizó envío.
String cpDestinoCotizado(String ruta) {
  final destino = ruta.split('Destino:');
  if (destino.length < 2) return '';
  return RegExp(r'\b\d{5}\b').firstMatch(destino.last)?.group(0) ?? '';
}

/// Sección "Dirección de entrega" de la pantalla de pago. Es opcional: el
/// pedido se puede guardar sin ella. La elegida queda en
/// [UtilsVenta.direccionEntrega] y viaja como `id_direccion` en /insertPedido.
class DireccionEntregaSection extends StatefulWidget {
  const DireccionEntregaSection({
    super.key,
    required this.idCliente,
    this.nombreCliente = '',
    this.telefonoCliente = '',
  });

  final int idCliente;
  final String nombreCliente;
  final String telefonoCliente;

  @override
  State<DireccionEntregaSection> createState() =>
      _DireccionEntregaSectionState();
}

class _DireccionEntregaSectionState extends State<DireccionEntregaSection> {
  @override
  void initState() {
    super.initState();
    // Una dirección elegida para otro cliente no se arrastra a este pedido.
    if (UtilsVenta.direccionEntrega?.idCliente != widget.idCliente) {
      UtilsVenta.direccionEntrega = null;
    }
  }

  Future<void> _elegir() async {
    final elegida = await showModalBottomSheet<DireccionEntrega>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => _LibretaSheet(
        idCliente: widget.idCliente,
        nombreCliente: widget.nombreCliente,
        telefonoCliente: widget.telefonoCliente,
      ),
    );
    if (elegida != null && mounted) {
      setState(() => UtilsVenta.direccionEntrega = elegida);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = UtilsVenta.direccionEntrega;
    final cpCotizado = cpDestinoCotizado(UtilsVenta.shippingRuta);
    final cpDistinto = d != null && cpCotizado.isNotEmpty && d.cp != cpCotizado;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_shipping_outlined,
                  size: 18, color: Colores.secondaryColor),
              const SizedBox(width: 6),
              const Expanded(
                child: Text('Dirección de entrega (opcional)',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
              TextButton(
                onPressed: _elegir,
                child: Text(d == null ? 'Agregar' : 'Cambiar'),
              ),
              if (d != null)
                IconButton(
                  tooltip: 'Quitar del pedido',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () =>
                      setState(() => UtilsVenta.direccionEntrega = null),
                ),
            ],
          ),
          if (d == null)
            const Text('Sin dirección de entrega.',
                style: TextStyle(fontSize: 12, color: Colors.grey))
          else ...[
            if (d.alias.isNotEmpty)
              Text(d.alias,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600)),
            Text(d.lineaContacto, style: const TextStyle(fontSize: 12)),
            Text(d.lineaCalle, style: const TextStyle(fontSize: 12)),
            Text(d.lineaCiudad, style: const TextStyle(fontSize: 12)),
            if (d.referencia.isNotEmpty)
              Text('Ref.: ${d.referencia}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
            if (cpDistinto)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'El CP no coincide con el del envío cotizado ($cpCotizado).',
                  style: TextStyle(fontSize: 12, color: Colors.orange.shade800),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Libreta del cliente: elegir una dirección, editarla, quitarla o agregar otra.
class _LibretaSheet extends StatefulWidget {
  const _LibretaSheet({
    required this.idCliente,
    required this.nombreCliente,
    required this.telefonoCliente,
  });

  final int idCliente;
  final String nombreCliente;
  final String telefonoCliente;

  @override
  State<_LibretaSheet> createState() => _LibretaSheetState();
}

class _LibretaSheetState extends State<_LibretaSheet> {
  final _datos = GetIt.instance<DireccionesEntregaDataSource>();
  List<DireccionEntrega>? _lista;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _lista = null;
      _error = null;
    });
    try {
      final lista = await _datos.listar(widget.idCliente);
      if (mounted) setState(() => _lista = lista);
    } catch (e) {
      if (mounted) {
        setState(() => _error = DireccionesEntregaDataSource.mensajeDe(e));
      }
    }
  }

  Future<void> _formulario([DireccionEntrega? existente]) async {
    final guardada = await Navigator.of(context).push<DireccionEntrega>(
      MaterialPageRoute(
        builder: (_) => DireccionEntregaForm(
          inicial: existente ??
              DireccionEntrega(
                idCliente: widget.idCliente,
                nombre: widget.nombreCliente,
                telefono: widget.telefonoCliente.replaceAll(RegExp(r'\D'), ''),
                cp: cpDestinoCotizado(UtilsVenta.shippingRuta),
              ),
        ),
      ),
    );
    if (guardada != null && mounted) Navigator.of(context).pop(guardada);
  }

  Future<void> _quitar(DireccionEntrega d) async {
    final si = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quitar dirección'),
        content: Text(
            '¿Quitar "${d.alias.isNotEmpty ? d.alias : d.lineaCalle}" de la libreta del cliente? Los pedidos que ya la usaron conservan su copia.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Quitar')),
        ],
      ),
    );
    if (si != true) return;
    try {
      await _datos.borrar(d.idDireccion!);
      if (UtilsVenta.direccionEntrega?.idDireccion == d.idDireccion) {
        UtilsVenta.direccionEntrega = null;
      }
      await _cargar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(DireccionesEntregaDataSource.mensajeDe(e)),
          backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lista = _lista;
    final elegida = UtilsVenta.direccionEntrega?.idDireccion;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.75),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Direcciones de entrega del cliente',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    TextButton(
                        onPressed: _cargar, child: const Text('Reintentar')),
                  ],
                ),
              )
            else if (lista == null)
              const Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              )
            else ...[
              if (lista.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Este cliente aún no tiene direcciones.'),
                ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: lista.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final d = lista[i];
                    return ListTile(
                      leading: Icon(
                        d.idDireccion == elegida
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: Colores.primaryColor,
                      ),
                      title: Text(d.alias.isNotEmpty ? d.alias : d.nombre),
                      subtitle: Text(
                          '${d.lineaContacto}\n${d.lineaCalle}\n${d.lineaCiudad}'),
                      isThreeLine: true,
                      onTap: () => Navigator.of(context).pop(d),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                              tooltip: 'Editar',
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => _formulario(d)),
                          IconButton(
                              tooltip: 'Quitar',
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () => _quitar(d)),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _formulario,
                    icon: const Icon(Icons.add),
                    label: const Text('Nueva dirección'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Captura o edición de una dirección. Al escribir el CP se llenan ciudad,
/// estado y las colonias con el geocodes de envia.com.
class DireccionEntregaForm extends StatefulWidget {
  const DireccionEntregaForm({super.key, required this.inicial});

  final DireccionEntrega inicial;

  @override
  State<DireccionEntregaForm> createState() => _DireccionEntregaFormState();
}

class _DireccionEntregaFormState extends State<DireccionEntregaForm> {
  final _formKey = GlobalKey<FormState>();
  final _datos = GetIt.instance<DireccionesEntregaDataSource>();
  final _envia = ShippingRepository();

  late final _alias = TextEditingController(text: widget.inicial.alias);
  late final _nombre = TextEditingController(text: widget.inicial.nombre);
  late final _telefono = TextEditingController(text: widget.inicial.telefono);
  late final _cp = TextEditingController(text: widget.inicial.cp);
  late final _calle = TextEditingController(text: widget.inicial.calle);
  late final _numero = TextEditingController(text: widget.inicial.numero);
  late final _colonia = TextEditingController(text: widget.inicial.colonia);
  late final _ciudad = TextEditingController(text: widget.inicial.ciudad);
  late final _referencia =
      TextEditingController(text: widget.inicial.referencia);

  late String _estado = widget.inicial.estado;
  late String _estadoNombre = widget.inicial.estadoNombre;
  List<String> _colonias = const [];

  /// La colonia se escribe a mano porque no viene en la lista del CP (colonias
  /// nuevas que el geocodes de envia.com aún no tiene).
  bool _otraColonia = false;
  static const _opcionOtra = '\u0000otra';
  bool _buscandoCp = false;
  String? _avisoCp;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    if (_cp.text.length == 5) _buscarCp(conservar: true);
  }

  @override
  void dispose() {
    for (final c in [
      _alias, _nombre, _telefono, _cp, _calle, _numero,
      _colonia, _ciudad, _referencia,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// [conservar]: al abrir una dirección ya guardada no se pisan su ciudad ni
  /// su colonia; solo se cargan las colonias del CP para poder cambiarla.
  Future<void> _buscarCp({bool conservar = false}) async {
    final cp = _cp.text.trim();
    setState(() {
      _buscandoCp = true;
      _avisoCp = null;
    });
    final info = await _envia.getZipcodeInfo(cp);
    if (!mounted || _cp.text.trim() != cp) return;
    setState(() {
      _buscandoCp = false;
      if (info == null) {
        _colonias = const [];
        _avisoCp = 'No se encontró el CP; escribe ciudad y estado a mano.';
        return;
      }
      _colonias = info.suburbs;
      if (conservar && _estado.isNotEmpty) {
        // Dirección guardada con una colonia que no está en la lista.
        _otraColonia = _colonia.text.trim().isNotEmpty &&
            !_colonias.contains(_colonia.text);
        return;
      }
      _otraColonia = false;
      _ciudad.text = info.locality;
      _estado = info.stateCode2;
      _estadoNombre = info.state.name;
      if (!_colonias.contains(_colonia.text)) {
        _colonia.text = _colonias.length == 1 ? _colonias.first : '';
      }
    });
  }

  Future<void> _guardar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _guardando = true);
    final i = widget.inicial;
    try {
      final guardada = await _datos.guardar(DireccionEntrega(
        idDireccion: i.idDireccion,
        idCliente: i.idCliente,
        alias: _alias.text.trim(),
        nombre: _nombre.text.trim(),
        empresa: i.empresa,
        telefono: _telefono.text.trim(),
        ladaPais: i.ladaPais,
        correo: i.correo,
        calle: _calle.text.trim(),
        numero: _numero.text.trim(),
        colonia: _colonia.text.trim(),
        cp: _cp.text.trim(),
        ciudad: _ciudad.text.trim(),
        estado: _estado.trim().toUpperCase(),
        estadoNombre: _estadoNombre,
        pais: i.pais,
        referencia: _referencia.text.trim(),
        predeterminada: i.predeterminada,
      ));
      if (mounted) Navigator.of(context).pop(guardada);
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(DireccionesEntregaDataSource.mensajeDe(e)),
          backgroundColor: Colors.red));
    }
  }

  String? _requerido(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Requerido' : null;

  Widget _campo(
    TextEditingController c,
    String etiqueta, {
    String? Function(String?)? validator,
    TextInputType? teclado,
    List<TextInputFormatter>? formato,
    int? max,
    String? ayuda,
    Widget? sufijo,
    ValueChanged<String>? onChanged,
    TextCapitalization mayusculas = TextCapitalization.words,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c,
          validator: validator,
          keyboardType: teclado,
          inputFormatters: formato,
          maxLength: max,
          onChanged: onChanged,
          textCapitalization: mayusculas,
          decoration: InputDecoration(
            labelText: etiqueta,
            helperText: ayuda,
            counterText: '',
            suffixIcon: sufijo,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final soloDigitos = [FilteringTextInputFormatter.digitsOnly];
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.inicial.idDireccion == null
            ? 'Nueva dirección de entrega'
            : 'Editar dirección de entrega'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _campo(_nombre, 'Nombre de quien recibe *',
                  validator: _requerido, max: 120),
              _campo(_telefono, 'Teléfono de quien recibe (10 dígitos) *',
                  teclado: TextInputType.phone,
                  formato: soloDigitos,
                  max: 10,
                  validator: (v) => (v ?? '').length == 10
                      ? null
                      : 'Deben ser 10 dígitos'),
              _campo(_cp, 'Código postal *',
                  teclado: TextInputType.number,
                  formato: soloDigitos,
                  max: 5,
                  ayuda: _avisoCp,
                  sufijo: _buscandoCp
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                              width: 16,
                              height: 16,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2)),
                        )
                      : null,
                  validator: (v) =>
                      (v ?? '').length == 5 ? null : 'Deben ser 5 dígitos',
                  onChanged: (v) {
                    if (v.length == 5) _buscarCp();
                  }),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: _campo(_ciudad, 'Ciudad *',
                        validator: _requerido, max: 120),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextFormField(
                        key: ValueKey('estado-$_estado'),
                        initialValue: _estado,
                        maxLength: 3,
                        textCapitalization: TextCapitalization.characters,
                        validator: _requerido,
                        onChanged: (v) {
                          _estado = v;
                          _estadoNombre = '';
                        },
                        decoration: InputDecoration(
                          labelText: 'Estado *',
                          helperText:
                              _estadoNombre.isEmpty ? null : _estadoNombre,
                          counterText: '',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_colonias.isNotEmpty && !_otraColonia)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('colonia-${_cp.text}-${_colonia.text}'),
                    initialValue: _colonias.contains(_colonia.text)
                        ? _colonia.text
                        : null,
                    isExpanded: true,
                    items: [
                      for (final c in _colonias)
                        DropdownMenuItem(
                            value: c,
                            child: Text(c, overflow: TextOverflow.ellipsis)),
                      const DropdownMenuItem(
                          value: _opcionOtra,
                          child: Text('Otra colonia (escribirla)...',
                              style: TextStyle(fontStyle: FontStyle.italic))),
                    ],
                    onChanged: (v) => setState(() {
                      if (v == _opcionOtra) {
                        _otraColonia = true;
                        _colonia.text = '';
                      } else {
                        _colonia.text = v ?? '';
                      }
                    }),
                    decoration: const InputDecoration(
                      labelText: 'Colonia',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                )
              else
                _campo(_colonia, 'Colonia',
                    max: 120,
                    ayuda: _otraColonia ? 'Escribe el nombre de la colonia' : null,
                    sufijo: _otraColonia
                        ? IconButton(
                            tooltip: 'Elegir de la lista',
                            icon: const Icon(Icons.list),
                            onPressed: () => setState(() {
                              _otraColonia = false;
                              _colonia.text = '';
                            }),
                          )
                        : null),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: _campo(_calle, 'Calle *',
                        validator: _requerido, max: 150),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: _campo(_numero, 'Número', max: 30),
                  ),
                ],
              ),
              _campo(_referencia, 'Referencias (entre calles, fachada)',
                  max: 250),
              _campo(_alias, 'Alias (Casa, Oficina...)', max: 40),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _guardando ? null : _guardar,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(_guardando ? 'Guardando...' : 'Guardar dirección'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
