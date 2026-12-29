import 'package:appexpflutter_update/features/ventas/data/models/direccion_entrega.dart';
import 'package:appexpflutter_update/features/ventas/presentation/screens/widgets/direccion_entrega_section.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lee la respuesta del servidor y la regresa con los mismos campos', () {
    final d = DireccionEntrega.fromJson({
      'id_direccion': 7,
      'id_cliente': 12,
      'alias': 'Casa',
      'nombre': 'Juan Pérez',
      'telefono': '5512345678',
      'lada_pais': '',
      'calle': 'Av. Reforma',
      'numero': '120 INT 4',
      'colonia': 'Juárez',
      'cp': '06600',
      'ciudad': 'Cuauhtémoc',
      'estado': 'CX',
      'pais': '',
      'predeterminada': 1,
      'envia': {'postalCode': '06600'},
    });
    expect(d.idDireccion, 7);
    expect(d.idCliente, 12);
    expect(d.ladaPais, '52');
    expect(d.pais, 'MX');
    expect(d.predeterminada, isTrue);
    expect(d.lineaCalle, 'Av. Reforma 120 INT 4, Juárez');
    expect(d.lineaCiudad, '06600 Cuauhtémoc, CX');
    expect(d.lineaContacto, 'Juan Pérez · 5512345678');

    final json = d.toJson();
    expect(json['id_direccion'], 7);
    expect(json['estado'], 'CX');
    expect(json['predeterminada'], isTrue);
    // Una dirección nueva no manda id: el servidor la agrega.
    expect(const DireccionEntrega(idCliente: 1).toJson().containsKey('id_direccion'),
        isFalse);
  });

  test('saca el CP de destino del envío cotizado', () {
    expect(
        cpDestinoCotizado(
            'Origen: 54000 Tlalnepantla, EM -> Destino: 06600 Cuauhtémoc, CX'),
        '06600');
    expect(cpDestinoCotizado(''), '');
    expect(cpDestinoCotizado('Origen: 54000 Tlalnepantla, EM'), '');
  });
}
