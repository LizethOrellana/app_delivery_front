import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery_app/core/models/models.dart';

void main() {
  group('Models Tests', () {
    test('User fromJson', () {
      final json = {'id': 1, 'username': 'test', 'role': 'CLIENTE'};
      final user = User.fromJson(json);
      expect(user.id, 1);
      expect(user.username, 'test');
      expect(user.role, Role.CLIENTE);
    });

    test('Restaurant fromJson', () {
      final json = {'id': 1, 'name': 'Test Restaurant', 'description': 'Desc', 'active': true};
      final restaurant = Restaurant.fromJson(json);
      expect(restaurant.name, 'Test Restaurant');
      expect(restaurant.active, true);
    });

    test('Product fromJson', () {
      final json = {'id': 1, 'restaurant': {'id': 1}, 'name': 'Pizza', 'price': 10.50, 'available': true};
      final product = Product.fromJson(json);
      expect(product.name, 'Pizza');
      expect(product.price, 10.50);
    });

    test('Address toJson', () {
      final address = Address(label: 'Casa', street: 'Calle 123', lat: 19.4326, lon: -99.1332);
      final json = address.toJson();
      expect(json['label'], 'Casa');
      expect(json['lat'], 19.4326);
    });

    test('OrderStatus values', () {
      expect(OrderStatus.values.length, 5);
      expect(OrderStatus.CREADO.name, 'CREADO');
      expect(OrderStatus.ENTREGADO.name, 'ENTREGADO');
    });

    test('CartItem total calculation', () {
      final product = Product(id: 1, restaurantId: 1, name: 'Test', price: 10.0, available: true);
      final cartItem = CartItem(product: product, quantity: 3);
      expect(cartItem.total, 30.0);
    });
  });

  group('AuthResponse Tests', () {
    test('AuthResponse fromJson', () {
      final json = {'token': 'abc123', 'id': 1, 'username': 'user', 'role': 'ADMIN'};
      final auth = AuthResponse.fromJson(json);
      expect(auth.token, 'abc123');
      expect(auth.role, Role.ADMIN);
    });
  });

  group('Order Tests', () {
    test('Order fromJson with items', () {
      final json = {
        'id': 1,
        'restaurant': {'id': 1, 'name': 'Test', 'active': true},
        'address': {'id': 1, 'label': 'Casa', 'street': 'Test St', 'lat': 0.0, 'lon': 0.0},
        'status': 'CREADO',
        'total': 50.0,
        'createdAt': '2024-01-01T00:00:00Z',
        'items': []
      };
      final order = Order.fromJson(json);
      expect(order.status, OrderStatus.CREADO);
      expect(order.total, 50.0);
    });
  });
}
