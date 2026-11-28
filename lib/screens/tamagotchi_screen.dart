/*
NOTA:
Va ser la vista interactiva del minijuego del tamagotchi, respetando los endpoints
que los desarrolladores backend realizaron...



ACTUALIZACIONES VISUALES:
A) Mejora en el Background, el background que tiene la perspectiva que esta dentro de la casa.

B) a la hora que te puedas conectar la app, el Background quedará alterado
y podras disfrutar la experiencia de esa sensación maternal o paternal con el pokemon a criar.

c) al presionar cada botón (Comer, Dormir, Bañar, Curar) aparece una animación
personalizada (partículas suaves + efecto de sonido) por encima del fondo y por
DETRÁS del pokemon, las barras y los botones.

*/


//Librerias
import 'dart:ui';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart';
import 'package:pokeclase20263/models/tamagotchi_response.dart';
import 'package:pokeclase20263/providers/poke_api_provider.dart';
import 'package:provider/provider.dart';

//Background casa por dentro (dia/noche)
import 'dart:async';
import 'dart:math' as math;

/*
__________ Dirección del difuminado de las animaciones ________
a) Arriba-Abajo: las partículas van apareciendo desde arriba hacia abajo
b) Abajo-Arriba: Las partículas van apareciendo desde abajo hacia arriba 
*/
enum DireccionEfecto { arribaAbajo, abajoArriba }



//______________________ Clase: ________________
class TamagotchiScreen extends StatefulWidget {
  const TamagotchiScreen({super.key}); //constructor

  @override
  State<TamagotchiScreen> createState() => _TamagotchiScreenState(); //llama clase privada

}//fin de la clase


//_____________________ Clase privada _________________
class  _TamagotchiScreenState extends State<TamagotchiScreen> with SingleTickerProviderStateMixin {
  //TEMPORAL: No hay pantalla de "Mis pokemones capturados/ colección"
  //así que probamos con un idPokemonUser fijo a mano.
  //AQUI ES DONDE HAY ALGUNA INTERACIÓN DE ENPOINTS DE CAPTURA-TAMAGOTCHI (una etiqueta mia que asi puse para identificar)

  static const int _idPokemonUserPruebas = 12; //Pokemon de PRUEBA a manejar y criar


  //Cambio entre la opcion a) y b) del difuminado:
  static const DireccionEfecto _direccionEfecto = DireccionEfecto.abajoArriba;
  final AudioPlayer _audioPlayer = AudioPlayer(); //para audio o effecto de sonidos
  final GlobalKey<_EfectoActividadState> _efectoKey = GlobalKey<_EfectoActividadState>(); //para lanzar la animación  ||Crea la clase priv.
  final List<Timer> _timersSonido = []; //Sonidos con retraso (ej. detalles al final del baño)

  final List<AudioPlayer> _sfxActivos = []; //Sonido sonado ahora mismo

  late final AnimationController _flotarController; //animacion: SingleTickerProviderStateMixin
  late Future<TamagotchiResponse> _tamagotchiFuture; //peticiones del usuario

  @override
  void initState(){
    super.initState();
    _flotarController =AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _cargarTamagotchi(); //llama metodo
  }


  //Para el audio
  @override
  void dispose(){
    for(final tm in _timersSonido){
      tm.cancel();
    }
    _flotarController.dispose();

    // Candela los audios largos (arriba 7 seg)
    for(final p in List<AudioPlayer>.from(_sfxActivos)){
      p.dispose();

    }//Fin del for

    _sfxActivos.clear(); //Limpia el audio largo
    _audioPlayer.dispose();
    super.dispose();
  }


  // ____________________ carga o recarga el Tamagotchi desde el backend (Metodos) _______________
  //Es posible que se presente errores 
  //---> por lo mismo de conectar a capturas y de ahi.. y se este trabajando manual y no por un endpoint que pueda hacer la coneción del CAPTURAS-TAMAGOTCHI.
  void _cargarTamagotchi() {
    final token = context.read<AuthProvider>().token ?? '';
    final provider = context.read<PokeApiProvider>();

    setState(() {
      _tamagotchiFuture = provider.getTamagotchi(token).then((response){
        final lista = TamagotchiResponse.listFromJson(response.body); //Es este el causante que me marca error en el tamagotchi

        // Si la lista viene vacía, avisamos con un mensaje claro
        if (lista.isEmpty) {
          throw Exception('Aún no tienes un Tamagotchi adoptado');
        }


        //para la prueba, tomamos el primero que exista
        return lista.first; 
      });
      
    });
  }


  // _____________________ Dispara una actividad y refresca el estado __________________
  Future<void> _realizarActividad(int id, String tipo) async {  //creear una clase privada

    //NUevo: Primero la animación y luego el sonido, asi el usuario ve respuesta inmediata
    _lanzarEfecto(tipo); //llama clase priv

    final token = context.read<AuthProvider>().token ?? '';
    final provider = context.read<PokeApiProvider>();

    final response = await provider.realizarActividadTamagotchi(id,tipo,token); //llama metodo
    //Verificamos 
    if(response.statusCode == 200){
      setState(() {
        _tamagotchiFuture = Future.value(
          TamagotchiResponse.fromRawJson(response.body)

        );
      });
    }
  }


  //______________________ Nuevo: Lanza animación + Sonido según el botón __________________
  void _lanzarEfecto(String tipo) {
    _efectoKey.currentState?.lanzar(tipo);

    switch(tipo){
      case 'Dormir':
        _sonido('dormir.mp3', maxMs: 5000);
        break;
      
      case 'Bañar':
        _sonido('burbujas.mp3', maxMs: 5000);
        //Los detalles despues de duchar (60% de los 5 seg - 3 seg)
        _timersSonido.add(Timer(const Duration(milliseconds: 3000),(){
          if(mounted) _sonido('destellos.mp3', maxMs: 2000);
        }));
        break;
      
      case 'Curar':
        _sonido('curar.mp3', maxMs: 3000);
        break;
      
      case 'Comer':
        _sonido('comer.mp3', maxMs: 4000);
        break;

    }//Fin del switch
    //NOTA: _sonido(); || es una clase privada
  }


  //_____________________ Nuevo: reproduce un efecto de sonido de assets/ sounds/ tamagotchi/ ________________
  //NOTA: Si el archivo no exite NO la app, simplemente no suena. Es ajustable el audio
  Future<void> _sonido(String archivo, {double volumen = 0.8, int maxMs = 4000}) async {
    final player  = AudioPlayer();
    _sfxActivos.add(player);
    
    try{
      await player.setVolume(volumen);
      await player.play(AssetSource('sounds/tamagotchi/$archivo'));

      //Si el audio termina solo antes del limite, se libera
      player.onPlayerComplete.first.then((_) => _liberar(player));

      //Fade-out en los últimos 600 ms y corte al llegar al límite
      _timersSonido.add(Timer(Duration(milliseconds: maxMs - 600), () async{
        for (var i = 1; i <=6; i++) {
          if(!_sfxActivos.contains(player)) return;
          await Future.delayed(const Duration(milliseconds: 100));
          
          try { await player.setVolume(volumen * (1 - i / 6));
          }catch (_){
          }//Fin del trycatch
        }//Fin del for

        _liberar(player);
      }));

    }catch (_){
      _liberar(player);

    }
  }


  Future<void> _liberar(AudioPlayer p) async {
    if(!_sfxActivos.remove(p)) return; //Ya esta liberado
    await p.dispose();

  }//Fin del metodo liberar audio 



  //_____________________ reproduce el cry del pokemon (parecido al pokemon detail screen) ______________
  Future<void> _reproducirCry(int idPokemon) async { //crear una clase privada
    final url = 'https://raw.githubusercontent.com/PokeAPI/cries/main/cries/pokemon/latest/$idPokemon.ogg';
    await _audioPlayer.play(UrlSource(url));

  }

  //Para los Sprites de los pokemones
  String _spriteUrl(int idPokemon) => 
  'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/$idPokemon.png';

  //_________________ Diseño UI/ UX ________________
  @override
  Widget build(BuildContext context) {
    final ColorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: ColorScheme.surface,
      appBar: AppBar(title: const Text('Mi Tamagotchi')),
      body: Stack(
        children: [
          const Positioned.fill(child: _FondoCasa()), //fondo nuevo

          //NUEVO: Capa de animaciones. Va ENTRE/ INTERMEDIO al fondo y el contenido:
          //Se ve sobre el fondo, pero el pokemon, barras y botones quedan encima.
          Positioned(
            child: _EfectoActividad( //instancia a la clase priv.
              key: _efectoKey,
              direccion: _direccionEfecto
            ),
          ),

          SizedBox.expand(
            child: FutureBuilder<TamagotchiResponse>(
            future: _tamagotchiFuture,
            builder: (context, snapshot) {

            //VERIFICA:Si hay algun pokemon para criar
            if(snapshot.connectionState == ConnectionState.waiting){
              return const Center(child: CircularProgressIndicator());

            }else if(snapshot.hasError){
              return Center(child: Text('Error: ${snapshot.error}'));
        
            }else if(!snapshot.hasData){
              return const Center(child: Text('No hay pokemon por criar'));
            }

            final t = snapshot.data!;

            //estado de vivo o muerto del pokemon
            if(!t.vivo){
              return _TamagotchiMuertoView(onVolver: _cargarTamagotchi); //Llama una clase priv.

            }

            //_____ Recarga _______
            return RefreshIndicator(
              onRefresh: () async => _cargarTamagotchi(),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  //____________ sprite + cry sobre plataforma ___________
                  Center(
                    child: SizedBox(
                      width: 260,
                      height: 230,
                      child: Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                        
                          //Plataforma (base oscura con sobra)
                          Container(
                            width: 230,
                            height: 46,
                            decoration: BoxDecoration(
                              borderRadius: const BorderRadius.all(Radius.elliptical(115, 23)),
                              gradient: const LinearGradient(
                                colors: [Color(0xFF5345AB), Color(0xFF1E2240)]
                              ),

                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 16,
                                  offset: const Offset(0,8),
                                ),
                              ],
                            ),
                          ),

                          //Aro amarillo de la plataforma
                          Positioned(
                            bottom: 10,
                            child: Container(
                              width: 190,
                              height: 26,
                              decoration: BoxDecoration(
                                borderRadius: const BorderRadius.all(Radius.elliptical(95, 13)),
                                color: const Color(0xFFE5D36D).withOpacity(0.35),
                              ),
                            ),
                          ),

                          //Pokemon encima (sigue tocandose para el cry) || POKEMON TOUCH!
                          Positioned(
                            bottom: 18,
                            child: GestureDetector(
                              onTap: () => _reproducirCry(t.idPokemon),
                              child: AnimatedBuilder(
                                animation: _flotarController,
                                builder: (context, child){
                                  final t = Curves.easeInOut.transform(_flotarController.value);
                                  return Transform.translate(
                                    offset: Offset(0, -12 * t),
                                    child: child,
                                  );
                                },

                                child: Image.network(
                                  _spriteUrl(t.idPokemon), //imagen sacada de internet
                                  width: 170,
                                  height: 170,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) => Icon(Icons.catching_pokemon,
                                    size: 120,
                                    color: ColorScheme.secondary,
                                  ),
                                ),
                              ),
                            
                            ),
                          ),

                        ],
                      ),
                    ),
                  ),


                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Estado: ${t.estado}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: ColorScheme.primary
                      )
                    ),
                  ),

                  const SizedBox(height: 20),
                  //______________ Barras de necesidades basicas de crianza _____________
                  _BarraEstado(label: 'vida', valor: t.vidaActual, total: t.vidaTotal, color: Colors.redAccent),
                  _BarraEstado(label: 'Hambre', valor: t.hambre, total: 100, color: Colors.orangeAccent),
                  _BarraEstado(label: 'Energía', valor: t.energia, total: 100, color: Colors.blueAccent),
                 _BarraEstado(label: 'Higiene', valor: t.higiene, total: 100, color: Colors.greenAccent),


                  const SizedBox(height: 24),
                  //________________ botones de actividades ____________
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 2.2,

                    //____________________ actividades / opciones _______
                    children: [
                      _BotonActividad( //llama las clases privadas
                        icon: Icons.restaurant,
                        label: 'Comer',
                        onPressed: () => _realizarActividad(t.id, 'Comer'),
                      ),

                      _BotonActividad(
                        icon: Icons.bedtime,
                        label: 'Dormir',
                        onPressed: () => _realizarActividad(t.id, 'Dormir'),
                      ),

                      _BotonActividad(
                        icon: Icons.bathtub,
                        label: 'Bañar',
                        onPressed: () => _realizarActividad(t.id, 'Bañar'),
                      ),

                      _BotonActividad(
                        icon: Icons.healing,
                        label: 'Curar',
                        onPressed: () => _realizarActividad(t.id, 'Curar'),
                      ),
                    ],
                  ),

                ],
              ),

            );

          
          },
        ),

          ),
        ],
        
      ),
    );
  }

}// Fin de la clase privada


// ______________________ Nueva clase (privada): barra de estados _________________
class _BarraEstado extends StatelessWidget {
  final String label;
  final int valor;
  final int total;
  final Color color;

  //Constructor
  const _BarraEstado({
    required this.label,
    required this.valor,
    required this.total,
    required this.color
  });


  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: $valor/$total'),
          const SizedBox(height: 4),

          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: valor / total,
              minHeight: 10,
              backgroundColor: color.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],

      ),
    );
  }
}//Fin de la clase 


//______________________ Nueva Clase (Privada): boton de actividad _______________
class _BotonActividad extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  //constructor
  const _BotonActividad ({
    required this.icon,
    required this.label,
    required this.onPressed

  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label)
    );
  }
}//Fin de la clase priv


// __________________________ Nueva Clase (privado): Tamagotchi murió __________________
class _TamagotchiMuertoView extends StatelessWidget {
  final VoidCallback onVolver;
  
  //constructor
  const _TamagotchiMuertoView({required this.onVolver});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.sentiment_very_dissatisfied, size: 80, color: Colors.grey),
          const SizedBox(height: 12),
          const Text('Tu Pokemon dejo de continuar...'),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: onVolver, child: const Text('volver a intentar'))

        ],
      ),
    );
  }
}//Fin de la clase priv



// ___________________________________ Nueva Clase (Privado): Background casita por dentro con ventana ____________________________________
class _FondoCasa extends StatefulWidget {
  const _FondoCasa();

  @override
  State<_FondoCasa> createState() => _FondoCasaState();

}

class _FondoCasaState extends State<_FondoCasa>{
  late DateTime _ahora = DateTime.now();
  Timer? _timer;

  @override
  void initState(){
    super.initState();

    //Acrtualiza la hora cada 30 minutos (el cielo cambia suavemente)
    _timer = Timer.periodic(const Duration(seconds: 30), (_){
      setState(() => _ahora = DateTime.now());
        
    });
  }

  @override
  void dispose(){
    _timer?.cancel();
    super.dispose();
  }

  
  //Hora en decimal: 18:30 -> 18.5
  double get _hora => _ahora.hour + _ahora.minute / 60;

  //0 = pleno dia, 1 = noche cerrada
  double get _noche {
    final h = _hora;
    if(h<5 || h>=20) return 1;
    if (h<7) return (7-h)/2;
    if(h>=18) return (h-18)/2;
    return 0;
  }
  
  //____________________   PALETA DE COLORES  _______________________
  //colores del cielo (arriba, abajo) segun la hora, con transición suave
  (Color, Color) _colorCielo(){
    const claves = <(double, Color, Color)>[
      (0, Color(0xFF0B1030), Color(0xFF1B2250) ), //noche
      (5, Color(0xFF0B1030), Color(0xFF1B2250) ),
      (6.5, Color(0xFFFF9E80), Color(0xFF6A7FDB) ),
      (8, Color(0xFF6EC6FF), Color(0xFFBDE8FF) ),
      (17, Color(0xFF6EC6FF), Color(0xFFBDE8FF) ),
      (18.5, Color(0xFFFF7E5F), Color(0xFF6A4C93) ),
      (20, Color(0xFF0B1030), Color(0xFF1B2250) ),
      (24, Color(0xFF0B1030), Color(0xFF1B2250) ),
      
      ];

      //Ciclo: para cambiar el color del cielo
      for(var i=0; i<claves.length -1; i++){
        final a = claves[i], b= claves[i+1];

        if(_hora >=a.$1 && _hora <=b.$1){
          final t= (_hora -a.$1) / (b.$1 - a.$1);
          return (Color.lerp(a.$2, b.$2, t)!, Color.lerp(a.$3, b.$3, t)!);

        }//Fin del if
      }//Fin del for
      return (claves.first.$2, claves.first.$3);

  }


  @override
  Widget build(BuildContext context) {
    final (cieloArriba, cieloAbajo) = _colorCielo();
    final esDia = _hora >= 6 && _hora <18;

    //Avance del sol/luna por la ventana (0 a 1)
    final t = esDia ? (_hora -6) / 12 : ((_hora -18 + 24) % 24) / 12;

    //________________________ Diseño UI/ UX de la Casa ______________________
    return LayoutBuilder(
      builder: (context, c){
        final altoPared = c.maxHeight * 0.26;

        return Stack(
          children: [
            //__________ Pared ____________
            Container(color: const Color(0xFFE9E3F5)),

            //___________ Piso ___________
            Positioned(
              top: altoPared,
              left: 0,
              right: 0,
              bottom: 0,
              child: CustomPaint(painter: _pisoPainter()),
            ),

            //____________ Zoclo (Franja entre pared y piso) ____________
            Positioned(
              top: altoPared - 8,
              left: 0,
              right: 0,
              height: 10,
              child: Container(color: const Color(0xFF5345AB))
            ),

            //_____________ Ventana ___________
            Positioned(
              top: 20,
              left: 28,
              width: 110,
              height: 120,
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF8A6A4A), width: 6),
                  borderRadius: BorderRadius.circular(8),
                ),

                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LayoutBuilder(
                    builder: (context, v){
                      final x = 0.15 + 0.7 * t; //izquierda a derecha
                      final y = 0.85 - 0.6 * math.sin(math.pi * t); //arco
                      
                      return Stack(
                        children: [
                          //______ Cielo _______
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [cieloArriba, cieloAbajo] 
                              ),
                            ),
                          ),

                          //_________ Estrellas: modo de noche _________
                          Opacity(
                            opacity: _noche,
                            child: CustomPaint(
                              size: Size(v.maxWidth, v.maxHeight),
                              painter: _EstrellasPainter(), //Llama a la clase 
                            ),
                          ), 

                          //______ Sol o Luna ________
                          Positioned(
                            left: v.maxWidth * x - 12,
                            top: v.maxHeight * y - 12,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: esDia ? const Color(0xFFFFE066) : const Color(0xFFF4F1DE),
                                boxShadow: [
                                  BoxShadow(
                                    color: (esDia ? const Color(0xFFFFE066): Colors.white).withOpacity(0.6),
                                    blurRadius: 14,
                                  ),
                                ],
                              ),

                            ),
                          ),


                          //Cruz de la ventana
                          Center(child: Container(width: 4, color: const Color(0xFF8A6A4A))),
                          Center(child: Container(height: 4, color: const Color(0xFF8A6A4A))),

                        ],
                      );
                    },
                  ),
                ),

              ),
            ),

            //__________ Oscurece el cuadro de noche _________
            IgnorePointer(
              child: Container(
                color: const Color(0xFF1E2240).withOpacity(0.35 * _noche), 
              ),
            ),
          ],
        );
      }
    );
  }//Fin del Color color
  
}// Fin de la clase

//_______________ Clase Privadas de los que hace instancia (_PisoPainter, etc...) _______________
class _pisoPainter extends CustomPainter {

  @override
  void paint(Canvas canvas, Size size) {
    final fondo = Paint()
    ..shader = const LinearGradient(
      begin: Alignment.topCenter,
      end:  Alignment.bottomCenter,
      colors: [Color(0xFFC9A27A), Color(0xFF9C7550)],
    ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, fondo);

    //Tablones: Lineas Horizontales que se separan hacia abajo (perspectiva)
    final linea = Paint()
    ..color = Colors.black.withOpacity(0.12)
    ..strokeWidth = 2;
    double y = 0, paso = 24;
    while(y < size.height) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linea);
      paso *=1.25;
      y += paso;
    }

  }//Metodo de Canvas

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}// Fin de la clase priv


class _EstrellasPainter extends CustomPainter {
  static const _pos = [
    Offset(0.15, 0.12), Offset(0.40, 0.25), Offset(0.70, 0.10),
    Offset(0.85, 0.35), Offset(0.25, 0.50), Offset(0.60, 0.45),
    Offset(0.90, 0.15), Offset(0.10, 0.35)
  ];

  @override 
  void paint(Canvas canvas, Size size) {
    final p = Paint().. color = Colors.white;
    for(final o in _pos){
      canvas.drawCircle(Offset(o.dx * size.width, o.dy * size.height), 1.5, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;

}//Fin de la clase priv



//_________________________ ANIMACIONES PERSONLIZASAS (BOTONES) _______________________
//Figuras
enum _TipoParticula {z, burbuja, rombo, corazonCruz, comida}

//Datos de UNA figura (Se generan al azar cada vez que se presiona un botón)
class _Particula {
  final _TipoParticula tipo;
  final double x;         //Posición horizontal (0 a 1 del ancho)
  final double y0;        //Posición vertical inicial (0 a 1 del alto) 
  final double tamano;    //tamaño de pixeles
  final double angulo;    //rotacion en radiantes
  final double opacidad;  //opacidad MÁXIMA (Siempre baja para no tapar botones)
  final double inicio;    //en que momento (0 a 1) de la animación aparece
  final double duracion;  //cuánto vive (fracción de la animación)
  final double deriva;    // desfase del vaivén horizontal
  final Color color;
  final String? emoji;


  //Crea el constructor
  const _Particula({
    required this.tipo,
    required this.x,
    required this.y0,
    required this.tamano,
    required this.angulo,
    required this.opacidad,
    required this.inicio,
    required this.duracion,
    required this.deriva,
    required this.color,
    required this.emoji,
  });

}//Fin de la clase


//__________________ Capa de efectos (Se lanza con la GlobalKey desde la pantalla) _________________
class _EfectoActividad extends StatefulWidget {
  final DireccionEfecto direccion;
  const _EfectoActividad({super.key, required this.direccion}); //Constructor

  @override
  State<_EfectoActividad> createState() => _EfectoActividadState();
  
}// Fin de la clase priv


class _EfectoActividadState extends State<_EfectoActividad> with SingleTickerProviderStateMixin{
  late final AnimationController _ctrl;
  final math.Random _rnd = math.Random();
  List<_Particula> _particulas = [];
  String? _actividad;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 4));
    
  }

  @override
  void dispose(){
    _ctrl.dispose();
    super.dispose();

  }

  //Se llama desde la pantalla al presionar un botón
  void lanzar(String tipo){
    final particulas = <_Particula> [];
    int milisegundos = 4000;

    //opciones de selecciones
    switch (tipo) {
      case 'Dormir':
        milisegundos = 4200;
        particulas.addAll(_crear(
          14, _TipoParticula.z,
          desde: 0, hasta: 0.6, durMin: 0.3, durMax: 0.4,
          tamMin: 26, tamMax: 60, opMin: 0.35, opMax: 0.8,
          colores: const [Color(0xFFB39DDB), Color(0xFF90CAF9), Color(0xFFF8BBD0), Color(0xFFFFFFFF)],
        ));
        break;
    
      case 'Bañar':
        milisegundos = 5000;
        // Burbujas (parte 1)
        particulas.addAll(_crear(
          16, _TipoParticula.burbuja,
          desde: 0, hasta: 0.5, durMin: 0.28, durMax: 0.42,
          tamMin: 10, tamMax: 64, opMin: 0.3, opMax: 0.75,
          colores: const [Color(0xFFFFFFFF)],
        ));

        // Brilitos (parte 2)
        particulas.addAll(_crear(
          10, _TipoParticula.rombo,
          desde: 0.6, hasta: 0.85, durMin: 0.14, durMax: 0.24,
          tamMin: 16, tamMax: 34, opMin: 0.4, opMax: 0.85,
          colores: const [Color(0xFFFFF59D), Color(0xFF80DEEA), Color(0xFFFFFFFF)],
          ordenar: false,
        ));
        break;

      case 'Curar':
        milisegundos = 4200;
        particulas.addAll(_crear(
          14, _TipoParticula.corazonCruz,
          desde: 0, hasta: 0.6, durMin: 0.3, durMax: 0.4,
          tamMin: 28, tamMax: 60, opMin: 0.4, opMax: 0.8,
          colores: const [Color(0xFFFF8FAB), Color(0xFFFF6F91), Color(0xFFF48FB1)],
        ));
        break;

    
      case 'Comer':
        milisegundos = 4200;
        particulas.addAll(_crear(
          14, _TipoParticula.comida,
          desde: 0, hasta: 0.6, durMin: 0.3, durMax: 0.4,
          tamMin: 30, tamMax: 58, opMin: 0.45, opMax: 0.85,
          colores: const [Color(0xFFFFFFFF)],
          emojis: const ['🍎', '🍌', '🍇', '🥕', '🥦', '🍞', '🍖', '🍝', '🧀', '🍓', '🌽', '🍗'],
        ));
        break;

      default:
      return;
    }//Fin del switch

    setState(() {
      _actividad = tipo;
      _particulas = particulas;
    });
    _ctrl.duration = Duration(milliseconds: milisegundos);
    _ctrl.forward(from: 0);

  }//Fin del metodo 


  //Crea N partículas al azar. Si 'ordenar' es true, aparecen en orden según la dirección elegida
  //(arriba->abajo o abajo->arriba) = el efecto "difuminado".
  List<_Particula> _crear(
    int n,
    _TipoParticula tipo, {
    required double desde,
    required double hasta,
    required double durMin,
    required double durMax,
    required double tamMin,
    required double tamMax,
    required double opMin,
    required double opMax,
    required List<Color> colores,
    List<String>? emojis,
    bool ordenar = true,
      
  }) {

    //Posiciones verticales
    var ys = List<double>.generate(n, (_) => 0.08 + _rnd.nextDouble() *0.7);
    if(ordenar){
      ys.sort(); //de arriba a abajo
        
      if(widget.direccion == DireccionEfecto.abajoArriba){ 
        ys= ys.reversed.toList();

      }//Fin del widget
    }//Fin del if de ordenar

    return List<_Particula>.generate(n, (i) {
      final inicio = desde + (hasta - desde) * (i / n) + _rnd.nextDouble() * 0.3;
      final dur = math.min(durMin + _rnd.nextDouble() * (durMax - durMin), 1 - inicio);

      return _Particula(
        tipo: tipo,
        x: 0.06 + _rnd.nextDouble() * 0.88,
        y0: ys[i],
        tamano: tamMin + _rnd.nextDouble() * (tamMax - tamMin),
        angulo: (_rnd.nextDouble() - 0.5) * 1.1, // -30° a + 30°
        opacidad: opMin + _rnd.nextDouble() * (opMax - opMin),
        inicio: inicio,
        duracion: dur,
        deriva: _rnd.nextDouble() * math.pi * 2,
        color: colores[_rnd.nextInt(colores.length)],
        emoji: emojis == null ? null : emojis[_rnd.nextInt(emojis.length)],
      );
    });
  }

 
  //______ DISEÑO UI/ UX de animacion botones ________
   @override
  Widget build(BuildContext context) {
    return IgnorePointer( //no estorba los toques de los botones
      child: LayoutBuilder(
        builder: (context, c) {

          return AnimatedBuilder(
            animation: _ctrl, 
            builder: (context, _) {
              if(_particulas.isEmpty || _ctrl.status == AnimationStatus.dismissed){
                return const SizedBox.shrink();
              }

              final t = _ctrl.value;
              final signo = widget.direccion == DireccionEfecto.arribaAbajo ? 1.0 : -1.0;
              final hijos = <Widget>[];

              for(final p in _particulas){
                final prog = (t - p.inicio) / p.duracion;
                if(prog <= 0 || prog >= 1) continue;

                //Aparece y desaparece suavemente (curva seno)
                final alpha = (math.sin(math.pi * prog) * p.opacidad).clamp(0.0, 1.0);

                final px = c.maxWidth * p.x + math.sin(prog * math.pi * 2 + p.deriva) * 10;
                final py = c.maxHeight * (p.y0 + signo * 0.18 * prog);
                final escala = 0.8 + 0.2 * math.sin(math.pi * prog); //"respira" un poquito

                hijos.add(Positioned(
                  left: px - p.tamano / 2,
                  top: py - p.tamano / 2,
                  child: Opacity(
                    opacity: alpha,
                    child: Transform.rotate(
                      angle: p.angulo,
                      child: Transform.scale(scale: escala, child: _dibujar(p)),
                    ),
                  ),
                ));
              } //Fin del for de aparecer y desaparecer 


              //YUMMY YUMMY - LETRAS
              if(_actividad == 'Comer'){
                final yp = ((t - 0.1) / 0.6).clamp(0.0, 1.0);

                if(yp > 0 && yp < 1){
                  hijos.add(Positioned.fill(
                    child: Align(
                      alignment: const Alignment(0, -0.25),
                      child: Opacity(
                        opacity: (math.sin(math.pi * yp) * 0.9).clamp(0.0, 1.0),
                        child: Transform.rotate(
                          angle: -0.12,
                          child: Transform.scale(
                            scale: 0.8 + 0.3 * yp,
                            child: _textoGum('¡Yummy Yummy!', 38, const Color(0xFFFFE066), const Color(0xFFE65100)),
                          ),
                        ),
                      ),
                    ),
                  ));

                }//Fin del if
              }// Fin del if de actividad-comer

              return Stack( clipBehavior: Clip.none, children: hijos);
            }
          );
        },
      ),
    );

  }
  

  //Dibuja la figura segun el tipo
  Widget _dibujar(_Particula p) {
    switch (p.tipo){

      //Para dormir
      case _TipoParticula.z:
        return _textoGum('Z', p.tamano, Colors.white, p.color);

       //Para Bañar
      case _TipoParticula.burbuja:
        return Container(
          width: p.tamano,
          height: p.tamano,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.4, -0.4),
              colors: [
                Colors.white.withOpacity(0.95),
                const Color(0xFFB3E5FC).withOpacity(0.35),
                const Color(0xFF80DEEA).withOpacity(0.15),
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
            border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
          ),
        );

      case _TipoParticula.rombo:
        return SizedBox(
          width: p.tamano,
          height: p.tamano,
          child: CustomPaint(painter: _RomboPainter(p.color)),
        );

        //Para Sanar/ curar/ ph vida
      case _TipoParticula.corazonCruz:
        return SizedBox(
          width: p.tamano,
          height: p.tamano,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(Icons.favorite, size: p.tamano, color: p.color),
              Icon(Icons.add, size: p.tamano * 0.6, color: Colors.white),

            ],
          ),
        );

        //Para hambre
      case _TipoParticula.comida:
        return Text(p.emoji ?? '🍎', style: TextStyle(fontSize: p.tamano * 0.85));
    }
  }


  //Texto estilo "gum / puff": letras gordas con contorno y sombrita suave
  Widget _textoGum(String texto, double tam, Color relleno, Color borde){
    return Stack(
      children: [
        Text(
          texto,
          style: TextStyle(
            fontSize: tam,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            letterSpacing: 1,
            foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = tam * 0.2
            ..strokeJoin = StrokeJoin.round
            ..color = borde,
          ),
        ),

        Text(
          texto,
          style: TextStyle(
            fontSize: tam,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            letterSpacing: 1,
            color: relleno,
            shadows: [
              Shadow(color: borde.withOpacity(0.5), blurRadius: 6, offset:  const Offset(0, 2)),
            ],
          ),
        ),
      ],
    );
  }

}//Fin de la clase priv


//_____________ pintor del destello en forma de rombo ________________
class _RomboPainter extends CustomPainter {
  final Color color;
  _RomboPainter(this.color); //constructor

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()
    ..moveTo(w /2, 0)
    ..lineTo(w, h / 2)
    ..lineTo(w / 2, h)
    ..lineTo(0, h / 2)
    ..close();

    //Brillo suave alrededor
    canvas.drawPath(
      path, 
      Paint()
      ..color = color.withOpacity(0.6)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    //rombo con degradado blanco -> color
    canvas.drawPath(
      path,
      Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, color],
      ).createShader(Offset.zero & size),
    );
  }//Fin del metodo de Canvas


  @override
  bool shouldRepaint(covariant _RomboPainter old) => old.color != color;

}//Fin de la clase Privada








