import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
// Lector del Id de usuario dentro del JWT (lo escribió el equipo de Batalla)
import 'package:pokeclase20263/minijuegos/batalla/services/auth_service.dart';

class ApiException implements Exception {
  final int status;
  final String message;
  const ApiException(this.status, this.message);
  @override
  String toString() => message;
}

/// Session stays in memory; neither passwords nor JWTs are saved in the repo.
class CenterApi {
  CenterApi({
    http.Client? client,
    this.baseUrl = const String.fromEnvironment(
      'BACKEND_URL',
      defaultValue: 'https://backpokemon.runasp.net',
    ),
  }) : _client = client ?? http.Client();
  static final instance = CenterApi();
  final http.Client _client;
  final String baseUrl;
  void Function()? onUnauthorized;
  String? token;
  String? userName;

  Uri uri(String path) =>
      Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}$path');

  Future<dynamic> request(
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    String method = 'GET',
    bool authenticated = true,
  }) async {
    if (authenticated && token == null) {
      throw const ApiException(401, 'Inicia sesión para continuar.');
    }
    final uri = this.uri(path).replace(queryParameters: query);
    final headers = <String, String>{
      if (authenticated) 'Authorization': 'Bearer $token',
      if (body != null) 'Content-Type': 'application/json',
    };
    http.Response response;
    try {
      response = await (() async {
        final request = http.Request(method, uri)..headers.addAll(headers);
        if (body != null) request.body = jsonEncode(body);
        return http.Response.fromStream(await _client.send(request));
      })().timeout(const Duration(seconds: 25));
    } catch (_) {
      throw const ApiException(
        0,
        'No se pudo verificar la respuesta. Actualiza los intercambios antes de repetir una operación.',
      );
    }
    final text = utf8.decode(response.bodyBytes);
    dynamic data = text.isEmpty ? null : text;
    if (text.isNotEmpty &&
        (response.headers['content-type'] ?? '').contains('json')) {
      try {
        data = jsonDecode(text);
      } catch (_) {
        throw const ApiException(
          0,
          'El servidor devolvió una respuesta inválida. Actualiza antes de repetir.',
        );
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401 && authenticated) {
        token = null;
        onUnauthorized?.call();
      }
      final messages = {
        401: 'La sesión venció o las credenciales son incorrectas. Inicia sesión.',
        403: 'Tu rol no permite esta acción.',
        404: 'No se encontró el recurso.',
        409: 'Cambió el intercambio o la disponibilidad. Actualiza la lista.',
      };
      throw ApiException(
        response.statusCode,
        messages[response.statusCode] ??
            (data is Map
                ? '${data['errors'] ?? data['title'] ?? data}'
                : text.isEmpty
                ? 'HTTP ${response.statusCode}'
                : text),
      );
    }
    return data;
  }

  Future<void> login(String name, String password) async {
    final data = await request(
      '/api/Auth/login',
      method: 'POST',
      authenticated: false,
      body: {'userName': name, 'password': password},
    );
    token = data['token'] as String;
    userName = name;
  }

  Future<List<Map<String, dynamic>>> pokemon({
    bool availableOnly = false,
  }) async => (await request(
    '/api/me/pokemon',
    query: availableOnly ? {'available': 'true'} : null,
  ) as List).map((e) => Map<String, dynamic>.from(e)).toList();
  /// Id del usuario (AspNetUsers.Id) sacado del token del login.
  String? get userId => token == null ? null : AuthService.userIdFromToken(token!);

  /// Id de la Poké Ball normal en el catálogo /api/Item (2 Ultra, 3 Super, 4 Poké).
  static const int pokeBallItemId = 4;

  /// Guarda un Pokémon en la colección del usuario (lo usa el minijuego Captura)
  /// junto con su estado, para que se pueda usar en Batalla, Centro y Tamagotchi.
  /// Devuelve el id del PokemonUser creado.
  Future<int> addToCollection(
    int idPokemon, {
    String? nombre,
    int idPokeball = pokeBallItemId,
  }) async {
    final id = userId;
    if (id == null) throw const ApiException(401, 'Inicia sesión para guardar tus capturas.');
    final creado = await request('/api/PokemonUser', method: 'POST', body: {
      'idUsuario': id,
      'idPokemon': idPokemon,
      if (nombre != null) 'nombre': nombre,
    });
    final idPokemonUser = (creado as Map)['id'] as int;
    await createEstado(idPokemonUser, idPokemon, idPokeball: idPokeball);
    return idPokemonUser;
  }

  /// Crea el estado de un Pokémon (vida 0-100, tipos, stats y sprites). Sin él,
  /// el Pokémon no se puede adoptar, curar, intercambiar ni usar en batalla.
  Future<void> createEstado(
    int idPokemonUser,
    int idPokemon, {
    int idPokeball = pokeBallItemId,
  }) async {
    final datos = await _pokeApiPokemon(idPokemon);
    int stat(String nombre) {
      for (final s in datos['stats'] as List) {
        if (s['stat']['name'] == nombre) return s['base_stat'] as int;
      }
      return 50;
    }

    final tipos = [...datos['types'] as List]
      ..sort((a, b) => (a['slot'] as int).compareTo(b['slot'] as int));
    final vida = stat('hp').clamp(1, 100); // la vida en la BD va de 0 a 100
    const sprites = 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon';

    await request('/api/PokemonEstado', method: 'POST', body: {
      'idPokemonUser': idPokemonUser,
      'vidaTotal': vida,
      'vidaActual': vida,
      'estado': 1, // 1 = Sano (tabla Estados)
      'idPokeball': idPokeball,
      'ataqueBase': stat('attack'),
      'defensaBase': stat('defense'),
      'velocidadBase': stat('speed'),
      'tipoPrimario': tipos.first['type']['name'],
      if (tipos.length > 1) 'tipoSecundario': tipos[1]['type']['name'],
      'urlFrontal': '$sprites/$idPokemon.png',
      'urlTrasera': '$sprites/back/$idPokemon.png',
    });
  }

  /// Crea el estado de los Pokémon del usuario que no lo tengan (por ejemplo,
  /// los guardados antes de este arreglo). Se llama después del login.
  Future<void> completarEstados() async {
    for (final p in await pokemon()) {
      if (p['estado'] != null || p['vidaTotal'] != null) continue;
      try {
        await createEstado(p['id'] as int, p['idPokemon'] as int);
      } catch (_) {
        // Si uno falla, se intenta de nuevo en el próximo login.
      }
    }
  }

  /// Datos de un Pokémon en la PokeAPI pública.
  Future<Map<String, dynamic>> _pokeApiPokemon(int idPokemon) async {
    final http.Response response;
    try {
      response = await _client
          .get(Uri.https('pokeapi.co', '/api/v2/pokemon/$idPokemon'))
          .timeout(const Duration(seconds: 25));
    } catch (_) {
      throw const ApiException(0, 'No se pudo consultar la PokeAPI.');
    }
    if (response.statusCode != 200) {
      throw ApiException(response.statusCode, 'La PokeAPI no tiene el Pokémon #$idPokemon.');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> trades() async =>
      (await request('/api/me/trades') as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
  Future<List<Map<String, dynamic>>> users(String search) async =>
      (await request('/api/Users', query: {'search': search}) as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
  Future<void> heal(int pokemonUserId) async {
    await request('/api/me/pokemon/$pokemonUserId/heal', method: 'PATCH');
  }

  Future<dynamic> create(String recipient, int pokemonId) => request(
    '/api/trades',
    method: 'POST',
    body: {'recipientUserId': recipient, 'pokemonUserId': pokemonId},
  );
  Future<dynamic> detail(int id) => request('/api/trades/$id');
  Future<dynamic> action(int id, String action, {int? pokemonId}) => request(
    '/api/trades/$id/$action',
    method: 'POST',
    body: pokemonId == null ? null : {'pokemonUserId': pokemonId},
  );
}
