import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? details;
  ApiException(this.message, [this.statusCode, this.details]);

  @override
  String toString() {
    if (statusCode == 401) return 'Sesion expirada. Inicie sesion nuevamente.';
    if (statusCode == 403) return 'No tiene permisos para esta accion.';
    if (statusCode == 404) return 'Recurso no encontrado.';
    if (statusCode == 409) return 'Conflicto: el recurso ya existe.';
    if (statusCode == 422) return details ?? 'Datos invalidos.';
    if (statusCode == 500) return 'Error del servidor. Intente mas tarde.';
    if (statusCode != null && statusCode! >= 500)
      return 'Error del servidor ($statusCode).';
    return details ?? message;
  }

  String get userFriendlyMessage => toString();
}

class ApiService {
  String? _token;

  void setToken(String? token) => _token = token;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  /// Limpia el string JSON removiendo referencias circulares "order":{...} dentro de items
  /// Usa un algoritmo que cuenta llaves para manejar objetos anidados correctamente
  String _cleanJsonString(String jsonStr) {
    String result = jsonStr;

    // Buscar y remover todos los campos "order":{...} con contenido anidado
    // Repetir hasta que no haya mas matches (para manejar multiples items)
    while (true) {
      // Buscar el patron "order": seguido de {
      final orderKeyPattern = RegExp(r'"order"\s*:\s*\{');
      final match = orderKeyPattern.firstMatch(result);

      if (match == null) break;

      // Encontrar donde termina el objeto balanceando llaves
      int braceCount = 1;
      int startIndex = match.start;
      int endIndex = match.end;

      while (endIndex < result.length && braceCount > 0) {
        if (result[endIndex] == '{') {
          braceCount++;
        } else if (result[endIndex] == '}') {
          braceCount--;
        }
        endIndex++;
      }

      // Verificar si hay una coma antes o despues para removerla tambien
      String before = result.substring(0, startIndex);
      String after = result.substring(endIndex);

      // Remover coma trailing si existe
      if (after.trimLeft().startsWith(',')) {
        after = after.replaceFirst(RegExp(r'^\s*,\s*'), '');
      }
      // O remover coma leading si existe
      else if (before.trimRight().endsWith(',')) {
        before = before.substring(0, before.lastIndexOf(','));
      }

      result = before + after;
    }

    // Limpiar sintaxis JSON invalida que pueda quedar
    result = result.replaceAll(RegExp(r',\s*,'), ',');
    result = result.replaceAll(RegExp(r',\s*\}'), '}');
    result = result.replaceAll(RegExp(r',\s*\]'), ']');
    result = result.replaceAll(RegExp(r'\{\s*,'), '{');
    result = result.replaceAll(RegExp(r'\[\s*,'), '[');

    return result;
  }

  Future<T> _handleResponse<T>(
      http.Response res, T Function(dynamic) parser) async {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      return parser(data);
    }
    String? details;
    try {
      final errorData = jsonDecode(res.body);
      details =
          errorData['message'] ?? errorData['error'] ?? errorData.toString();
    } catch (_) {
      details = res.body.isNotEmpty ? res.body : null;
    }
    throw ApiException('Error: ${res.statusCode}', res.statusCode, details);
  }

  /// Maneja respuestas de ordenes limpiando referencias circulares primero
  Future<T> _handleOrderResponse<T>(
      http.Response res, T Function(dynamic) parser) async {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return parser(null);

      // Limpiar el JSON string antes de parsear
      final cleanedJson = _cleanJsonString(res.body);
      try {
        final data = jsonDecode(cleanedJson);
        return parser(data);
      } catch (e) {
        print('[v0] Error parsing cleaned JSON: $e');
        print(
            '[v0] Cleaned JSON snippet: ${cleanedJson.substring(0, cleanedJson.length > 500 ? 500 : cleanedJson.length)}');
        rethrow;
      }
    }
    String? details;
    try {
      final errorData = jsonDecode(res.body);
      details =
          errorData['message'] ?? errorData['error'] ?? errorData.toString();
    } catch (_) {
      details = res.body.isNotEmpty ? res.body : null;
    }
    throw ApiException('Error: ${res.statusCode}', res.statusCode, details);
  }

  // === AUTH ===
  Future<AuthResponse> login(String username, String password) async {
    final res = await http.post(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.login}'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );
    return _handleResponse(res, (d) => AuthResponse.fromJson(d));
  }

  Future<AuthResponse> register(
      String username, String password, Role role) async {
    final res = await http.post(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.register}'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(
          {'username': username, 'password': password, 'role': role.name}),
    );
    return _handleResponse(res, (d) => AuthResponse.fromJson(d));
  }

  // === RESTAURANTS ===
  Future<List<Restaurant>> getRestaurants() async {
    final res = await http.get(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.restaurants}'),
      headers: _headers,
    );
    return _handleResponse(
        res, (d) => (d as List).map((e) => Restaurant.fromJson(e)).toList());
  }

  Future<Restaurant> createRestaurant(String name, String? description) async {
    final res = await http.post(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.restaurants}'),
      headers: _headers,
      body: jsonEncode(
          {'name': name, 'description': description, 'active': true}),
    );
    return _handleResponse(res, (d) => Restaurant.fromJson(d));
  }

  Future<Restaurant> updateRestaurant(
      int id, String name, String? description, bool active) async {
    final res = await http.patch(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.restaurants}/$id'),
      headers: _headers,
      body: jsonEncode(
          {'name': name, 'description': description, 'active': active}),
    );
    return _handleResponse(res, (d) => Restaurant.fromJson(d));
  }

  Future<void> deleteRestaurant(int id) async {
    final res = await http.delete(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.restaurants}/$id'),
      headers: _headers,
    );
    if (res.statusCode >= 300)
      throw ApiException('Error al eliminar', res.statusCode);
  }

  // === RESTAURANT IMAGE ===
  Future<Restaurant> updateRestaurantImage(int id, String base64Image) async {
    final res = await http.put(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.restaurants}/$id/image'),
      headers: {
        'Content-Type': 'text/plain',
        if (_token != null) 'Authorization': 'Bearer $_token',
      },
      body: base64Image,
    );
    return _handleResponse(res, (d) => Restaurant.fromJson(d));
  }

  // === PRODUCTS ===
  Future<List<Product>> getProducts({int? restaurantId}) async {
    var url = '${ApiConstants.baseUrl}${ApiConstants.products}';
    if (restaurantId != null) url += '?restaurantId=$restaurantId';
    final res = await http.get(Uri.parse(url), headers: _headers);
    return _handleResponse(
        res, (d) => (d as List).map((e) => Product.fromJson(e)).toList());
  }

  Future<Product> createProduct(
      int restaurantId, String name, String? description, double price) async {
    final res = await http.post(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.products}'),
      headers: _headers,
      body: jsonEncode({
        'restaurant': {'id': restaurantId},
        'name': name,
        'description': description,
        'price': price,
        'available': true,
      }),
    );
    return _handleResponse(res, (d) => Product.fromJson(d));
  }

  Future<Product> updateProduct(int id, String name, String? description,
      double price, bool available) async {
    final res = await http.patch(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.products}/$id'),
      headers: _headers,
      body: jsonEncode({
        'name': name,
        'description': description,
        'price': price,
        'available': available
      }),
    );
    return _handleResponse(res, (d) => Product.fromJson(d));
  }

  Future<void> deleteProduct(int id) async {
    final res = await http.delete(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.products}/$id'),
      headers: _headers,
    );
    if (res.statusCode >= 300)
      throw ApiException('Error al eliminar', res.statusCode);
  }

  // === PRODUCT IMAGE ===
  Future<Product> updateProductImage(int id, String base64Image) async {
    final res = await http.put(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.products}/$id/image'),
      headers: {
        'Content-Type': 'text/plain',
        if (_token != null) 'Authorization': 'Bearer $_token',
      },
      body: base64Image,
    );
    return _handleResponse(res, (d) => Product.fromJson(d));
  }

  // === GEOCODING ===
  Future<String> reverseGeocode(double lat, double lon) async {
    final res = await http.get(
      Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lon'),
      headers: {'User-Agent': 'DeliveryApp/1.0'},
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return data['display_name'] ?? 'Ubicacion desconocida';
    }
    return 'Lat: $lat, Lon: $lon';
  }

  // === ADDRESSES ===
  Future<List<Address>> getAddresses() async {
    final res = await http.get(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.addresses}'),
      headers: _headers,
    );
    return _handleResponse(
        res, (d) => (d as List).map((e) => Address.fromJson(e)).toList());
  }

  Future<Address> addAddress(Address address) async {
    final res = await http.post(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.addresses}'),
      headers: _headers,
      body: jsonEncode(address.toJson()),
    );
    return _handleResponse(res, (d) => Address.fromJson(d));
  }

  /// Limpia referencias circulares del JSON de ordenes
  Map<String, dynamic> _cleanOrderJson(Map<String, dynamic> orderJson) {
    final cleaned = Map<String, dynamic>.from(orderJson);

    // Limpiar items de referencias circulares
    if (cleaned['items'] != null && cleaned['items'] is List) {
      cleaned['items'] = (cleaned['items'] as List).map((item) {
        if (item is Map<String, dynamic>) {
          final cleanedItem = Map<String, dynamic>.from(item);
          cleanedItem.remove('order'); // Remover referencia circular al order

          // Limpiar producto de referencias circulares
          if (cleanedItem['product'] is Map<String, dynamic>) {
            final cleanedProduct =
                Map<String, dynamic>.from(cleanedItem['product']);
            cleanedProduct.remove('restaurant'); // Remover restaurante anidado
            cleanedItem['product'] = cleanedProduct;
          }
          return cleanedItem;
        }
        return item;
      }).toList();
    }

    return cleaned;
  }

  // === ORDERS ===
  Future<List<Order>> getMyOrders() async {
    final res = await http.get(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.myOrders}'),
      headers: _headers,
    );
    return _handleOrderResponse(res, (d) {
      final List<Order> orders = [];
      if (d is List) {
        for (var item in d) {
          try {
            if (item is Map<String, dynamic>) {
              final cleanedOrder = _cleanOrderJson(item);
              orders.add(Order.fromJson(cleanedOrder));
            }
          } catch (e) {
            print('[v0] Error parsing single order: $e');
          }
        }
      }
      return orders;
    });
  }

  Future<List<Order>> getOrdersByStatus(OrderStatus status) async {
    final res = await http.get(
      Uri.parse(
          '${ApiConstants.baseUrl}${ApiConstants.orders}?status=${status.name}'),
      headers: _headers,
    );
    return _handleOrderResponse(res, (d) {
      final List<Order> orders = [];
      if (d is List) {
        for (var item in d) {
          try {
            if (item is Map<String, dynamic>) {
              final cleanedOrder = _cleanOrderJson(item);
              orders.add(Order.fromJson(cleanedOrder));
            }
          } catch (e) {
            print('[v0] Error parsing single order: $e');
          }
        }
      }
      return orders;
    });
  }

  Future<Order> createOrder(
      int restaurantId, int addressId, List<Map<String, dynamic>> items) async {
    final res = await http.post(
      Uri.parse('${ApiConstants.baseUrl}${ApiConstants.orders}'),
      headers: _headers,
      body: jsonEncode({
        'restaurantId': restaurantId,
        'addressId': addressId,
        'items': items
      }),
    );
    return _handleOrderResponse(res, (d) {
      if (d is Map<String, dynamic>) {
        return Order.fromJson(_cleanOrderJson(d));
      }
      return Order.fromJson(d);
    });
  }

  Future<Order> updateOrderStatus(int orderId, OrderStatus status) async {
    final res = await http.patch(
      Uri.parse(
          '${ApiConstants.baseUrl}${ApiConstants.orders}/$orderId/status'),
      headers: _headers,
      body: jsonEncode({'status': status.name}),
    );
    return _handleOrderResponse(res, (d) {
      if (d is Map<String, dynamic>) {
        return Order.fromJson(_cleanOrderJson(d));
      }
      return Order.fromJson(d);
    });
  }
}
