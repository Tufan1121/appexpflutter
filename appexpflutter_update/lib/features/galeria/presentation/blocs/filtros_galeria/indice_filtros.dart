import 'package:galeria/domain/entities/galeria_entity.dart';
import 'package:galeria/domain/entities/galeria_filtros_entity.dart';

/// Una opción de un filtro con cuántos modelos la tienen.
class OpcionFiltro {
  final String valor;
  final int cuenta;
  const OpcionFiltro(this.valor, this.cuenta);
}

/// Opciones que hay para cada filtro en lo que está cargado en la galería.
class OpcionesFiltros {
  final List<OpcionFiltro> colores;
  final List<OpcionFiltro> estilos;
  final List<OpcionFiltro> tamanos;
  const OpcionesFiltros({
    this.colores = const [],
    this.estilos = const [],
    this.tamanos = const [],
  });
}

/// Filtros Color, Estilo y Tamaño de la galería. Es la versión reducida de
/// los de la galería web (gallery.html): misma lógica, menos filtros.
class IndiceFiltros {
  static const ordenEstilos = [
    'MODERNO', 'CLASICO', 'GEOMETRICO', 'LISO', 'FLORAL', 'CENEFA',
    'IRREGULAR', 'VINTAGE DESLAVADO', 'ABSTRACTO', 'SHAGGY', 'TRIBAL',
    'FIBRA NATURAL', 'INFANTIL', //
  ];
  static const ordenTamanos = [
    'CHICO',
    'MEDIANO',
    'GRANDE',
    'PASILLO',
    'REDONDO'
  ];
  static const maxColores = 26;

  final Map<String, _Diseno> _porDiseno = {};
  final Map<String, FiltroFotoEntity> _porFoto = {};

  // Características que un diseño de línea presta a sus fotos sin etiquetar
  List<GaleriaEntity>? _itemsPrestamo;
  Map<String, FiltroFotoEntity> _prestamo = const {};

  IndiceFiltros(GaleriaFiltrosEntity datos) {
    for (final d in datos.disenos) {
      _porDiseno['${norm(d.descripcio)}|${norm(d.diseno)}'] = _Diseno(
        colores:
            d.colores.map(norm).where((c) => c.isNotEmpty).toSet().toList(),
        tamanos: d.medidas.expand(tamanosDeMedida).toSet().toList(),
      );
    }
    for (final f in datos.fotos) {
      _porFoto[f.foto.trim().toLowerCase()] = f;
    }
  }

  /// Sin acentos, en mayúsculas y sin espacios a los lados.
  static String norm(String s) {
    const de = 'ÁÀÄÂÉÈËÊÍÌÏÎÓÒÖÔÚÙÜÛÑ';
    const a = 'AAAAEEEEIIIIOOOOUUUUN';
    final t = s.toUpperCase().trim();
    final sb = StringBuffer();
    for (final ch in t.split('')) {
      final i = de.indexOf(ch);
      sb.write(i < 0 ? ch : a[i]);
    }
    return sb.toString();
  }

  /// Medida "1.20 X 0.80" -> categorías de tamaño. Un redondo se captura con
  /// largo y ancho iguales (el valor real es el diámetro).
  static List<String> tamanosDeMedida(String medida) {
    final t = norm(medida);
    final out = <String>[];
    final nums = RegExp(r'\d+(?:\.\d+)?')
        .allMatches(t)
        .map((m) => double.parse(m[0]!))
        .map((n) => n > 20 ? n / 100 : n) // cm -> m
        .toList();
    if (RegExp(r'RED|CIRC').hasMatch(t)) out.add('REDONDO');
    if (nums.length >= 2 && nums[0] > 0 && nums[1] > 0) {
      final a = nums[0], b = nums[1];
      final area = a * b;
      final prop = (a > b ? a : b) / (a > b ? b : a);
      out.add(area < 2
          ? 'CHICO'
          : area < 5
              ? 'MEDIANO'
              : 'GRANDE');
      if (prop >= 2.2) out.add('PASILLO');
      if ((a - b).abs() < 0.01 && !out.contains('REDONDO')) out.add('REDONDO');
    }
    return out;
  }

  static String _clave(GaleriaEntity it) =>
      '${norm(it.descripcio)}|${norm(it.diseno)}';

  static bool _esDeLinea(GaleriaEntity it) =>
      it.gr == 1 && it.diseno.trim().isNotEmpty;

  FiltroFotoEntity? _iaPropia(GaleriaEntity it) =>
      _porFoto[it.pathima1.trim().toLowerCase()];

  /// Si la foto no tiene características valen las de otra foto del mismo
  /// modelo y diseño, solo en modelos de línea (cada pieza única es distinta).
  FiltroFotoEntity? _iaDe(GaleriaEntity it) {
    final propia = _iaPropia(it);
    if (propia != null || !_esDeLinea(it)) return propia;
    return _prestamo[_clave(it)];
  }

  void _prepararPrestamo(List<GaleriaEntity> items) {
    if (identical(items, _itemsPrestamo)) return;
    final mapa = <String, FiltroFotoEntity>{};
    for (final x in items) {
      if (!_esDeLinea(x)) continue;
      final e = _iaPropia(x);
      if (e != null) mapa.putIfAbsent(_clave(x), () => e);
    }
    _itemsPrestamo = items;
    _prestamo = mapa;
  }

  List<String> _coloresCat(GaleriaEntity it) =>
      _porDiseno[_clave(it)]?.colores ?? const [];

  // coloresDe y estilosDe cuentan con lo que se presta por diseño, que se
  // prepara en opciones() y aplicar().

  /// Colores que se ven en la foto más los del catálogo.
  Set<String> coloresDe(GaleriaEntity it) =>
      {...?_iaDe(it)?.colores, ..._coloresCat(it)};

  Set<String> estilosDe(GaleriaEntity it) => {...?_iaDe(it)?.estilos};

  /// Tamaños de las medidas que tiene en existencia.
  List<String> tamanosDe(GaleriaEntity it) =>
      _porDiseno[_clave(it)]?.tamanos ?? const [];

  /// 0 = es el color predominante, 1 = lo tiene, 2 = solo lo dice el catálogo.
  int _rangoColor(GaleriaEntity it, String color) {
    final e = _iaDe(it);
    if (e == null) {
      final cat = _coloresCat(it);
      return cat.isNotEmpty && cat.first == color ? 0 : 1;
    }
    final i = e.colores.indexOf(color);
    return i == 0 ? 0 : (i > 0 ? 1 : 2);
  }

  /// Opciones con su conteo sobre lo cargado. Colores: los más frecuentes.
  OpcionesFiltros opciones(List<GaleriaEntity> items) {
    _prepararPrestamo(items);
    final colores = <String, int>{},
        estilos = <String, int>{},
        tamanos = <String, int>{};
    for (final it in items) {
      for (final v in coloresDe(it)) {
        colores[v] = (colores[v] ?? 0) + 1;
      }
      for (final v in estilosDe(it)) {
        estilos[v] = (estilos[v] ?? 0) + 1;
      }
      for (final v in tamanosDe(it)) {
        tamanos[v] = (tamanos[v] ?? 0) + 1;
      }
    }
    final porCuenta = colores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    List<OpcionFiltro> enOrden(List<String> orden, Map<String, int> cuenta) => [
          for (final o in orden)
            if ((cuenta[o] ?? 0) > 0) OpcionFiltro(o, cuenta[o]!)
        ];
    return OpcionesFiltros(
      colores: [
        for (final e in porCuenta.take(maxColores)) OpcionFiltro(e.key, e.value)
      ],
      estilos: enOrden(ordenEstilos, estilos),
      tamanos: enOrden(ordenTamanos, tamanos),
    );
  }

  // ═══ Características escritas en el buscador ("lisos", "floral rojo") ═══

  static const _colores = [
    'BEIGE', 'CREMA', 'BLANCO', 'ARENA', 'NATURAL', 'GRIS', 'PLATA', 'OXFORD',
    'NEGRO', 'CAFE', 'CHOCOLATE', 'CAMEL', 'DORADO', 'AMARILLO', 'SHEDRON',
    'NARANJA', 'TERRACOTA', 'ROJO', 'VINO', 'ROSA', 'FIUSHA', 'MORADO', 'AZUL',
    'TURQUESA', 'AQUA', 'VERDE', //
  ];
  static final _frases = <(RegExp, String, String)>[
    for (final (re, k, v) in const [
      ('FORMAS? (?:IRREGULAR(?:ES)?|ORGANICAS?)', 'estilo', 'IRREGULAR'),
      ('FIBRAS? NATURAL(?:ES)?', 'estilo', 'FIBRA NATURAL'),
      ('CLASIC[OA]S? PERSAS?', 'estilo', 'CLASICO'),
      ('VINTAGE DESLAVADOS?', 'estilo', 'VINTAGE DESLAVADO'),
    ])
      (RegExp('(^| )$re(?= |\$)'), k, v)
  ];
  static final Map<String, (String, String)> _palabras = {
    for (final v in const [
      'MODERNO', 'CLASICO', 'GEOMETRICO', 'LISO', 'FLORAL', 'CENEFA',
      'IRREGULAR', 'ABSTRACTO', 'SHAGGY', 'TRIBAL', 'INFANTIL', //
    ])
      v: ('estilo', v),
    'VINTAGE': ('estilo', 'VINTAGE DESLAVADO'),
    'DESLAVADO': ('estilo', 'VINTAGE DESLAVADO'),
    for (final v in ordenTamanos) v: ('tamano', v),
    'PEQUENO': ('tamano', 'CHICO'),
    'CUADRADO': ('tamano', 'REDONDO'),
    for (final v in _colores) v: ('color', v),
  };
  static const _sinValor = {
    'DE', 'DEL', 'LA', 'EL', 'LOS', 'LAS', 'EN', 'CON', 'Y', 'PARA', 'COLOR',
    'COLORES', 'TONO', 'TONOS', 'ESTILO', 'ESTILOS', 'TAPETE', 'TAPETES', //
  };

  /// Plural y femenino: azules -> AZUL, lisas -> LISO, clásicas -> CLASICO.
  static (String, String)? _caracteristicaDe(String w) {
    for (final x in [
      w,
      w.replaceFirst(RegExp(r'S$'), ''),
      w.replaceFirst(RegExp(r'ES$'), '')
    ]) {
      for (final y in [x, x.replaceFirst(RegExp(r'A$'), 'O')]) {
        final c = _palabras[y];
        if (c != null) return c;
      }
    }
    return null;
  }

  /// "niza floral rojo" -> [texto NIZA, estilo FLORAL, color ROJO].
  static List<_Parte> _leer(String texto) {
    var t = norm(texto).replaceAll(RegExp(r'\s+'), ' ');
    final partes = <_Parte>[];
    for (final (re, k, v) in _frases) {
      if (re.hasMatch(t)) {
        partes.add(_Parte(null, (k, v)));
        t = t.replaceFirst(re, ' ').trim();
      }
    }
    for (final w in t.split(' ')) {
      if (w.isEmpty || _sinValor.contains(w)) continue;
      partes.add(_Parte(w, _caracteristicaDe(w)));
    }
    return partes;
  }

  /// Si lo escrito trae alguna característica (color, estilo o tamaño).
  static bool entiende(String texto) => _leer(texto).any((p) => p.busca != null);

  bool _tiene(GaleriaEntity it, (String, String) busca) => switch (busca.$1) {
        'color' => coloresDe(it).contains(busca.$2),
        'estilo' => estilosDe(it).contains(busca.$2),
        _ => tamanosDe(it).contains(busca.$2),
      };

  /// Lo escrito en el buscador sobre la lista completa, como en la galería
  /// web: primero lo que coincide por nombre, diseño, clave, composición u
  /// origen y luego lo que cumple
  /// las características. Solo colores o palabras sueltas cuentan como
  /// características únicamente si el nombre no encontró nada, para no cambiar
  /// las búsquedas de siempre ("AMBER CREMA", "AZUL").
  List<GaleriaEntity> _porTexto(List<GaleriaEntity> base, String texto) {
    final t = norm(texto);
    final sinEsp = t.replaceAll(' ', '');
    bool nombre(GaleriaEntity it) {
      final d = norm(it.descripcio), s = norm(it.diseno);
      return d.contains(t) ||
          s.contains(t) ||
          norm(it.producto).contains(t) ||
          norm(it.composicion).contains(t) ||
          norm(it.origen).contains(t) ||
          (sinEsp.length >= 3 &&
              (d + s).replaceAll(' ', '').contains(sinEsp));
    }

    final porNombre = base.where(nombre).toList();
    final partes = _leer(texto);
    final fuerte = partes.any((p) => p.busca != null && p.busca!.$1 != 'color');
    if (!partes.any((p) => p.busca != null) ||
        (!(fuerte && !RegExp(r'\d').hasMatch(t)) && porNombre.isNotEmpty)) {
      return porNombre;
    }
    final yaEsta = porNombre.toSet();
    final color = partes
        .where((p) => p.busca?.$1 == 'color')
        .map((p) => p.busca!.$2)
        .firstOrNull;
    final predominante = <GaleriaEntity>[], demas = <GaleriaEntity>[];
    for (final it in base) {
      if (yaEsta.contains(it)) continue;
      final letras = ' ${norm(it.descripcio)} ${norm(it.diseno)}'
          ' ${norm(it.composicion)} ${norm(it.origen)} ${norm(it.producto)}';
      final cumple = partes.every((p) =>
          (p.busca != null && _tiene(it, p.busca!)) ||
          (p.texto != null && letras.contains(' ${p.texto}')));
      if (!cumple) continue;
      (color != null && _rangoColor(it, color) == 0 ? predominante : demas)
          .add(it);
    }
    return [...porNombre, ...predominante, ...demas];
  }

  /// Los modelos que cumplen todo lo elegido. Con varios estilos deben tener
  /// todos. Al filtrar por color salen primero los que lo tienen de
  /// predominante. [texto] es lo escrito en el buscador cuando trae
  /// características.
  List<GaleriaEntity> aplicar(
    List<GaleriaEntity> items, {
    String color = '',
    String tamano = '',
    Set<String> estilos = const {},
    String texto = '',
  }) {
    _prepararPrestamo(items);
    if (texto.trim().isNotEmpty) {
      return _porTexto(
          aplicar(items, color: color, tamano: tamano, estilos: estilos),
          texto);
    }
    if (color.isEmpty && tamano.isEmpty && estilos.isEmpty) return items;
    final grupos = [<GaleriaEntity>[], <GaleriaEntity>[], <GaleriaEntity>[]];
    for (final it in items) {
      if (tamano.isNotEmpty && !tamanosDe(it).contains(tamano)) continue;
      if (estilos.isNotEmpty && !estilosDe(it).containsAll(estilos)) continue;
      if (color.isEmpty) {
        grupos[0].add(it);
      } else if (coloresDe(it).contains(color)) {
        grupos[_rangoColor(it, color)].add(it);
      }
    }
    return [...grupos[0], ...grupos[1], ...grupos[2]];
  }
}

/// Una palabra o frase de lo escrito: su texto y, si se entendió, qué
/// característica es (filtro, valor).
class _Parte {
  final String? texto;
  final (String, String)? busca;
  const _Parte(this.texto, this.busca);
}

class _Diseno {
  final List<String> colores;
  final List<String> tamanos;
  const _Diseno({required this.colores, required this.tamanos});
}
