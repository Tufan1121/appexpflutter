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

  /// Los modelos que cumplen todo lo elegido. Con varios estilos deben tener
  /// todos. Al filtrar por color salen primero los que lo tienen de
  /// predominante.
  List<GaleriaEntity> aplicar(
    List<GaleriaEntity> items, {
    String color = '',
    String tamano = '',
    Set<String> estilos = const {},
  }) {
    if (color.isEmpty && tamano.isEmpty && estilos.isEmpty) return items;
    _prepararPrestamo(items);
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

class _Diseno {
  final List<String> colores;
  final List<String> tamanos;
  const _Diseno({required this.colores, required this.tamanos});
}
