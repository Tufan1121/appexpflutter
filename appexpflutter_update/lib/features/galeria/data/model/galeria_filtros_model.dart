import 'package:appexpflutter_update/features/galeria/domain/entities/galeria_filtros_entity.dart';

class GaleriaFiltrosModel extends GaleriaFiltrosEntity {
  const GaleriaFiltrosModel({required super.disenos, required super.fotos});

  /// disenos: [descripcio, diseno, 'medida|medida', 'color|color']
  /// fotos:   [foto, [colores], [estilos]]
  factory GaleriaFiltrosModel.fromJson(Map<String, dynamic> json) {
    List<String> partes(dynamic texto) => (texto ?? '')
        .toString()
        .split('|')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    List<String> lista(dynamic l) => l is List
        ? l.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
        : const [];

    final disenos = <FiltroDisenoEntity>[];
    for (final f in (json['disenos'] as List? ?? const [])) {
      if (f is! List || f.length < 4) continue;
      disenos.add(FiltroDisenoEntity(
        descripcio: (f[0] ?? '').toString(),
        diseno: (f[1] ?? '').toString(),
        medidas: partes(f[2]),
        colores: partes(f[3]),
      ));
    }
    final fotos = <FiltroFotoEntity>[];
    for (final f in (json['fotos'] as List? ?? const [])) {
      if (f is! List || f.length < 3) continue;
      fotos.add(FiltroFotoEntity(
        foto: (f[0] ?? '').toString(),
        colores: lista(f[1]),
        estilos: lista(f[2]),
      ));
    }
    return GaleriaFiltrosModel(disenos: disenos, fotos: fotos);
  }
}
