/*
NOTA:
Vista "Capturados" (Tu Colección): los Pokémon del usuario guardados en el
backend del equipo (GET /api/me/pokemon). Son los mismos que se usan en
Batalla, Centro Pokémon y Tamagotchi. Lo que se atrapa en el minijuego
Captura se agrega aquí.



SUGERENCIA / MEJORA:
Precionar el cuadro de los pokemones que tienes coleccionados y reutilizar la ruta del pokemon_datil_screen.dart
por lo mismo de las descripciones, solo la unica diferencia es el boton que diga Tamagotchi (y ahi va ser clave, marcaría un error de mensaje
que si el pokemon ya esta criado/ Tamagotchi, es decir que no se puede criar dos o mas pokemones al mismo tiempo) y pues si tienes un pokemon
te llevara o naviegas a tamagotchi_screen.dart

 */

import 'package:flutter/material.dart';
import 'package:pokeclase20263/minijuegos/captura/captura_screen.dart';
import 'package:pokeclase20263/services/center_api.dart';
import 'package:pokeclase20263/screens/pokemon_detail_screen.dart'; //Instancia para ver los detalles del pokemon y mas info

//Tamagotchi
import 'package:provider/provider.dart';
import 'package:pokeclase20263/providers/poke_api_provider.dart'; //Ahi viene endpoints del Tamagotchi
import 'package:pokeclase20263/models/tamagotchi_response.dart';
import 'package:pokeclase20263/screens/tamagotchi_screen.dart';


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


  bool _procesando = false; //Evita double toque mientras se adopta

    //Metodo de Mensaje adopción
    String _mensajeAdopcion (int codigo){
      switch (codigo) {
        case 400:
          return 'No se pudo: ya tienes 4 mascotas vivas o el pokémon no tiene estado.';
        case 409:
          return 'Este pokémon ya está en crianza.';
        case 404:
          return 'No se encontró ese pokémon en tu colección.';
        default:
          return 'No se pudo criar (código $codigo).';

      }//Fin del Switch
    }//Fin del metodo de String

  //si ya es mascota: navega. Si no: valida, adopta y navega.
  Future<void> _criarOIr(BuildContext ctx, Map<String, dynamic> datos) async {
    if(_procesando) return;
    _procesando = true;

    final messenger = ScaffoldMessenger.of(ctx);
    final navigator = Navigator.of(ctx);
    final id = datos['id'] as int; //id de TU copia (no la especie)
    final idEspecie = (datos['idPokemon'] as num).toInt();
    final token = context.read<AuthProvider>().token ?? '';
    final provider = context.read<PokeApiProvider>();

    try{
      if (datos['crianza'] == null) {

        // 1) No se puede criar si está en intercambio
        if (datos['reserved'] == true) {
          messenger.showSnackBar(
            const SnackBar(content: Text('Este pokémon está en un intercambio.')),

          );
          return;
        }//Fin del if 1)


        // 2) Solo una mascota viva a la vez
        final resp = await provider.getTamagotchi(token);
        if (!ctx.mounted) return;
        if (resp.statusCode == 200) {
          final hayVivo = TamagotchiResponse.listFromJson(resp.body).any((t) => t.vivo);
          if (hayVivo) {
            messenger.showSnackBar(
              const SnackBar(content: Text('Ya tienes un Pokémon en crianza. Solo puedes criar uno a la vez.')),
            );
            return;

          }//Fin del if hay vivo
        }//Fin del if


        // 3) El backend pide que tenga vida/estando registrado
        if (datos['estado'] == null) {
          await CenterApi.instance.createEstado(id, idEspecie);

        }


        // 4) Adoptar
        final r = await provider.adoptarTamagotchi(id, token);
        if (!ctx.mounted) return;
        if (r.statusCode !=200 && r.statusCode != 201){
          messenger.showSnackBar(SnackBar(content: Text(_mensajeAdopcion(r.statusCode))));
          return;
        }
      }//Fin del if
        
      
      //Reemplaza el detalle: al volver atrás regresas a capturados
      await navigator.pushReplacement(
        MaterialPageRoute(builder: (_) => TamagotchiScreen(idPokemonUser: id)),
      );
      if (mounted) _recargar(); //ahora sí: al regresar del Tamagotchi

    }catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('No se pudo criar: $e')));

    }finally {
      _procesando = false;
    }

  }//Fin del metodo


  //________________________ Liberar mascota muerta: confirma y libera la crianza, El pokémon sigue en tu colección.
  Future<void> _liberarMuerta(BuildContext ctx, int idPokemonUser) async {
    if (_procesando) return;

    final confirmar = await showDialog<bool>(
      context: ctx,
      builder: (d) => AlertDialog(
        title: const Text('Liberar Pokémon'),
        content: const Text(
          'Este Pokémon ya no tiene vida. Si lo liberas se borra su crianza,'
          'pero el Pokémon sigue en tu colección y podrás criarlo de nuevo.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Liberar')),
        ],
      ),
    );

    if(confirmar != true || ctx.mounted) return;

    _procesando = true;
    final messenger = ScaffoldMessenger.of(ctx);
    final navigator = Navigator.of(ctx);
    final token = context.read<AuthProvider>().token ?? '';
    final Provider = context.read<PokeApiProvider>();

    try{
      //Buscamos el id del Pokémon/ Mascota (no es el mismo idPokemonUser)
      final resp = await Provider.getTamagotchi(token);
      if(!ctx.mounted) return;
      if(resp.statusCode != 200){
        messenger.showSnackBar(SnackBar(content: Text('No se pudo consultar (${resp.statusCode})')));
        return;
      }//Fin del if

      final lista = TamagotchiResponse.listFromJson(resp.body);
      final mascota = lista.where((t) => t.idPokemonUser == idPokemonUser);
      if(mascota.isEmpty){
        messenger.showSnackBar(const SnackBar(content: Text('No se encontró la mascota.')));
        return;
      }//Fin del if

      final r = await Provider.liberarTamagotchi(mascota.first.id, token);
      if(!ctx.mounted) return;
      if(r.statusCode == 204 || r.statusCode == 200) {
        messenger.showSnackBar(const SnackBar(content: Text('Mascota liberada. Tu Pokémon sigue en tu colección.')));
        navigator.pop(); //cierra el detalle y vuelve a Capturados

      }else{
        messenger.showSnackBar(SnackBar(content: Text('No se pudo liberar (${r.statusCode})')));

      }//Fin del if
    }catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('No se pudo liberar: $e')));

    }finally{
      _procesando = false;
    
    }//Fin del try-catch

  }//Fin del método


  //puedes ver a los pokemones con detalle sus datoa generales
  Future<void> _abrirDetalle(Map<String, dynamic> datos) async {
    final idPokemon = (datos['idPokemon'] as num).toInt();
    final idCopia = datos['id'] as int;
    final nombre = (datos['nombre'] as String?)?.trim();
    final nombreMostrado = (nombre == null || nombre.isEmpty) ? 'pokémon' : nombre[0].toUpperCase() + nombre.substring(1);
    final yaCriando = datos['crianza'] != null;

    //¿La mascota/ Pokémon murió? Se revisa antes de mostrar el boton
    var murio = false;

    if (yaCriando) {
      try {
        final token = context.read<AuthProvider>().token ?? '';
        final resp = await context.read<PokeApiProvider>().getTamagotchi(token);

        if(resp.statusCode == 200) {
          final propia = TamagotchiResponse.listFromJson(resp.body).where((t) =>t.idPokemonUser == idCopia);
          murio = propia.isNotEmpty && !propia.first.vivo;

        }//Fin del if
        
      }catch (_) {
        //Si falla la consulta, se deja el comportamiento normal
      }
      if (!mounted) return;

    }

    //Navegación
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => PokemonDetailScreen(
          pokemonId: idPokemon,
          pokemonName: nombreMostrado,
          accionExtra: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: murio ? Colors.redAccent : _kSecundary,
              foregroundColor: murio ? Colors.white : _kDark,
            ),

            icon:  Icon(murio ? Icons.delete_outline : Icons.pets, size: 18),
            label: Text(murio ? 'Liberar mascota' : yaCriando ? 'Ir al Tamagotchi' : 'Criar'), //Es la parte del minijuego donde lo crias
            onPressed: () => murio ? _liberarMuerta(ctx, idCopia) : _criarOIr(ctx, datos),

          ),
        ),
      ),
    );

    if(mounted) _recargar(); //al volver se actualiza quién está en crianza

  }//Fin del metodo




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
                        itemBuilder: (_, i) => _TarjetaPokemon(
                          datos: pokemon[i],
                          onTap: () => _abrirDetalle(pokemon[i]),
                          
                        ),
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
  const _TarjetaPokemon({required this.datos, required this.onTap});

  final Map<String, dynamic> datos;
  final VoidCallback onTap;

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

      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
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
