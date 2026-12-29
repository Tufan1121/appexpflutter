import 'package:appexpflutter_update/features/galeria/presentation/blocs/filtros_galeria/filtros_galeria_cubit.dart';
import 'package:appexpflutter_update/features/galeria/presentation/blocs/filtros_galeria/indice_filtros.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

String _cap(String s) => s.isEmpty ? s : s[0] + s.substring(1).toLowerCase();

String textoColor(String k) => const {'CAFE': 'Café'}[k] ?? _cap(k);

String textoEstilo(String k) =>
    const {
      'CLASICO': 'Clásico',
      'GEOMETRICO': 'Geométrico',
      'CENEFA': 'Con cenefa',
      'IRREGULAR': 'Forma irregular',
    }[k] ??
    _cap(k);

String textoTamano(String k) =>
    const {
      'CHICO': 'Chico (menos de 2 m²)',
      'MEDIANO': 'Mediano (2 a 5 m²)',
      'GRANDE': 'Grande (5 m² o más)',
      'PASILLO': 'Pasillo',
      'REDONDO': 'Redondo o cuadrado',
    }[k] ??
    _cap(k);

/// Muestra de cada color del catálogo, para el puntito del chip.
const _muestras = <String, Color>{
  'BEIGE': Color(0xFFD9C8A9),
  'CREMA': Color(0xFFFFF3D6),
  'BLANCO': Color(0xFFFFFFFF),
  'ARENA': Color(0xFFD8C3A5),
  'NATURAL': Color(0xFFC8B28A),
  'GRIS': Color(0xFF9E9E9E),
  'PLATA': Color(0xFFC0C0C0),
  'OXFORD': Color(0xFF3B3F4A),
  'NEGRO': Color(0xFF212121),
  'CAFE': Color(0xFF795548),
  'CHOCOLATE': Color(0xFF4E342E),
  'CAMEL': Color(0xFFC19A6B),
  'DORADO': Color(0xFFD4AF37),
  'AMARILLO': Color(0xFFFDD835),
  'SHEDRON': Color(0xFFB5651D),
  'NARANJA': Color(0xFFFB8C00),
  'TERRACOTA': Color(0xFFC8553D),
  'ROJO': Color(0xFFD32F2F),
  'VINO': Color(0xFF7B1E3A),
  'ROSA': Color(0xFFF48FB1),
  'FIUSHA': Color(0xFFD81B60),
  'MORADO': Color(0xFF7E57C2),
  'AZUL': Color(0xFF1E63C9),
  'TURQUESA': Color(0xFF26C6DA),
  'AQUA': Color(0xFF7FDBD0),
  'VERDE': Color(0xFF43A047),
};

/// Botón "Filtros" de la galería y, al abrirlo, las filas Color, Estilo y
/// Tamaño. Cerrado al entrar para no quitarle espacio a las fotos; lo que
/// esté puesto se ve junto al botón y se quita con un toque.
class FiltrosGaleriaBar extends StatefulWidget {
  final FiltrosGaleriaState filtros;
  final OpcionesFiltros opciones;

  /// Cuántos modelos quedan con lo elegido.
  final int resultados;

  const FiltrosGaleriaBar({
    super.key,
    required this.filtros,
    required this.opciones,
    required this.resultados,
  });

  @override
  State<FiltrosGaleriaBar> createState() => _FiltrosGaleriaBarState();
}

class _FiltrosGaleriaBarState extends State<FiltrosGaleriaBar> {
  bool _abierto = false;

  @override
  Widget build(BuildContext context) {
    final f = widget.filtros, ops = widget.opciones;
    // Una fila con menos de dos opciones no sirve para filtrar
    final hayColor = ops.colores.length >= 2;
    final hayEstilo = ops.estilos.length >= 2;
    final hayTamano = ops.tamanos.length >= 2;
    if (!hayColor && !hayEstilo && !hayTamano && !f.hayFiltros) {
      return const SizedBox.shrink();
    }
    final cubit = context.read<FiltrosGaleriaCubit>();
    final primary = Theme.of(context).colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 36,
            child: Row(
              children: [
                _Pastilla(
                  onTap: () => setState(() => _abierto = !_abierto),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.tune, size: 18, color: primary),
                      const SizedBox(width: 6),
                      Text(
                        f.hayFiltros ? 'Filtros (${f.cuantos})' : 'Filtros',
                        style: GoogleFonts.montserrat(
                            fontWeight: FontWeight.w700, color: primary),
                      ),
                      Icon(_abierto ? Icons.expand_less : Icons.expand_more,
                          size: 20, color: primary),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      if (f.color.isNotEmpty)
                        _Puesto(
                          texto: textoColor(f.color),
                          muestra: _muestras[f.color],
                          onQuitar: () => cubit.elegirColor(f.color),
                        ),
                      for (final e in f.estilos)
                        _Puesto(
                          texto: textoEstilo(e),
                          onQuitar: () => cubit.alternarEstilo(e),
                        ),
                      if (f.tamano.isNotEmpty)
                        _Puesto(
                          texto: _cap(f.tamano),
                          onQuitar: () => cubit.elegirTamano(f.tamano),
                        ),
                      if (f.cuantos > 1)
                        TextButton(
                          onPressed: cubit.limpiar,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Quitar todos'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_abierto)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.fromLTRB(12, 10, 0, 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black26,
                      blurRadius: 6,
                      offset: Offset(1, 3))
                ],
              ),
              child: Column(
                children: [
                  if (hayColor)
                    _Fila(
                      icono: Icons.palette_outlined,
                      etiqueta: 'Color',
                      todosActivo: f.color.isEmpty,
                      onTodos: () => cubit.elegirColor(f.color),
                      chips: [
                        for (final o in ops.colores)
                          _Chip(
                            texto: textoColor(o.valor),
                            cuenta: o.cuenta,
                            muestra: _muestras[o.valor],
                            activo: f.color == o.valor,
                            onTap: () => cubit.elegirColor(o.valor),
                          ),
                      ],
                    ),
                  if (hayEstilo)
                    _Fila(
                      icono: Icons.style_outlined,
                      etiqueta: 'Estilo',
                      todosActivo: f.estilos.isEmpty,
                      onTodos: cubit.quitarEstilos,
                      chips: [
                        for (final o in ops.estilos)
                          _Chip(
                            texto: textoEstilo(o.valor),
                            cuenta: o.cuenta,
                            activo: f.estilos.contains(o.valor),
                            onTap: () => cubit.alternarEstilo(o.valor),
                          ),
                      ],
                    ),
                  if (hayTamano)
                    _Fila(
                      icono: Icons.straighten,
                      etiqueta: 'Tamaño',
                      todosActivo: f.tamano.isEmpty,
                      onTodos: () => cubit.elegirTamano(f.tamano),
                      chips: [
                        for (final o in ops.tamanos)
                          _Chip(
                            texto: textoTamano(o.valor),
                            cuenta: o.cuenta,
                            activo: f.tamano == o.valor,
                            onTap: () => cubit.elegirTamano(o.valor),
                          ),
                      ],
                    ),
                  if (f.hayFiltros)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, right: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          widget.resultados == 1
                              ? '1 modelo'
                              : '${widget.resultados} modelos',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Fila de un filtro: etiqueta fija a la izquierda y chips que se deslizan.
class _Fila extends StatelessWidget {
  final IconData icono;
  final String etiqueta;
  final bool todosActivo;
  final VoidCallback onTodos;
  final List<Widget> chips;

  const _Fila({
    required this.icono,
    required this.etiqueta,
    required this.todosActivo,
    required this.onTodos,
    required this.chips,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          SizedBox(
            width: 76,
            child: Row(
              children: [
                Icon(icono, size: 16, color: primary),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    etiqueta.toUpperCase(),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: primary),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 12),
              children: [
                _Chip(texto: 'Todos', activo: todosActivo, onTap: onTodos),
                ...chips,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String texto;
  final int? cuenta;
  final Color? muestra;
  final bool activo;
  final VoidCallback onTap;

  const _Chip({
    required this.texto,
    this.cuenta,
    this.muestra,
    required this.activo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final color = activo ? Colors.white : primary;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Center(
        child: Material(
          color: activo ? primary : primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (muestra != null) ...[
                    _Muestra(color: muestra!),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    texto,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: color),
                  ),
                  if (cuenta != null) ...[
                    const SizedBox(width: 5),
                    Text(
                      '$cuenta',
                      style: TextStyle(
                          fontSize: 11, color: color.withValues(alpha: 0.6)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Muestra extends StatelessWidget {
  final Color color;
  const _Muestra({required this.color});

  @override
  Widget build(BuildContext context) => Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black26, width: 0.5),
        ),
      );
}

/// Pastilla blanca, como el buscador, para que se lea sobre el degradado.
class _Pastilla extends StatelessWidget {
  final VoidCallback? onTap;
  final Widget child;

  const _Pastilla({this.onTap, required this.child});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        elevation: 2,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: child,
          ),
        ),
      );
}

/// Un filtro puesto, junto al botón: se quita con un toque.
class _Puesto extends StatelessWidget {
  final String texto;
  final Color? muestra;
  final VoidCallback onQuitar;

  const _Puesto({required this.texto, this.muestra, required this.onQuitar});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Center(
        child: _Pastilla(
          onTap: onQuitar,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (muestra != null) ...[
                _Muestra(color: muestra!),
                const SizedBox(width: 6),
              ],
              Text(
                texto,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: primary),
              ),
              const SizedBox(width: 4),
              Icon(Icons.close, size: 15, color: primary),
            ],
          ),
        ),
      ),
    );
  }
}
