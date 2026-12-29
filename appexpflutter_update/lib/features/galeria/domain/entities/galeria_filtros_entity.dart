/// Datos para los filtros Color, Estilo y Tamaño de la galería
/// (lo que regresa /getgalleryfiltros).
class GaleriaFiltrosEntity {
  final List<FiltroDisenoEntity> disenos;
  final List<FiltroFotoEntity> fotos;

  const GaleriaFiltrosEntity({required this.disenos, required this.fotos});
}

/// Por modelo + diseño: medidas con existencia y colores del catálogo.
class FiltroDisenoEntity {
  final String descripcio;
  final String diseno;
  final List<String> medidas;
  final List<String> colores;

  const FiltroDisenoEntity({
    required this.descripcio,
    required this.diseno,
    required this.medidas,
    required this.colores,
  });
}

/// Por foto: lo que la IA vio (o una persona corrigió). El primer color es
/// el predominante.
class FiltroFotoEntity {
  final String foto;
  final List<String> colores;
  final List<String> estilos;

  const FiltroFotoEntity({
    required this.foto,
    required this.colores,
    required this.estilos,
  });
}
