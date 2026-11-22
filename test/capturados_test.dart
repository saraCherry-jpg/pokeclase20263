import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pokeclase20263/minijuegos/captura/controllers/trainer_controller.dart';
import 'package:pokeclase20263/minijuegos/captura/models/poke_ball.dart';
import 'package:pokeclase20263/minijuegos/captura/models/pokemon.dart';
import 'package:pokeclase20263/screens/capturados_screen.dart';
import 'package:pokeclase20263/services/center_api.dart';

// JWT de prueba con el Id de usuario en el claim "nameidentifier" de ASP.NET
String _tokenDe(String userId) {
  String parte(Map<String, dynamic> m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  return '${parte({'alg': 'none'})}.${parte({
    'http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier': userId,
  })}.firma';
}

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

CenterApi _api(Future<http.Response> Function(http.Request) handler) =>
    CenterApi(client: MockClient(handler), baseUrl: 'https://backend.test')..token = _tokenDe('user-1');

Future<void> _abrir(WidgetTester tester, CenterApi api) async {
  await tester.pumpWidget(MaterialApp(home: CapturadosScreen(api: api)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Muestra los Pokémon de la colección', (tester) async {
    await _abrir(tester, _api((request) async {
      expect(request.url.path, '/api/me/pokemon');
      return _json([
        {'id': 7, 'idPokemon': 25, 'nombre': 'pikachu', 'reserved': false},
        {'id': 8, 'idPokemon': 1, 'nombre': null, 'reserved': true},
      ]);
    }));

    expect(find.text('Tu colección: 2 Pokémon'), findsOneWidget);
    expect(find.text('Pikachu'), findsOneWidget);
    expect(find.text('#025'), findsOneWidget);
    expect(find.text('Pokémon'), findsOneWidget); //sin nombre
    expect(find.text('En intercambio'), findsOneWidget);
  });

  testWidgets('Colección vacía invita a ir a Captura', (tester) async {
    await _abrir(tester, _api((_) async => _json([])));

    expect(find.textContaining('Aún no tienes Pokémon'), findsOneWidget);
    expect(find.text('Ir a Captura'), findsOneWidget);
  });

  testWidgets('Si falla el backend muestra error y deja reintentar', (tester) async {
    var llamadas = 0;
    await _abrir(tester, _api((_) async {
      llamadas++;
      return llamadas == 1 ? _json({'title': 'falla'}, 500) : _json([]);
    }));

    expect(find.text('Reintentar'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Ir a Captura'), findsOneWidget);
  });

  test('addToCollection manda el Id del usuario del token', () async {
    late Map<String, dynamic> cuerpo;
    final api = _api((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/PokemonUser');
      cuerpo = jsonDecode(request.body) as Map<String, dynamic>;
      return _json({'id': 9}, 201);
    });

    await api.addToCollection(25, nombre: 'pikachu');

    expect(cuerpo, {'idUsuario': 'user-1', 'idPokemon': 25, 'nombre': 'pikachu'});
  });

  test('TrainerController avisa de cada captura', () {
    final capturas = <CapturedPokemon>[];
    final trainer = TrainerController(onCapture: capturas.add);
    const pikachu = Pokemon(id: 25, name: 'pikachu', types: [], imageUrl: '', height: 4, weight: 60);

    trainer.registerCapture(pikachu, PokeBallType.poke);

    expect(capturas.single.pokemon.id, 25);
  });
}
