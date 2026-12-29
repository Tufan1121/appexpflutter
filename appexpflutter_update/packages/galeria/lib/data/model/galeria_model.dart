import 'package:galeria/domain/entities/galeria_entity.dart';

class GaleriaModel extends GaleriaEntity {
  const GaleriaModel({
    required super.descripcio,
    super.diseno,
    required super.pathima1,
    required super.pathima2,
    super.composicion,
    super.origen,
    super.producto,
    super.gr,
  });

  factory GaleriaModel.fromJson(Map<String, dynamic> json) {
    return GaleriaModel(
      descripcio: json['descripcio'],
      diseno: (json['diseno'] ?? '').toString(),
      pathima1: json['pathima1'],
      pathima2: json['pathima2'],
      composicion: (json['composicion'] ?? '').toString().trim(),
      origen: (json['origen'] ?? '').toString().trim(),
      producto: (json['producto'] ?? '').toString().trim(),
      gr: num.tryParse('${json['gr'] ?? ''}')?.toInt() ?? 0,
    );
  }

  GaleriaEntity toEntity() => GaleriaEntity(
        descripcio: descripcio,
        diseno: diseno,
        pathima1: pathima1,
        pathima2: pathima2,
        composicion: composicion,
        origen: origen,
        producto: producto,
        gr: gr,
      );
}
