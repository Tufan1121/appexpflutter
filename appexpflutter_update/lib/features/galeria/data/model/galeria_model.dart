import 'package:appexpflutter_update/config/mappers/entity_convertable.dart';
import 'package:appexpflutter_update/features/galeria/domain/entities/galeria_entity.dart';

class GaleriaModel extends GaleriaEntity
    with EntityConvertible<GaleriaModel, GaleriaEntity> {
  const GaleriaModel({
    required super.descripcio,
    super.diseno,
    required super.pathima1,
    required super.pathima2,
    super.gr,
  });

  factory GaleriaModel.fromJson(Map<String, dynamic> json) {
    return GaleriaModel(
      descripcio: json['descripcio'],
      diseno: (json['diseno'] ?? '').toString(),
      pathima1: json['pathima1'],
      pathima2: json['pathima2'],
      gr: num.tryParse('${json['gr'] ?? ''}')?.toInt() ?? 0,
    );
  }

  @override
  GaleriaEntity toEntity() => GaleriaEntity(
        descripcio: descripcio,
        diseno: diseno,
        pathima1: pathima1,
        pathima2: pathima2,
        gr: gr,
      );
}
