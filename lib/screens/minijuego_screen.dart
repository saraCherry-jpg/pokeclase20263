/*
Nota:
Se muestra una lista de los minijuegos que tenemos disponibles:
a) Captura
b) Batalla
c) Tamagotchi
d) Centro Pokemon
e)galería
f)

 */

import 'package:flutter/material.dart';
import 'package:pokeclase20263/screens/pokemon_center_screen.dart';
import 'package:pokeclase20263/minijuegos/batalla/batalla_screen.dart';
import 'package:pokeclase20263/screens/tamagotchi_screen.dart';
import 'package:pokeclase20263/snap/game/gallery/gallery_view.dart';
import 'package:pokeclase20263/snap/views/snap_screen.dart';
import 'package:pokeclase20263/widgets/menu_card.dart';

// Captura (juego 3D)
import 'package:pokeclase20263/minijuegos/captura/captura_screen.dart';


//Variables globales
const _kPrimary = Color(0xFF5345AB);
const _kSecundary = Color(0xFFE5D36D);
const _kDark = Color(0xFF1E2240);


//_____________________________ Clase Minijuegos: muestra un listado de opciones del minujuego _________________
class MinijuegoScreen extends StatelessWidget {
  const MinijuegoScreen({super.key}); //constructor 

  void _ir(BuildContext context, String titulo, IconData icono) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_)=> ProximamenteScreen(titulo: titulo, icono: icono))
    );
  }

// _______________________ Diseño de UX/ UI _________________________
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Minijuegos')),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_kDark, _kPrimary]

          ),
        ),

        //Genera las listas cada minijuego
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                'Elige tu aventura',
                style: TextStyle(
                  color: _kSecundary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold

                ),
              ),

              //___________ OPCION 1: Captura pokemon ________________
              const SizedBox(height: 16),
              MenuCard(
                horizontal: true,
                icono: Icons.view_in_ar_rounded,
                titulo: 'Captura',
                subtitulo: 'Explora la hierba alta en 3D y atrápalos',
                onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const CapturaScreen())), //Navegación al juego 3D (Captura)
              ),

              //_____________ OPCION 2: Batalla __________________
              const SizedBox(height: 16),
              MenuCard(
                horizontal: true,
                icono: Icons.flash_on_rounded,
                titulo: 'Batalla',
                subtitulo: 'Enfrenta a otros entrenadores',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BatallaScreen())) //Minijuego de batalla
              ),

              // _______________ OPCION 3: Tamagotchi ________________
              const SizedBox(height: 16),
              MenuCard(
                horizontal: true,
                icono: Icons.pets_rounded,
                titulo: 'Tamagotchi',
                subtitulo: 'Cuida a tu pokemon',
                //onTap: () => _ir(context, 'Tamagotchi', Icons.pets_rounded)
                //Parte que enruta el frame/ screen de los minijuegos 

                /*
                Ojo: Marca error correctamente, porque aun no hay captura 
                 */

                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const TamagotchiScreen() )); //Navegación de la vista Tamagotchi (Main Tamagotchi)
                  //PD: Más Delante se 
                },
              ),


              // _____________________ OPCION 4: Centro Pokemon ________________
              const SizedBox(height: 16),
              MenuCard(
                horizontal: true,
                icono: Icons.local_hospital_rounded,
                titulo: 'Centro Pokemon',
                subtitulo: 'Cura a tu equipo y recupera sus fuerzas',
                onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const PokemonCenterScreen())),
              ),


              // _____________________ OPCION 5: Capturas de pantalla ________________
              const SizedBox(height: 16),
              MenuCard(
                horizontal: true,
                icono: Icons.camera,
                titulo: 'Snap',
                subtitulo: 'Toma fotos de pokemon salvajes',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => SnapScreen())
                )
              ),


              // _____________________ OPCION 6: Galería  ________________
              const SizedBox(height: 16),
              MenuCard(
                horizontal: true,
                icono: Icons.photo_album,
                titulo: 'Album',
                subtitulo: 'Las fotografias que has tomado',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => GalleryView())
                )
              ),

            ],
          ),


        ),
      ),

    );

  }

  
}