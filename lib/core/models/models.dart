// === ENUMS ===
enum Role { CLIENTE, REPARTIDOR, ADMIN }

enum OrderStatus { CREADO, ACEPTADO, EN_CAMINO, ENTREGADO, CANCELADO }

// === USER ===
class User {
  final int id;
  final String username;
  final Role role;

  User({required this.id, required this.username, required this.role});

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'],
        username: json['username'],
        role: Role.values.firstWhere((e) => e.name == json['role']),
      );
}

// === AUTH RESPONSE ===
class AuthResponse {
  final String token;
  final int id;
  final String username;
  final Role role;

  AuthResponse(
      {required this.token,
      required this.id,
      required this.username,
      required this.role});

  factory AuthResponse.fromJson(Map<String, dynamic> json) => AuthResponse(
        token: json['token'],
        id: json['id'],
        username: json['username'],
        role: Role.values.firstWhere((e) => e.name == json['role']),
      );
}

// === RESTAURANT ===
class Restaurant {
  final int id;
  final String name;
  final String? description;
  final bool active;
  final String? imageBase64;

  Restaurant(
      {required this.id,
      required this.name,
      this.description,
      required this.active,
      this.imageBase64});

  factory Restaurant.fromJson(Map<String, dynamic> json) => Restaurant(
        id: json['id'],
        name: json['name'],
        description: json['description'],
        active: json['active'] ?? true,
        imageBase64: json['imageBase64'],
      );

  Map<String, dynamic> toJson() =>
      {'name': name, 'description': description, 'active': active};
}

// === PRODUCT ===
class Product {
  final int id;
  final int restaurantId;
  final String name;
  final String? description;
  final double price;
  final bool available;
  final String? imageBase64;

  Product(
      {required this.id,
      required this.restaurantId,
      required this.name,
      this.description,
      required this.price,
      required this.available,
      this.imageBase64});

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'],
        restaurantId: json['restaurant']?['id'] ?? json['restaurantId'] ?? 0,
        name: json['name'],
        description: json['description'],
        price: (json['price'] as num).toDouble(),
        available: json['available'] ?? true,
        imageBase64: json['imageBase64'],
      );
}

// === ADDRESS ===
class Address {
  final int? id;
  final String label;
  final String street;
  final String? reference;
  final double lat;
  final double lon;

  Address(
      {this.id,
      required this.label,
      required this.street,
      this.reference,
      required this.lat,
      required this.lon});

  factory Address.fromJson(Map<String, dynamic> json) => Address(
        id: json['id'],
        label: json['label'],
        street: json['street'],
        reference: json['reference'],
        lat: (json['lat'] as num).toDouble(),
        lon: (json['lon'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'label': label,
        'street': street,
        'reference': reference,
        'lat': lat,
        'lon': lon
      };
}

// === ORDER ===
class Order {
  final int id;
  final Restaurant restaurant;
  final Address address;
  final OrderStatus status;
  final double total;
  final DateTime createdAt;
  final List<OrderItem> items;

  Order(
      {required this.id,
      required this.restaurant,
      required this.address,
      required this.status,
      required this.total,
      required this.createdAt,
      required this.items});

  factory Order.fromJson(Map<String, dynamic> json) {
    List<OrderItem> parsedItems = [];
    if (json['items'] != null && json['items'] is List) {
      for (var item in json['items']) {
        try {
          parsedItems.add(OrderItem.fromJson(item));
        } catch (e) {
          print('Error parsing order item: $e');
        }
      }
    }

    return Order(
      id: json['id'],
      restaurant: Restaurant.fromJson(json['restaurant']),
      address: Address.fromJson(json['address']),
      status: OrderStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => OrderStatus.CREADO,
      ),
      total: (json['total'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt']),
      items: parsedItems,
    );
  }
}

// === ORDER ITEM ===
class OrderItem {
  final int id;
  final Product product;
  final int quantity;
  final double unitPrice;
  final double lineTotal;

  OrderItem(
      {required this.id,
      required this.product,
      required this.quantity,
      required this.unitPrice,
      required this.lineTotal});

  /// Factory para parsear OrderItem desde JSON.
  /// IMPORTANTE: Ignora el campo 'order' para evitar referencias circulares.
  factory OrderItem.fromJson(Map<String, dynamic> json) {
    // Crear una copia del JSON sin el campo 'order' para evitar ciclos
    final cleanJson = Map<String, dynamic>.from(json);
    cleanJson.remove('order'); // Remover referencia circular

    // El producto puede venir como objeto completo o solo con id
    Product parsedProduct;
    if (cleanJson['product'] is Map<String, dynamic>) {
      // Limpiar también el producto de posibles referencias circulares
      final productJson = Map<String, dynamic>.from(cleanJson['product']);
      productJson.remove(
          'restaurant'); // El restaurante puede tener productos que causen ciclo

      parsedProduct = Product(
        id: productJson['id'] ?? 0,
        restaurantId: productJson['restaurantId'] ?? 0,
        name: productJson['name'] ?? 'Producto',
        description: productJson['description'],
        price: (productJson['price'] as num?)?.toDouble() ?? 0.0,
        available: productJson['available'] ?? true,
        imageBase64: productJson['imageBase64'],
      );
    } else {
      // Crear un producto mínimo si solo viene el id o es null
      parsedProduct = Product(
        id: cleanJson['product'] is int ? cleanJson['product'] : 0,
        restaurantId: 0,
        name: 'Producto',
        price: (cleanJson['unitPrice'] as num?)?.toDouble() ?? 0.0,
        available: true,
      );
    }

    return OrderItem(
      id: cleanJson['id'] ?? 0,
      product: parsedProduct,
      quantity: cleanJson['quantity'] ?? 1,
      unitPrice: (cleanJson['unitPrice'] as num?)?.toDouble() ?? 0.0,
      lineTotal: (cleanJson['lineTotal'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

// === CART ITEM (Local) ===
class CartItem {
  final Product product;
  int quantity;

  CartItem({required this.product, this.quantity = 1});

  double get total => product.price * quantity;
}
