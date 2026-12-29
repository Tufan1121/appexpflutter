import 'package:appexpflutter_update/config/theme/app_theme.dart';
import 'package:appexpflutter_update/features/galeria/presentation/blocs/detalle_galeria/detalle_galeria_bloc.dart';
import 'package:appexpflutter_update/features/galeria/presentation/blocs/filtros_galeria/filtros_galeria_cubit.dart';
import 'package:appexpflutter_update/features/galeria/presentation/blocs/filtros_galeria/indice_filtros.dart';
import 'package:appexpflutter_update/features/galeria/presentation/blocs/galeria/galeria_bloc.dart';
import 'package:appexpflutter_update/features/galeria/presentation/screens/galeria_detail_screen.dart';
import 'package:appexpflutter_update/features/galeria/presentation/screens/widgets/filtros_galeria_bar.dart';
import 'package:appexpflutter_update/features/galeria/presentation/screens/widgets/search_gallery.dart';
import 'package:appexpflutter_update/features/shared/widgets/background_painter.dart';
import 'package:appexpflutter_update/features/shared/widgets/loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:appexpflutter_update/features/galeria/domain/entities/galeria_entity.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GaleriaScreen extends StatefulWidget {
  const GaleriaScreen({super.key});

  @override
  State<GaleriaScreen> createState() => _GaleriaScreenState();
}

class _GaleriaScreenState extends State<GaleriaScreen> {
  final ScrollController _scrollController = ScrollController();
  int _page = 1; // Página o límite inicial
  bool _isLoadingMore = false; // Control del indicador de carga adicional
  bool _hasMoreData = true; // Indica si hay más datos por cargar

  // Resultado de los filtros: solo se recalcula si cambia la lista o lo elegido
  List<GaleriaEntity>? _filtradoDe;
  FiltrosGaleriaState? _filtradoCon;
  List<GaleriaEntity> _filtrado = const [];
  OpcionesFiltros _opciones = const OpcionesFiltros();

  List<GaleriaEntity> _aplicarFiltros(
      List<GaleriaEntity> galeria, FiltrosGaleriaState filtros) {
    if (identical(galeria, _filtradoDe) && filtros == _filtradoCon) {
      return _filtrado;
    }
    final indice = filtros.indice;
    _opciones =
        indice == null ? const OpcionesFiltros() : indice.opciones(galeria);
    _filtrado = indice == null
        ? galeria
        : indice.aplicar(galeria,
            color: filtros.color,
            tamano: filtros.tamano,
            estilos: filtros.estilos,
            texto: filtros.texto);
    _filtradoDe = galeria;
    _filtradoCon = filtros;
    return _filtrado;
  }

  @override
  void initState() {
    super.initState();
    // Filtros Color, Estilo y Tamaño: se entra sin ninguno puesto
    context.read<FiltrosGaleriaCubit>()
      ..reiniciar()
      ..cargar();
    // Carga inicial de datos
    _fetchData();

    // Listener para detectar el final del scroll
    _scrollController.addListener(() {
      final galeriaBloc = context.read<GaleriaBloc>();

      // Desactivar scroll infinito si hay una búsqueda activa
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent &&
          !_isLoadingMore &&
          _hasMoreData &&
          !galeriaBloc.isSearching &&
          !context.read<FiltrosGaleriaCubit>().state.filtrando) {
        _fetchData();
      }
    });
  }

  void _fetchData() {
    setState(() {
      _isLoadingMore = true;
    });

    // Llama al Bloc para obtener los datos de la siguiente página
    context.read<GaleriaBloc>().add(GetGaleriaEvent(regg: _page));
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvoked: (didPop) async {
        context.read<GaleriaBloc>().add(ResetGaleriaEvent());
      },
      child: Scaffold(
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(40.0),
            child: AppBar(
              leading: IconButton(
                onPressed: () {
                  Navigator.pop(context);
                  context.read<GaleriaBloc>().add(ResetGaleriaEvent());
                },
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              iconTheme: const IconThemeData(color: Colors.white),
              backgroundColor: Colores.secondaryColor.withOpacity(0.78),
              title: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Text(
                  'GALERIA',
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.bold,
                    color: Colores.scaffoldBackgroundColor,
                    shadows: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 6,
                        offset: Offset(2.0, 5.0),
                      )
                    ],
                  ),
                ),
              ),
            ),
          ),
          body: Stack(
            children: [
              CustomPaint(
                size: Size(MediaQuery.of(context).size.width,
                    MediaQuery.of(context).size.height),
                painter: BackgroundPainter(),
              ),
              Column(
                children: [
                  const SizedBox(height: 5),
                  const SearchGallery(),
                  const SizedBox(height: 10),
                  BlocBuilder<GaleriaBloc, GaleriaState>(
                    builder: (context, state) {
                      final galeriaBloc = context.read<GaleriaBloc>();

                      if (state is GaleriaLoading && _page == 1) {
                        return const Column(
                          children: [
                            SizedBox(height: 250),
                            Center(
                              child: LoadingIndicator(),
                            ),
                          ],
                        );
                      }
                      if (state is GaleriaError) {
                        return Center(
                          child: Text(state.message),
                        );
                      }
                      if (state is GaleriaLoaded) {
                        // Incrementar la página y desactivar la carga si no es búsqueda
                        if (!galeriaBloc.isSearching) {
                          _page++;
                          _isLoadingMore = false;

                          // Controlar si no hay más datos que cargar
                          if (state.galeria.isEmpty) {
                            _hasMoreData = false;
                          }
                        }

                        return Expanded(
                          child: BlocConsumer<FiltrosGaleriaCubit,
                              FiltrosGaleriaState>(
                            // Al cambiar lo elegido, la lista vuelve arriba
                            listenWhen: (a, b) =>
                                a.color != b.color ||
                                a.tamano != b.tamano ||
                                a.estilos != b.estilos ||
                                a.texto != b.texto,
                            listener: (context, _) {
                              if (_scrollController.hasClients) {
                                _scrollController.jumpTo(0);
                              }
                            },
                            builder: (context, filtros) {
                              final visibles =
                                  _aplicarFiltros(state.galeria, filtros);
                              return Column(
                                children: [
                                  FiltrosGaleriaBar(
                                    filtros: filtros,
                                    opciones: _opciones,
                                    resultados: visibles.length,
                                  ),
                                  Expanded(
                                    child: visibles.isEmpty &&
                                            (filtros.filtrando ||
                                                galeriaBloc.isSearching)
                                        ? Center(
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.all(24.0),
                                              child: Text(
                                                filtros.hayFiltros
                                                    ? 'Ningún modelo cumple con estos filtros.'
                                                    : 'No se encontraron resultados.',
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(color: Colors.white),
                                              ),
                                            ),
                                          )
                                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final w = constraints.maxWidth;
                              // 5 cols ≥1500 px, 4 ≥1200, 3 ≥800, 2 < 800
                              // (phone). En desktop ancho hago las cards menos
                              // alargadas (aspect ~0.7) para que no queden
                              // delgadas como tira; en phone mantengo 0.58.
                              final crossAxisCount = w >= 1500
                                  ? 5
                                  : w >= 1200
                                      ? 4
                                      : w >= 800
                                          ? 3
                                          : 2;
                              final childAspectRatio =
                                  crossAxisCount >= 3 ? 0.7 : 0.58;
                              final maxGridWidth = crossAxisCount >= 4
                                  ? 1600.0
                                  : crossAxisCount == 3
                                      ? 1100.0
                                      : double.infinity;
                              return Center(
                                child: ConstrainedBox(
                                  constraints:
                                      BoxConstraints(maxWidth: maxGridWidth),
                                  child: GridView.builder(
                            controller: _scrollController,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                              childAspectRatio: childAspectRatio,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
                            itemCount: visibles.length +
                                (_isLoadingMore && !galeriaBloc.isSearching
                                    ? 1
                                    : 0), // Mostrar indicador de carga si es necesario
                            itemBuilder: (context, index) {
                              if (index == visibles.length &&
                                  _isLoadingMore &&
                                  !galeriaBloc.isSearching) {
                                // Mostrar CircularProgressIndicator al final si está cargando más datos
                                return const Center(
                                  child: LoadingIndicator(),
                                );
                              }

                              final galeria = visibles[index];
                              return GestureDetector(
                                onTap: () async {
                                  final user =
                                      await SharedPreferences.getInstance();
                                  if (context.mounted) {
                                    context.read<DetalleGaleriaBloc>().add(
                                        GetProductEvent(
                                            descripcion: galeria.descripcio));
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            GaleriaDetailScreen(
                                          userName:
                                              user.getString('username') ?? '',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: Card(
                                  clipBehavior: Clip.antiAlias,
                                  margin: EdgeInsets.zero,
                                  elevation: 4.0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.0),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        child: FadeInImage(
                                          placeholder: const AssetImage(
                                              'assets/loaders/loading.gif'),
                                          width: double.infinity,
                                          imageErrorBuilder:
                                              (context, error, stackTrace) {
                                            return Image.asset(
                                              'assets/images/no-image.jpg',
                                              fit: BoxFit.contain,
                                            );
                                          },
                                          fadeInDuration:
                                              const Duration(milliseconds: 300),
                                          fit: BoxFit.contain,
                                          image: NetworkImage(
                                            'https://tapetestufan.mx/imagen/_web/${Uri.encodeFull(galeria.pathima1)}',
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8.0,
                                          vertical: 10.0,
                                        ),
                                        child: Text(
                                          galeria.descripcio,
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.start,
                                          style: GoogleFonts.montserrat(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                            height: 1.2,
                                            color: Colores.secondaryColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                                ),
                              );
                            },
                          ),
                                  ),
                                ],
                              );
                            },
                          ),
                        );
                      }
                      return const SizedBox();
                    },
                  ),
                ],
              ),
            ],
          )),
    );
  }
}
