/*
NOTA:
Es la interfaz del bashborad o el menu principal o el nucleo de la aplicación
en cual se tomará decisiónes a donde se va dirigir

unas de las rutas:
a) cerrar sesión --> dirige el login/Register
b) intercambio (pokemones)
c) capturados/colecionados (pokemon atrapados)
d) pokedex (listas generación y los detalles de las generaciones y pokemon) (que es lo que hicimos)
e) minijuegos (capturas, batalla y Tamagotchi) --> c/u tiene sus vistas

 */

import 'package:flutter/material.dart';
import 'package:pokeclase20263/providers/poke_api_provider.dart';
import 'package:pokeclase20263/services/center_api.dart';
import 'package:provider/provider.dart';

//los demas importados en el archivo de es intanciados de otros archivos...
import 'package:pokeclase20263/screens/auth_screen.dart';
import 'package:pokeclase20263/screens/capturados_screen.dart';
import 'package:pokeclase20263/screens/pokemon_center_screen.dart';
import 'package:pokeclase20263/screens/generation_list_screen.dart';
import 'package:pokeclase20263/screens/minijuego_screen.dart';
import 'package:pokeclase20263/widgets/menu_card.dart';


//Variables globales (paletas de colores)
const _kPrimary = Color(0xFF5345AB);
const _kSecundary = Color(0xFFE5D36D);
const _kDark = Color(0xFF1E2240);


//________________________ Clase _______________________
class DashboardScreen extends StatelessWidget {
  const DashboardScreen ({super.key}); //constructor

  void _ir(BuildContext context, Widget pantalla){
    Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
  }

  //Diseño UX/ UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () {
              context.read<AuthProvider>().token = null;
              CenterApi.instance.token = null;
              CenterApi.instance.userName = null;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const AuthScreen()),
                (_) => false,
              );
            },
          ),
        ],
      ),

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
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '¡Hola entrenador!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900
                  ),
                ),

                const SizedBox(height: 4),
                const Text(
                  '¿Qué quieres hacer hoy?',
                  style: TextStyle(color: _kSecundary, fontSize: 15),
                ),

                const SizedBox(height: 24),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    mainAxisExtent: ((constraints.maxHeight - 16) / 2).clamp(200.0, 300.0),

                    children: [
                      MenuCard(
                        icono: Icons.local_hospital_rounded,
                        titulo: 'Poke Center',
                        subtitulo: 'Cura e intercambia tus Pokémon',
                        onTap: () => _ir(context, const PokemonCenterScreen()),
                      ),
                      //Capturados
                      MenuCard(
                        icono: Icons.catching_pokemon,
                        titulo: 'Capturados',
                        subtitulo: 'Tu Colección',
                        onTap: () => _ir(context, const CapturadosScreen()), //Colección del usuario (backend)
                      ),


                      //Pokedex
                      MenuCard(
                        icono: Icons.catching_pokemon,
                        titulo: 'Pokedex',
                        subtitulo: 'Explora las generaciones',
                        onTap: () => _ir(context, GenerationListScreen()), //Lista de las generaciones pokemon
                      ),


                      
                      //Minijuegos (Opciones: Capturas, Batallas, Tamagotchi, etc....)
                      MenuCard(
                        icono: Icons.sports_esports_rounded,
                        titulo: 'Minijuegos',
                        subtitulo: 'Captura, batalla y más',
                        onTap: () => _ir(context, const MinijuegoScreen()), //Lista de los minijuegos (llama el metodo/ clase)
                      ),


                      //Creditos: Se hara una screen al final de corregir todo lo tedioso del codigo y más el del Tamagotchi que deje siempre al final
                      MenuCard(
                        icono: Icons.groups_rounded,
                        titulo: 'Créditos',
                        subtitulo: 'Participación de los desarrolladores',
                        onTap: () => _ir(
                          context, 
                          const ProximamenteScreen(
                            titulo: 'Créditos',
                            icono: Icons.groups_rounded,
                          ),
                        ), //Lista de los minijuegos (llama el metodo/ clase)
                      ),
                      

                    ],

                    ),
                  ),
                ),


              ],
            ),

          ),
        ),
      ),
    );
    
  }

  

}