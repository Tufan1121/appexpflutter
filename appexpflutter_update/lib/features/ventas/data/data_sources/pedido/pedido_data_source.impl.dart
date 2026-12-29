import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:api_client/exceptions/custom_exceptions/not_found_expection.dart';
import 'package:appexpflutter_update/features/ventas/data/data_sources/pedido/pedido_data_source.dart';
import 'package:appexpflutter_update/features/ventas/data/models/cotiza_model.dart';
import 'package:appexpflutter_update/features/ventas/data/models/pedido_model.dart';
import 'package:appexpflutter_update/features/ventas/data/models/sesion_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PedidoDataSourceImpl implements PedidoDataSource {
  final DioClient _dioClient;
  final FlutterSecureStorage storage = const FlutterSecureStorage();

  PedidoDataSourceImpl({required DioClient dioClient}) : _dioClient = dioClient;

  /// Si la base rechaza una partida el servidor contesta 200 con
  /// `{"error": ...}`. Sin revisarlo la partida se daba por guardada y el
  /// pedido quedaba incompleto sin aviso.
  void _revisarPartida(dynamic respuesta, Map<String, dynamic> detalle) {
    if (respuesta is Map && respuesta['error'] != null) {
      throw NotFoundException(
          'No se pudo guardar la partida ${detalle['clave']}. Intenta de nuevo.');
    }
  }

  @override
  Future<String> addDetallePedido(List<Map<String, dynamic>> data) async {
    final token = await storage.read(key: 'accessToken');
    try {
      for (var detalle in data) {
        final result = await _dioClient.post(
          '/insertDetallePedido',
          queryParameters: detalle,
          options: Options(
            headers: {
              'Authorization': 'Bearer $token',
            },
          ),
        );
        _revisarPartida(result.data, detalle);
      }
      return 'Detalles del pedido agregados con éxito';
    } catch (_) {
      rethrow;
    }
  }

  @override
  Future<String> addIdPedido(int idPedido) async {
    final token = await storage.read(key: 'accessToken');
    try {
      final result = await _dioClient.post(
        '/rtoPedido',
        queryParameters: {'id_pedido': idPedido},
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );
      return result.data['success'] as String;
    } catch (_) {
      rethrow;
    }
  }

  /// Manda el PDF del pedido al cliente por WhatsApp desde el número de expo
  /// (plantilla de Meta, backend /enviarPedidoWhatsapp). Si [telefono] viene
  /// vacío el backend usa el del cliente del pedido con su clave de país; si
  /// viene (capturado al enviar) se manda con [ladaPais] y, con [guardar], se
  /// queda en el cliente. Lanza [TelefonoClienteException] si el cliente no
  /// tiene número o es inválido, y Exception con el `detail` en otros errores.
  /// Con [cotizacion] usa /enviarCotizacionWhatsapp (mismas reglas, otra
  /// plantilla) y [pedidos] es el folio de la cotización.
  @override
  Future<String> enviarPedidoWhatsapp(
      {required String pedidos,
      int? idExpo,
      String telefono = '',
      String ladaPais = '',
      bool guardar = false,
      bool cotizacion = false}) async {
    final token = await storage.read(key: 'accessToken');
    try {
      final result = await _dioClient.post(
        cotizacion ? '/enviarCotizacionWhatsapp' : '/enviarPedidoWhatsapp',
        queryParameters: {
          'pedidos': pedidos,
          if (idExpo != null) 'id_expo': idExpo,
          if (telefono.trim().isNotEmpty) 'telefono': telefono.trim(),
          if (ladaPais.trim().isNotEmpty) 'lada_pais': ladaPais.trim(),
          if (guardar) 'guardar': 1,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
          // Síncrono: puede generar el PDF y esperar la respuesta de Meta.
          receiveTimeout: const Duration(seconds: 45),
        ),
      );
      // Solo los últimos 4 dígitos: el vendedor no necesita ver el número
      final tel = (result.data['telefono'] ?? '').toString();
      final fin = tel.length > 4 ? tel.substring(tel.length - 4) : tel;
      return 'WhatsApp enviado al cliente (…$fin)';
    } on DioException catch (e) {
      final data = e.response?.data;
      final detail = data is Map ? data['detail'] : null;
      if (e.response?.statusCode == 400 &&
          detail is String &&
          detail.startsWith('Telefono')) {
        throw TelefonoClienteException(detail);
      }
      throw Exception(detail is String ? detail : 'No se pudo enviar el WhatsApp');
    }
  }

  /// Manda el ticket de punto de venta por WhatsApp desde el número central
  /// (backend /enviarTicketWhatsapp). Mismas reglas que [enviarPedidoWhatsapp].
  @override
  Future<String> enviarTicketWhatsapp(
      {required String documen,
      String telefono = '',
      String ladaPais = '',
      bool guardar = false}) async {
    final token = await storage.read(key: 'accessToken');
    try {
      await _dioClient.post(
        '/enviarTicketWhatsapp',
        queryParameters: {
          'documen': documen,
          if (telefono.trim().isNotEmpty) 'telefono': telefono.trim(),
          if (ladaPais.trim().isNotEmpty) 'lada_pais': ladaPais.trim(),
          if (guardar) 'guardar': 1,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
          receiveTimeout: const Duration(seconds: 45),
        ),
      );
      return 'WhatsApp enviado';
    } on DioException catch (e) {
      final data = e.response?.data;
      final detail = data is Map ? data['detail'] : null;
      if (e.response?.statusCode == 400 &&
          detail is String &&
          detail.startsWith('Telefono')) {
        throw TelefonoClienteException(detail);
      }
      throw Exception(detail is String ? detail : 'No se pudo enviar el WhatsApp');
    }
  }

  /// Manda el PDF del pedido (o de la cotización, con [cotizacion]) por correo
  /// con el PDF adjunto (backend /enviarPedidoCorreo, que lo pide a _authapi).
  /// Sin [correo] se usa el del cliente; con [guardar] el capturado se queda
  /// en el cliente. Lanza [CorreoClienteException] si falta o es inválido.
  @override
  Future<String> enviarDocumentoCorreo(
      {required String pedidos,
      int? idExpo,
      String correo = '',
      bool guardar = false,
      bool cotizacion = false}) async {
    final token = await storage.read(key: 'accessToken');
    try {
      await _dioClient.post(
        cotizacion ? '/enviarCotizacionCorreo' : '/enviarPedidoCorreo',
        queryParameters: {
          'pedidos': pedidos,
          if (idExpo != null) 'id_expo': idExpo,
          if (correo.trim().isNotEmpty) 'correo': correo.trim(),
          if (guardar) 'guardar': 1,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
          // Puede generar el PDF antes de pedir el correo
          receiveTimeout: const Duration(seconds: 45),
        ),
      );
      return 'Correo enviado';
    } on DioException catch (e) {
      final data = e.response?.data;
      final detail = data is Map ? data['detail'] : null;
      if (e.response?.statusCode == 400 &&
          detail is String &&
          detail.startsWith('Correo')) {
        throw CorreoClienteException(detail);
      }
      throw Exception(detail is String ? detail : 'No se pudo enviar el correo');
    }
  }

  @override
  Future<PedidoModel> addPedido(Map<String, dynamic> data) async {
    final token = await storage.read(key: 'accessToken');
    try {
      // Construir query string manualmente para garantizar que todos los params lleguen
      final queryString = data.entries
          .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value.toString())}')
          .join('&');
      print('>>> PEDIDO URL: /insertPedido?$queryString');
      final result = await _dioClient.post(
        '/insertPedido?$queryString',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );
      final pedido = PedidoModel.fromJson(result.data);
      return pedido;
    } catch (_) {
      rethrow;
    }
  }

  @override
  Future<String> addSesionDetallePedido(List<Map<String, dynamic>> data) async {
    final token = await storage.read(key: 'accessToken');
    try {
      for (var detalle in data) {
        final result = await _dioClient.post(
          '/insertDetalleSesion',
          queryParameters: detalle,
          options: Options(
            headers: {
              'Authorization': 'Bearer $token',
            },
          ),
        );
        _revisarPartida(result.data, detalle);
      }
      return 'La sesión de pedido fue agregada con éxito';
    } catch (_) {
      rethrow;
    }
  }

  @override
  Future<SesionModel> addSesionPedido(Map<String, dynamic> data) async {
    final token = await storage.read(key: 'accessToken');
    try {
      final result = await _dioClient.post(
        '/insertSesion',
        queryParameters: data,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (result.data == null || result.data is! Map<String, dynamic>) {
        throw NotFoundException('Respuesta inválida del servidor');
      }

      final responseData = result.data as Map<String, dynamic>;

      if (responseData.containsKey('error')) {
        throw NotFoundException(
            'Error en la respuesta del servidor: ${responseData['error']}');
      }

      final pedido = SesionModel.fromJson(responseData);
      return pedido;
    } catch (e) {
      if (e is DioException) {
        // Manejo específico de errores de Dio
        if (e.response != null && e.response!.statusCode == 200) {
          final responseData = json.decode(e.response!.data);
          if (responseData['error'] != null) {
            throw NotFoundException(
                'Error en la respuesta del servidor: ${responseData['error']}');
          }
        }
      }
      rethrow;
    }
  }

  @override
  Future<String> addCotizaDetallePedido(List<Map<String, dynamic>> data) async {
    final token = await storage.read(key: 'accessToken');
    try {
      for (var detalle in data) {
        final result = await _dioClient.post(
          '/insertDetalleCotiza',
          queryParameters: detalle,
          options: Options(
            headers: {
              'Authorization': 'Bearer $token',
            },
          ),
        );
        _revisarPartida(result.data, detalle);
      }
      return 'La cotización de pedido fue agregada con éxito';
    } catch (_) {
      rethrow;
    }
  }

  @override
  Future<CotizaModel> addCotizaPedido(Map<String, dynamic> data) async {
    final token = await storage.read(key: 'accessToken');
    try {
      // Construir query string manualmente para garantizar que todos los params lleguen
      final queryString = data.entries
          .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value.toString())}')
          .join('&');
      print('>>> COTIZA URL: /insertCotiza?$queryString');
      final result = await _dioClient.post(
        '/insertCotiza?$queryString',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );
      final pedido = CotizaModel.fromJson(result.data);
      return pedido;
    } catch (_) {
      rethrow;
    }
  }

  @override
  Future<String> addIdCotizaPedido(int idCotiza) async {
    final token = await storage.read(key: 'accessToken');
    try {
      final result = await _dioClient.post(
        '/rtoCotiza',
        queryParameters: {'id_cotiza': idCotiza},
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );
      return result.data['success'] as String;
    } catch (_) {
      rethrow;
    }
  }

  @override
  Future<String> finalSesion(int idSesion) async {
    final token = await storage.read(key: 'accessToken');
    try {
      // El servidor solo acepta este endpoint por GET
      final result = await _dioClient.get(
        '/finalsesion',
        queryParameters: {'id_sesion': idSesion},
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );
      return result.data['success'] as String;
    } catch (_) {
      rethrow;
    }
  }
}
