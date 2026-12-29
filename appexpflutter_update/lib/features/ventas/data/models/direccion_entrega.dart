/// Dirección de entrega de un cliente (no es la fiscal). Sus campos son los de
/// una dirección de envia.com; [estado] es el código de 2 letras que entrega
/// su geocodes ("CX", "NL", "EM"...), que es el que pide su API.
class DireccionEntrega {
  const DireccionEntrega({
    this.idDireccion,
    required this.idCliente,
    this.alias = '',
    this.nombre = '',
    this.empresa = '',
    this.telefono = '',
    this.ladaPais = '52',
    this.correo = '',
    this.calle = '',
    this.numero = '',
    this.colonia = '',
    this.cp = '',
    this.ciudad = '',
    this.estado = '',
    this.estadoNombre = '',
    this.pais = 'MX',
    this.referencia = '',
    this.predeterminada = false,
  });

  /// null mientras no se ha guardado en la libreta.
  final int? idDireccion;
  final int idCliente;
  final String alias;

  /// Quien recibe.
  final String nombre;
  final String empresa;
  final String telefono;
  final String ladaPais;
  final String correo;
  final String calle;

  /// Exterior e interior juntos: "120 INT 4".
  final String numero;
  final String colonia;
  final String cp;
  final String ciudad;
  final String estado;
  final String estadoNombre;
  final String pais;
  final String referencia;
  final bool predeterminada;

  factory DireccionEntrega.fromJson(Map<String, dynamic> json) {
    String s(String k) => (json[k] ?? '').toString();
    return DireccionEntrega(
      idDireccion: int.tryParse(s('id_direccion')),
      idCliente: int.tryParse(s('id_cliente')) ?? 0,
      alias: s('alias'),
      nombre: s('nombre'),
      empresa: s('empresa'),
      telefono: s('telefono'),
      ladaPais: s('lada_pais').isEmpty ? '52' : s('lada_pais'),
      correo: s('correo'),
      calle: s('calle'),
      numero: s('numero'),
      colonia: s('colonia'),
      cp: s('cp'),
      ciudad: s('ciudad'),
      estado: s('estado'),
      estadoNombre: s('estado_nombre'),
      pais: s('pais').isEmpty ? 'MX' : s('pais'),
      referencia: s('referencia'),
      predeterminada: s('predeterminada') == '1' || s('predeterminada') == 'true',
    );
  }

  Map<String, dynamic> toJson() => {
        'id_cliente': idCliente,
        if (idDireccion != null) 'id_direccion': idDireccion,
        'alias': alias,
        'nombre': nombre,
        'empresa': empresa,
        'telefono': telefono,
        'lada_pais': ladaPais,
        'correo': correo,
        'calle': calle,
        'numero': numero,
        'colonia': colonia,
        'cp': cp,
        'ciudad': ciudad,
        'estado': estado,
        'estado_nombre': estadoNombre,
        'pais': pais,
        'referencia': referencia,
        'predeterminada': predeterminada,
      };

  /// "Av. Reforma 120 INT 4, Juárez"
  String get lineaCalle => [
        [calle, numero].where((e) => e.trim().isNotEmpty).join(' '),
        colonia,
      ].where((e) => e.trim().isNotEmpty).join(', ');

  /// "06600 Cuauhtémoc, CX"
  String get lineaCiudad => [
        [cp, ciudad].where((e) => e.trim().isNotEmpty).join(' '),
        estado,
      ].where((e) => e.trim().isNotEmpty).join(', ');

  /// "Juan Pérez · 5512345678"
  String get lineaContacto =>
      [nombre, telefono].where((e) => e.trim().isNotEmpty).join(' · ');
}
