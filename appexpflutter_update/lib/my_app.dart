import 'dart:async';
import 'package:api_client/api_client.dart';
import 'package:appexpflutter_update/features/auth/config/config_token.dart';
import 'package:appexpflutter_update/features/historial/presentation/blocs/sesion/sesion_bloc.dart';
import 'package:appexpflutter_update/features/reportes/presentation/bloc/reportes_bloc.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:appexpflutter_update/main.dart';
import 'package:appexpflutter_update/config/config.dart';
import 'package:appexpflutter_update/features/shared/services/version_gate.dart';
import 'package:appexpflutter_update/features/shared/widgets/force_update_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:appexpflutter_update/features/galeria/presentation/blocs/detalle_galeria/detalle_galeria_bloc.dart';
import 'package:appexpflutter_update/features/galeria/presentation/blocs/detalle_producto/detalle_producto_bloc.dart';
import 'package:appexpflutter_update/features/galeria/presentation/blocs/filtros_galeria/filtros_galeria_cubit.dart';
import 'package:appexpflutter_update/features/galeria/presentation/blocs/galeria/galeria_bloc.dart';
import 'package:appexpflutter_update/features/inventarios/presentation/cubits/medias/medidas_cubit.dart';
import 'package:appexpflutter_update/features/punto_venta/presentation/blocs/consulta/consulta_bloc.dart';
import 'package:appexpflutter_update/features/punto_venta/presentation/blocs/inventario_tienda/inventario_tienda_bloc.dart';
import 'package:appexpflutter_update/features/punto_venta/presentation/blocs/pedido/pedido_bloc.dart';
import 'package:appexpflutter_update/features/punto_venta/presentation/blocs/producto/productos_tienda_bloc.dart';
import 'package:appexpflutter_update/features/punto_venta/presentation/blocs/payment_info/payment_info_bloc.dart';
import 'package:appexpflutter_update/features/punto_venta/presentation/blocs/payment_info/payment_info_event.dart';
import 'package:appexpflutter_update/features/inventarios/presentation/blocs/busqueda_global/busqueda_global_bloc.dart';
import 'package:appexpflutter_update/features/inventarios/presentation/blocs/inventario_bodega/inventario_bodega_bloc.dart';
import 'package:appexpflutter_update/features/inventarios/presentation/blocs/inventario_expo/inventario_expo_bloc.dart';
import 'package:appexpflutter_update/features/ventas/presentation/blocs/cotiza_pedido/cotiza_pedido_bloc.dart';
import 'package:appexpflutter_update/features/ventas/presentation/blocs/inventario/inventario_bloc.dart';
import 'package:appexpflutter_update/features/ventas/presentation/blocs/pedido/pedido_bloc.dart';
import 'package:appexpflutter_update/features/ventas/presentation/blocs/session_pedido/sesion_pedido_bloc.dart';
import 'package:appexpflutter_update/features/ventas/presentation/blocs/cliente/cliente_bloc.dart';
import 'package:appexpflutter_update/features/ventas/presentation/blocs/producto/productos_bloc.dart';
import 'package:appexpflutter_update/features/precios/presentation/bloc/precios_bloc.dart';
import 'package:appexpflutter_update/features/auth/presentation/bloc/auth_bloc.dart';

import 'features/historial/presentation/blocs/historial/historial_bloc.dart';

/// Messenger global para mostrar avisos (p.ej. "sesión iniciada en otro
/// dispositivo") que deben sobrevivir a la navegación al login.
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  late final GoRouter _router;
  final storage = const FlutterSecureStorage();
  Timer? sessionTimer;
  final configToken = ConfigToken();

  // Agrega esta línea
  late final AuthBloc authBloc;

  StreamSubscription? sessionStream;
  late final Future<void> _initFuture;

  // Nivel de actualización decidido por el backend: none / soft / force.
  // `force` bloquea la app; `soft` muestra un banner descartable una vez.
  UpdateStatus _update = UpdateStatus.none;
  bool _softShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Inicializa el authBloc aquí
    authBloc = injector<AuthBloc>();
    _initFuture = _init();
  }

  Future<void> _init() async {
    // Chequeo de versión: decide si no hay nada, aviso suave o bloqueo.
    // Fail-open: si no se puede verificar devuelve `none` y no molesta.
    _update = await checkUpdate();

    final token = await storage.read(key: 'accessToken');

    // Inicializa el router con la ruta de inicio de sesión o la ruta principal.
    _router = GoRouter(
      initialLocation: token != null ? HomeRoute.path : LoginRoute.path,
      routes: $appRoutes,
    );

    // Maneja cualquier 401 de la API (token caducado/inválido): borra el token
    // y manda al login automáticamente. El login (/token) queda excluido en el
    // interceptor para no interferir con el mensaje de credenciales inválidas.
    DioClient.onUnauthorized = (message) {
      if (!mounted) return;
      _redirectToLogin(message: message);
    };

    // Inicia el Stream de verificación de sesión si el token existe
    if (token != null) {
      _startSessionStream();
    }
  }

  // Inicia un Stream que verifica cada minuto si han pasado más de 10 horas
  void _startSessionStream() {
    sessionStream =
        Stream.periodic(const Duration(minutes: 1)).listen((_) async {
      final hasExpired = await configToken.checkAndDeleteTokenIfNeeded();
      if (hasExpired) {
        _redirectToLogin();
      }
    });
  }

  // Redirige al usuario a la pantalla de inicio de sesión, mostrando el motivo
  // (p.ej. "Sesión iniciada en otro dispositivo") en un aviso sobre el login.
  void _redirectToLogin({String? message}) {
    sessionStream?.cancel(); // Cancela el stream al cerrar sesión
    authBloc.add(const LogoutEvent());
    _router.go(LoginRoute.path);
    final aviso = (message != null && message.trim().isNotEmpty)
        ? message
        : 'Tu sesión finalizó. Inicia sesión de nuevo.';
    rootScaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(aviso),
        duration: const Duration(seconds: 4),
      ));
  }

  // Aviso suave "hay versión nueva": banner descartable, no bloqueante.
  // Aparece una sola vez por arranque; el usuario puede posponerlo.
  void _mostrarAvisoActualizacion() {
    final messenger = rootScaffoldMessengerKey.currentState;
    if (messenger == null) return;
    final ver =
        _update.latestVersion.isNotEmpty ? ' (${_update.latestVersion})' : '';
    messenger.showMaterialBanner(
      MaterialBanner(
        leading: const Icon(Icons.system_update),
        content: Text('Hay una versión nueva disponible$ver.'),
        actions: [
          TextButton(
            onPressed: () {
              messenger.hideCurrentMaterialBanner();
              _abrirUrlActualizacion(_update.updateUrl);
            },
            child: const Text('Actualizar'),
          ),
          TextButton(
            onPressed: messenger.hideCurrentMaterialBanner,
            child: const Text('Ahora no'),
          ),
        ],
      ),
    );
  }

  Future<void> _abrirUrlActualizacion(String url) async {
    final u = url.trim();
    if (u.isEmpty) return;
    final uri = Uri.tryParse(u);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  // Detener el Stream al salir de la app o al pausar
  @override
  void dispose() {
    DioClient.onUnauthorized = null; // Evita referencias colgantes al State
    sessionStream?.cancel(); // Cancela el stream si se destruye el widget
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Detecta cuando la app pasa a primer o segundo plano y reinicia el stream
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && sessionStream == null) {
      _startSessionStream();
    } else if (state == AppLifecycleState.paused) {
      sessionStream?.cancel();
      sessionStream = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(create: (_) => authBloc),
        // BlocProvider<AuthBloc>(create: (_) => injector<AuthBloc>()),
        BlocProvider<PreciosBloc>(create: (_) => injector<PreciosBloc>()),
        BlocProvider<ProductosBloc>(create: (_) => injector<ProductosBloc>()),
        BlocProvider<ClienteBloc>(create: (_) => injector<ClienteBloc>()),
        BlocProvider<PedidoBloc>(create: (_) => injector<PedidoBloc>()),
        BlocProvider<ReportesBloc>(create: (_) => injector<ReportesBloc>()),
        BlocProvider<DetalleSesionBloc>(
            create: (_) => injector<DetalleSesionBloc>()),
        BlocProvider<PedidoVentaBloc>(
            create: (_) => injector<PedidoVentaBloc>()),
        BlocProvider<SesionPedidoBloc>(
            create: (_) => injector<SesionPedidoBloc>()),
        BlocProvider<CotizaPedidoBloc>(
            create: (_) => injector<CotizaPedidoBloc>()),
        BlocProvider<HistorialBloc>(create: (_) => injector<HistorialBloc>()),
        BlocProvider<InventarioBloc>(create: (_) => injector<InventarioBloc>()),
        BlocProvider<InventarioTiendaBloc>(
            create: (_) => injector<InventarioTiendaBloc>()),
        BlocProvider<InventarioBodegaBloc>(
            create: (_) => injector<InventarioBodegaBloc>()),
        BlocProvider<InventarioExpoBloc>(
            create: (_) => injector<InventarioExpoBloc>()),
        BlocProvider<ProductosTiendaBloc>(
            create: (_) => injector<ProductosTiendaBloc>()),
        BlocProvider<BusquedaGlobalBloc>(
            create: (_) => injector<BusquedaGlobalBloc>()),
        BlocProvider<GaleriaBloc>(create: (_) => injector<GaleriaBloc>()),
        BlocProvider<FiltrosGaleriaCubit>(
            create: (_) => injector<FiltrosGaleriaCubit>()),
        BlocProvider<DetalleGaleriaBloc>(
            create: (_) => injector<DetalleGaleriaBloc>()),
        BlocProvider<DetalleProductoBloc>(
            create: (_) => injector<DetalleProductoBloc>()),

        BlocProvider<MedidasCubit>(create: (_) => injector<MedidasCubit>()),
        BlocProvider<ConsultaBloc>(create: (_) => injector<ConsultaBloc>()),
        BlocProvider<PaymentInfoBloc>(create: (_) => injector<PaymentInfoBloc>()..add(LoadPaymentInfoEvent())),
      ],
      child: FutureBuilder(
        future: _initFuture,
        builder: (context, state) {
          if (state.connectionState == ConnectionState.waiting) {
            return Container();
          }
          // Actualización obligatoria: bloquea la app con la pantalla "Actualiza".
          if (_update.kind == UpdateKind.force) {
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              title: 'Tufan',
              theme: AppTheme().getTheme(),
              home: ForceUpdateScreen(info: _update),
            );
          }
          // Aviso suave: banner descartable, una sola vez, sobre la app normal.
          if (_update.kind == UpdateKind.soft && !_softShown) {
            _softShown = true;
            WidgetsBinding.instance
                .addPostFrameCallback((_) => _mostrarAvisoActualizacion());
          }
          return MaterialApp.router(
            debugShowCheckedModeBanner: false,
            title: 'Tufan',
            theme: AppTheme().getTheme(),
            scaffoldMessengerKey: rootScaffoldMessengerKey,
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
