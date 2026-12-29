import 'package:appexpflutter_update/features/galeria/presentation/blocs/filtros_galeria/indice_filtros.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:galeria/domain/usecase/galeria_usecases.dart';

class FiltrosGaleriaState extends Equatable {
  /// null mientras no llegan los datos (o si el servidor no los tiene):
  /// la galería sigue funcionando, solo sin filtros.
  final IndiceFiltros? indice;
  final String color;
  final String tamano;
  final Set<String> estilos;

  const FiltrosGaleriaState({
    this.indice,
    this.color = '',
    this.tamano = '',
    this.estilos = const {},
  });

  bool get hayFiltros =>
      color.isNotEmpty || tamano.isNotEmpty || estilos.isNotEmpty;

  int get cuantos =>
      (color.isEmpty ? 0 : 1) + (tamano.isEmpty ? 0 : 1) + estilos.length;

  FiltrosGaleriaState copyWith({
    IndiceFiltros? indice,
    String? color,
    String? tamano,
    Set<String>? estilos,
  }) =>
      FiltrosGaleriaState(
        indice: indice ?? this.indice,
        color: color ?? this.color,
        tamano: tamano ?? this.tamano,
        estilos: estilos ?? this.estilos,
      );

  @override
  List<Object?> get props => [indice, color, tamano, estilos];
}

class FiltrosGaleriaCubit extends Cubit<FiltrosGaleriaState> {
  final GaleriaUsecase galeriaUsecases;
  bool _cargando = false;

  FiltrosGaleriaCubit({required this.galeriaUsecases})
      : super(const FiltrosGaleriaState());

  /// Pide los datos una sola vez por sesión de la app.
  Future<void> cargar() async {
    if (state.indice != null || _cargando) return;
    _cargando = true;
    final result = await galeriaUsecases.getgalleryfiltros();
    _cargando = false;
    result.fold(
      (_) {}, // sin datos no hay filtros; la galería no se ve afectada
      (datos) => emit(state.copyWith(indice: IndiceFiltros(datos))),
    );
  }

  /// Elegir el que ya está puesto lo quita.
  void elegirColor(String v) =>
      emit(state.copyWith(color: v == state.color ? '' : v));

  void elegirTamano(String v) =>
      emit(state.copyWith(tamano: v == state.tamano ? '' : v));

  /// Se pueden elegir varios: Floral + Con cenefa trae los que tienen ambos.
  void alternarEstilo(String v) {
    final nuevos = {...state.estilos};
    if (!nuevos.remove(v)) nuevos.add(v);
    emit(state.copyWith(estilos: nuevos));
  }

  void quitarEstilos() => emit(state.copyWith(estilos: const {}));

  void limpiar() {
    if (state.hayFiltros) {
      emit(state.copyWith(color: '', tamano: '', estilos: const {}));
    }
  }
}
