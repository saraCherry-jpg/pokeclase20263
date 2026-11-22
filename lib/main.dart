/*
ES LA VISTA DE LA INTERFAZ DE LA POKEAPI
*/
import 'package:pokeclase20263/services/center_api.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
//import 'package:flutter/widgets.dart';
import 'package:pokeclase20263/minijuegos/batalla/batalla_screen.dart';
import 'package:pokeclase20263/providers/poke_api_provider.dart';
import 'package:pokeclase20263/screens/dashboard_screen.dart';

import 'package:pokeclase20263/screens/auth_screen.dart';
import 'package:pokeclase20263/snap/game/gallery/gallery_repository.dart';
import 'package:provider/provider.dart';

final appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Álbum de fotos del minijuego Snap: usa carpetas del teléfono, que no
  // existen en web. Si falla, la app arranca igual (solo el álbum queda vacío).
  if (!kIsWeb) {
    try {
      await GalleryRepository.instance.init();
    } catch (e) {
      debugPrint('Snap: no se pudo abrir el álbum: $e');
    }
  }
  runApp(const AppState());
}

class AppState extends StatelessWidget{
  const AppState({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [ //hace la instancia de la clase
        ChangeNotifierProvider(
          create: (_) => PokeApiProvider(),
          lazy: false,
          ),

          ChangeNotifierProvider(
          create: (_) => AuthProvider(), //inicio de sesión
          lazy: false,
          ),

          ...batallaProviders(), //minijuego de batalla
      ],

      child: MyApp(),
    );
  } 
}

//Variables globales = paleta de colores asignar //hexadecimal se escribe
const _KPrimary = Color(0xFF5345AB);
const _KSecondary = Color(0xFFE5D36D);
const _KSurfaceVariant = Color(0xFFB8BDD5);
const _KDark = Color(0xFF1E2240);

//Se crea la clase MyApp
class MyApp extends StatelessWidget{
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    CenterApi.instance.onUnauthorized = () {
      context.read<AuthProvider>().token = null;
      appNavigatorKey.currentState?.pushNamedAndRemoveUntil('/login', (_) => false);
    };
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Poke clase',
      theme:  ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _KSurfaceVariant,
        colorScheme: const ColorScheme.dark(
          primary: _KPrimary,
          onPrimary: Colors.white,
          secondary: _KSecondary,
          onSecondary: _KDark,
          surface: _KSurfaceVariant,
          onSurface: _KDark
        ),

        appBarTheme: const AppBarTheme(
          backgroundColor: _KPrimary,
          foregroundColor: Colors.white,
          elevation: 0,

        ),
        listTileTheme: const ListTileThemeData(
          tileColor : Colors.white,
          textColor: _KDark,
          iconColor: _KPrimary
        ),

        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: _KSecondary,
          foregroundColor: _KDark
        )
      ),
      home: const AuthScreen(),  //GenerationListScreen(), //llama o instancia una clase (solo era el punto xd) INICIA
      routes: {
        '/login': (_) => const AuthScreen(),
        '/dashboard':(context) => const DashboardScreen()
      },
    );

  }
}
