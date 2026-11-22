import 'package:flutter/material.dart';

/// Marco vertical tipo celular para pantallas diseñadas en vertical (Centro Pokémon).
///
/// En un celular no hace nada. En una ventana ancha (Chrome, Windows) muestra la
/// pantalla centrada con proporción 9:16 y le hace creer a sus widgets, por
/// medio de MediaQuery, que la pantalla mide eso. Así las posiciones calculadas
/// sobre las imágenes de fondo (por ejemplo, las ranuras de la máquina de
/// curación) quedan donde deben.
class PortraitFrame extends StatelessWidget {
  const PortraitFrame({super.key, required this.child});

  final Widget child;

  static const double _aspecto = 9 / 16;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final alto = constraints.maxHeight;
        // Ya es vertical (o casi): se deja igual.
        if (constraints.maxWidth <= alto * 0.8) return child;

        final ancho = alto * _aspecto;
        return ColoredBox(
          color: const Color(0xFF1E2240),
          child: Center(
            child: SizedBox(
              width: ancho,
              height: alto,
              child: ClipRect(
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(size: Size(ancho, alto)),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
