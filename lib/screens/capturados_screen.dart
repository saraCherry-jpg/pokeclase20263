/*
NOTA:
Vista "Capturados" (Tu Colección): los Pokémon del usuario guardados en el
backend del equipo (GET /api/me/pokemon). Son los mismos que se usan en
Batalla, Centro Pokémon y Tamagotchi. Lo que se atrapa en el minijuego
Captura se agrega aquí.
 */

import 'package:flutter/material.dart';
import 'package:pokeclase20263/minijuegos/captura/captura_screen.dart';
import 'package:pokeclase20263/services/center_api.dart';

//Variables globales (paletas de colores)
const _kPrimary = Color(0xFF5345AB);
const _kSecundary = Color(0xFFE5D36D);
const _kDark = Color(0xFF1E2240);

class CapturadosScreen extends StatefulWidget {
  const CapturadosScreen({super.key, this.api});

  /// Solo para pruebas; en la app se usa CenterApi.instance.
  final CenterApi? api;

  @override
  State<CapturadosScreen> createState() => _CapturadosScreenState();
}

class _CapturadosScreenState extends State<CapturadosScreen> {
  late Future<List<Map<String, dynamic>>> _coleccion;

  CenterApi get _api => widget.api ?? CenterApi.instance;

  @override
  void initState() {
    super.initState();
    _coleccion = _api.pokemon();
  }

  Future<void> _recargar() async {
    final nueva = _api.pokemon();
    setState(() {
      _coleccion = nueva;
    });
    await nueva.catchError((_) => <Map<String, dynamic>>[]);
  }

  Future<void> _irACaptura() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const CapturaScreen()));
    if (mounted) _recargar(); //al volver se ven las capturas nuevas
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Capturados')),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_kDark, _kPrimary],
          ),
        ),
        child: SafeArea(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _coleccion,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator(color: _kSecundary));
              }
              if (snapshot.hasError) {
                final error = snapshot.error;
                return _Mensaje(
                  icono: Icons.wifi_off_rounded,
                  texto: error is ApiException ? error.message : 'No se pudo cargar tu colección.',
                  boton: 'Reintentar',
                  onPressed: _recargar,
                );
              }
              final pokemon = snapshot.data!;
              if (pokemon.isEmpty) {
                return _Mensaje(
                  icono: Icons.catching_pokemon,
                  texto: 'Aún no tienes Pokémon.\n¡Ve a Captura y atrapa el primero!',
                  boton: 'Ir a Captura',
                  onPressed: _irACaptura,
                );
              }
              return RefreshIndicator(
                onRefresh: _recargar,
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                      sliver: SliverToBoxAdapter(
                        child: Text(
                          'Tu colección: ${pokemon.length} Pokémon',
                          style: const TextStyle(
                            color: _kSecundary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.all(16),
                      sliver: SliverGrid.builder(
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 180,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.78,
                        ),
                        itemCount: pokemon.length,
                        itemBuilder: (_, i) => _TarjetaPokemon(datos: pokemon[i]),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

//_____________ Tarjeta de un Pokémon de la colección _____________
class _TarjetaPokemon extends StatelessWidget {
  const _TarjetaPokemon({required this.datos});

  final Map<String, dynamic> datos;

  @override
  Widget build(BuildContext context) {
    final idPokemon = datos['idPokemon'];
    final nombre = (datos['nombre'] as String?)?.trim();
    final vidaActual = datos['vidaActual'] as num?;
    final vidaTotal = datos['vidaTotal'] as num?;
    final reservado = datos['reserved'] == true;
    final sprite = (datos['urlFrontal'] as String?) ??
        'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/$idPokemon.png';

    return Material(
      color: Colors.white,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: _kSecundary, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Align(
              alignment: Alignment.topLeft,
              child: Text(
                '#${idPokemon.toString().padLeft(3, '0')}',
                style: TextStyle(color: _kDark.withValues(alpha: 0.5), fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              child: Image.network(
                sprite,
                filterQuality: FilterQuality.none, //sprites pixelados nítidos
                errorBuilder: (_, _, _) => const Icon(Icons.catching_pokemon, color: _kPrimary, size: 48),
              ),
            ),
            Text(
              nombre == null || nombre.isEmpty ? 'Pokémon' : _capitalizar(nombre),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _kDark, fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            if (vidaActual != null && vidaTotal != null && vidaTotal > 0)
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (vidaActual / vidaTotal).clamp(0, 1).toDouble(),
                  minHeight: 6,
                  backgroundColor: _kDark.withValues(alpha: 0.1),
                  color: vidaActual / vidaTotal > 0.5 ? Colors.green : Colors.orange,
                ),
              ),
            if (reservado)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('En intercambio', style: TextStyle(color: _kPrimary, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
          ],
        ),
      ),
    );
  }

  static String _capitalizar(String s) => s[0].toUpperCase() + s.substring(1);
}

//_____________ Mensaje centrado (colección vacía o error) _____________
class _Mensaje extends StatelessWidget {
  const _Mensaje({required this.icono, required this.texto, required this.boton, required this.onPressed});

  final IconData icono;
  final String texto;
  final String boton;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, color: _kSecundary, size: 72),
            const SizedBox(height: 16),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _kSecundary, foregroundColor: _kDark),
              onPressed: onPressed,
              child: Text(boton),
            ),
          ],
        ),
      ),
    );
  }
}
