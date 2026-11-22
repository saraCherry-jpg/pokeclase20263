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

  test('addToCollection guarda el Pokémon del usuario y crea su estado', () async {
    late Map<String, dynamic> pokemonUser;
    late Map<String, dynamic> estado;
    final api = _api((request) async {
      switch (request.url.path) {
        case '/api/PokemonUser':
          pokemonUser = jsonDecode(request.body) as Map<String, dynamic>;
          return _json({'id': 9}, 201);
        case '/api/v2/pokemon/25': // PokeAPI
          return _json({
            'stats': [
              {'base_stat': 35, 'stat': {'name': 'hp'}},
              {'base_stat': 55, 'stat': {'name': 'attack'}},
              {'base_stat': 40, 'stat': {'name': 'defense'}},
              {'base_stat': 90, 'stat': {'name': 'speed'}},
            ],
            'types': [
              {'slot': 1, 'type': {'name': 'electric'}},
            ],
          });
        case '/api/PokemonEstado':
          estado = jsonDecode(request.body) as Map<String, dynamic>;
          return _json({}, 201);
      }
      fail('Llamada inesperada: ${request.url}');
    });

    final id = await api.addToCollection(25, nombre: 'pikachu', idPokeball: 3);

    expect(id, 9);
    expect(pokemonUser, {'idUsuario': 'user-1', 'idPokemon': 25, 'nombre': 'pikachu'});
    expect(estado['idPokemonUser'], 9);
    expect(estado['vidaTotal'], 35);
    expect(estado['vidaActual'], 35);
    expect(estado['estado'], 1);
    expect(estado['idPokeball'], 3);
    expect(estado['tipoPrimario'], 'electric');
    expect(estado.containsKey('tipoSecundario'), isFalse);
    expect(estado['urlTrasera'], endsWith('/back/25.png'));
  });

  test('TrainerController avisa de cada captura', () {
    final capturas = <CapturedPokemon>[];
    final trainer = TrainerController(onCapture: capturas.add);
    const pikachu = Pokemon(id: 25, name: 'pikachu', types: [], imageUrl: '', height: 4, weight: 60);

    trainer.registerCapture(pikachu, PokeBallType.poke);

    expect(capturas.single.pokemon.id, 25);
  });
}
