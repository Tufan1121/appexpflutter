import 'package:api_client/api_client.dart';
import 'package:appexpflutter_update/features/ventas/data/models/direccion_entrega.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Libreta de direcciones de entrega del cliente (backend: direccionesEntrega.py).
class DireccionesEntregaDataSource {
  DireccionesEntregaDataSource({required DioClient dioClient})
      : _dioClient = dioClient;

  final DioClient _dioClient;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<Options> _auth() async {
    final token = await _storage.read(key: 'accessToken');
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  Future<List<DireccionEntrega>> listar(int idCliente) async {
    final r = await _dioClient.get(
      '/direccionesCliente',
      queryParameters: {'id_cliente': idCliente},
      options: await _auth(),
    );
    final data = r.data;
    if (data is! List) return [];
    return [
      for (final e in data)
        if (e is Map) DireccionEntrega.fromJson(Map<String, dynamic>.from(e)),
    ];
  }

  /// Agrega (sin id) o edita (con id). Regresa la dirección como quedó guardada.
  Future<DireccionEntrega> guardar(DireccionEntrega direccion) async {
    final r = await _dioClient.post(
      '/guardarDireccionCliente',
      data: direccion.toJson(),
      options: await _auth(),
    );
    return DireccionEntrega.fromJson(Map<String, dynamic>.from(r.data as Map));
  }

  Future<void> borrar(int idDireccion) async {
    await _dioClient.post(
      '/borrarDireccionCliente',
      queryParameters: {'id_direccion': idDireccion},
      options: await _auth(),
    );
  }

  /// Mensaje para el vendedor a partir de un error de estas llamadas.
  static String mensajeDe(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['detail'] is String) {
        final detalle = data['detail'] as String;
        // 404 de ruta inexistente: el servidor aún no tiene las direcciones.
        if (detalle == 'Not Found') {
          return 'El servidor aún no tiene las direcciones de entrega.';
        }
        return detalle;
      }
      if (error.response == null) return 'Sin conexión con el servidor.';
    }
    return 'No se pudo completar la operación.';
  }
}
