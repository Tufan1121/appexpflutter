import 'package:appexpflutter_update/features/galeria/presentation/blocs/filtros_galeria/indice_filtros.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:appexpflutter_update/features/galeria/data/model/galeria_filtros_model.dart';
import 'package:appexpflutter_update/features/galeria/domain/entities/galeria_entity.dart';

GaleriaEntity _it(String descripcio, String diseno, String foto, {int gr = 0}) =>
    GaleriaEntity(
        descripcio: descripcio,
        diseno: diseno,
        pathima1: foto,
        pathima2: '',
        gr: gr);

void main() {
  test('tamanosDeMedida clasifica como la galería web', () {
    expect(IndiceFiltros.tamanosDeMedida('1.20 X 0.80'), ['CHICO']);
    expect(IndiceFiltros.tamanosDeMedida('1.60 x 2.30'), ['MEDIANO']);
    expect(IndiceFiltros.tamanosDeMedida('2.00 X 3.00'), ['GRANDE']);
    expect(IndiceFiltros.tamanosDeMedida('0.80 X 3.00'), ['MEDIANO', 'PASILLO']);
    expect(IndiceFiltros.tamanosDeMedida('2.00 X 2.00'), ['MEDIANO', 'REDONDO']);
    expect(IndiceFiltros.tamanosDeMedida('160 X 230'), ['MEDIANO']); // en cm
    expect(IndiceFiltros.tamanosDeMedida('REDONDO 1.50 X 1.50'),
        ['REDONDO', 'MEDIANO']);
    expect(IndiceFiltros.tamanosDeMedida('sin medida'), isEmpty);
  });

  test('el modelo del servidor se lee y se filtra por color, estilo y tamaño',
      () {
    final datos = GaleriaFiltrosModel.fromJson({
      'disenos': [
        ['NIZA', 'ROJO 01', '1.60 X 2.30|2.00 X 3.00', 'ROJO|BEIGE'],
        ['NIZA', 'AZUL 02', '1.20 X 0.80', 'AZUL'],
        ['ÚNICO', 'PIEZA', '2.00 X 3.00', 'CAFÉ'],
      ],
      'fotos': [
        [
          'Niza_Rojo.JPG',
          ['VINO', 'ROJO'],
          ['FLORAL', 'CENEFA', 'CLASICO']
        ],
        [
          'unico.jpg',
          ['BEIGE'],
          ['MODERNO']
        ],
      ],
    });
    final indice = IndiceFiltros(datos);
    final rojo = _it('Niza', 'Rojo 01', 'niza_rojo.jpg', gr: 1);
    final rojoSinEtiqueta = _it('NIZA', 'ROJO 01', 'niza_rojo_2.jpg', gr: 1);
    final azul = _it('NIZA', 'AZUL 02', 'niza_azul.jpg', gr: 1);
    final unico = _it('Unico', 'PIEZA', 'unico.jpg');
    final items = [azul, rojoSinEtiqueta, rojo, unico];
    final ops = indice.opciones(items); // también prepara lo que se presta por diseño

    // Color: los de la foto más los del catálogo, sin acentos
    expect(indice.coloresDe(rojo), {'VINO', 'ROJO', 'BEIGE'});
    expect(indice.coloresDe(unico), {'BEIGE', 'CAFE'});
    // La foto sin etiquetar de un modelo de línea toma las de su diseño
    expect(indice.estilosDe(rojoSinEtiqueta), {'FLORAL', 'CENEFA', 'CLASICO'});
    expect(indice.estilosDe(azul), isEmpty);

    // Salen primero los que lo tienen de predominante
    expect(indice.aplicar(items, color: 'BEIGE'), [unico, rojoSinEtiqueta, rojo]);
    expect(indice.aplicar(items, estilos: {'FLORAL', 'CENEFA'}),
        [rojoSinEtiqueta, rojo]);
    expect(indice.aplicar(items, estilos: {'FLORAL', 'MODERNO'}), isEmpty);
    expect(indice.aplicar(items, tamano: 'GRANDE'),
        [rojoSinEtiqueta, rojo, unico]);
    expect(indice.aplicar(items, tamano: 'GRANDE', color: 'CAFE'), [unico]);
    expect(identical(indice.aplicar(items), items), isTrue);

    expect(ops.estilos.map((o) => '${o.valor}:${o.cuenta}'),
        ['MODERNO:1', 'CLASICO:2', 'FLORAL:2', 'CENEFA:2']);
    expect(ops.tamanos.map((o) => '${o.valor}:${o.cuenta}'),
        ['CHICO:1', 'MEDIANO:2', 'GRANDE:3']);
    expect(ops.colores.first.valor, 'BEIGE');
    expect(ops.colores.first.cuenta, 3);

    // Lo escrito en el buscador
    expect(IndiceFiltros.entiende('lisos'), isTrue);
    expect(IndiceFiltros.entiende('niza'), isFalse);
    expect(indice.aplicar(items, texto: 'florales'), [rojoSinEtiqueta, rojo]);
    expect(indice.aplicar(items, texto: 'clásicas persas grandes'),
        [rojoSinEtiqueta, rojo]);
    expect(indice.aplicar(items, texto: 'moderno beige'), [unico]);
    expect(indice.aplicar(items, texto: 'niza floral'), [rojoSinEtiqueta, rojo]);
    // Un color que ya está en el nombre o diseño se queda en la búsqueda de siempre
    expect(indice.aplicar(items, texto: 'azul'), [azul]);
    // Si el nombre no encuentra nada, el color cuenta: primero el predominante
    expect(indice.aplicar(items, texto: 'beige'), [unico, rojoSinEtiqueta, rojo]);
    expect(indice.aplicar(items, texto: 'niza'), [azul, rojoSinEtiqueta, rojo]);
    expect(indice.aplicar(items, texto: 'lisos'), isEmpty);
  });
}
