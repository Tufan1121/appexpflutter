import 'package:appexpflutter_update/config/theme/app_theme.dart';
import 'package:appexpflutter_update/features/galeria/presentation/blocs/detalle_galeria/detalle_galeria_bloc.dart';
import 'package:appexpflutter_update/features/galeria/presentation/blocs/filtros_galeria/filtros_galeria_cubit.dart';
import 'package:appexpflutter_update/features/galeria/presentation/blocs/filtros_galeria/indice_filtros.dart';
import 'package:appexpflutter_update/features/galeria/presentation/blocs/galeria/galeria_bloc.dart';
import 'package:appexpflutter_update/features/galeria/presentation/screens/galeria_detail_screen.dart';
import 'package:appexpflutter_update/features/galeria/presentation/screens/widgets/filtros_galeria_bar.dart';
import 'package:appexpflutter_update/features/galeria/presentation/screens/widgets/search_gallery.dart';
import 'package:appexpflutter_update/features/shared/widgets/custom_appbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:galeria/domain/entities/galeria_entity.dart';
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
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Theme.of(context).colorScheme.primary.withValues(alpha: 0.7),
                      Theme.of(context).scaffoldBackgroundColor,
                    ],
                    stops: const [0.0, 0.4, 0.7],
                  ),
                ),
              ),
              Column(
                children: [
                  PreferredSize(
                    preferredSize: const Size.fromHeight(40.0),
                    child: PreferredSize(
                      preferredSize: const Size.fromHeight(40.0),
                      child: CustomAppBar(
                        backgroundColor: Colors.transparent,
                        color: Colors.white,
                        onPressed: () {
                          context.read<GaleriaBloc>().add(ResetGaleriaEvent());
                          Navigator.pop(context);
                        },
                        title: 'GALERÍA',
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  const SearchGallery(),
                  const SizedBox(height: 10),
                  BlocBuilder<GaleriaBloc, GaleriaState>(
                    builder: (context, state) {
                      final galeriaBloc = context.read<GaleriaBloc>();

                      if (state is GaleriaLoading && _page == 1) {
                        return Column(
                          children: [
                            const SizedBox(height: 250),
                            Center(
                              child: CircularProgressIndicator(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ],
                        );
                      }
                      if (state is GaleriaError) {
                        return Center(
                          child: Text(state.message),
                        );
                      }
                      if (state is GaleriaLoaded &&
                          galeriaBloc.isSearching &&
                          state.galeria.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.only(top: 120),
                          child: Text(
                            'Sin resultados',
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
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

                        // En horizontal mostramos 5 columnas para aprovechar
                        // el ancho; en vertical 2 (default original). La
                        // relación 0.7 sirve bien para 2 columnas (cards más
                        // altas); con 5 columnas usamos 0.85 para que no
                        // queden demasiado altas.
                        final isLandscape =
                            MediaQuery.of(context).orientation ==
                                Orientation.landscape;
                        final crossAxisCount = isLandscape ? 5 : 2;
                        final aspectRatio = isLandscape ? 0.85 : 0.7;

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
                                              ),
                                            ),
                                          )
                                        : GridView.builder(
                            controller: _scrollController,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: aspectRatio,
                            ),
                            padding: const EdgeInsets.all(10.0),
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
                                  child: CircularProgressIndicator(),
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
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 10.0),
                                  elevation: 4.0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15.0),
                                  ),
                                  child: Column(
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
                                              width: 60,
                                              height: 60,
                                              fit: BoxFit.contain,
                                            );
                                          },
                                          fadeInDuration:
                                              const Duration(milliseconds: 300),
                                          fit: BoxFit.contain,
                                          image: NetworkImage(
                                            'https://tapetestufan.mx:446/imagen/_web/${Uri.encodeFull(galeria.pathima1)}',
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(8.0),
                                        child: Column(
                                          children: [
                                            Text(
                                              galeria.descripcio,
                                              textAlign: TextAlign.center,
                                              style: GoogleFonts.montserrat(
                                                fontWeight: FontWeight.bold,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary,
                                              ),
                                            ),
                                            // Origen · composición, igual que la galería web
                                            if (galeria.origen.isNotEmpty ||
                                                galeria.composicion.isNotEmpty)
                                              Padding(
                                                padding:
                                                    const EdgeInsets.only(top: 2),
                                                child: Text(
                                                  [
                                                    galeria.origen,
                                                    galeria.composicion
                                                  ]
                                                      .where((t) => t.isNotEmpty)
                                                      .join(' · '),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                    fontSize: 10,
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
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
