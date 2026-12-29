import 'package:equatable/equatable.dart';

class GaleriaEntity extends Equatable {
  final String descripcio;
  final String diseno;
  final String pathima1;
  final String pathima2;
  // Composición (compo1 + compo2) y país de origen de gproducto; vacíos si
  // el backend no los manda.
  final String composicion;
  final String origen;

  /// Clave del producto, para buscarla en la galería.
  final String producto;

  /// 1 = modelo de línea: sus fotos comparten características por diseño.
  final int gr;

  const GaleriaEntity({
    required this.descripcio,
    this.diseno = '',
    required this.pathima1,
    required this.pathima2,
    this.composicion = '',
    this.origen = '',
    this.producto = '',
    this.gr = 0,
  });

  @override
  List<Object?> get props => [
        descripcio,
        diseno,
        pathima1,
        pathima2,
        composicion,
        origen,
        producto,
        gr
      ];
}
