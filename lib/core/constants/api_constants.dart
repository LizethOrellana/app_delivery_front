class ApiConstants {
  static const String baseUrl = 'http://172.18.71.63:8080';
  static const String wsUrl = 'ws://172.18.71.63:8080/ws';

  // Auth
  static const String login = '/auth/login';
  static const String register = '/auth/register';

  // Users
  static const String userMe = '/users/me';

  // Restaurants
  static const String restaurants = '/restaurants';

  // Products
  static const String products = '/products';

  // Orders
  static const String orders = '/orders';
  static const String myOrders = '/orders/me';

  // Addresses
  static const String addresses = '/addresses/me';
}
