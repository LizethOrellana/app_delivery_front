import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/models.dart';
import 'api_service.dart';

class AuthService extends ChangeNotifier {
  final _storage = const FlutterSecureStorage();
  final _api = ApiService();
  
  String? _token;
  User? _user;
  bool _isLoading = true;

  String? get token => _token;
  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _token != null;
  bool get isAdmin => _user?.role == Role.ADMIN;
  bool get isCourier => _user?.role == Role.REPARTIDOR;

  AuthService() { _loadSession(); }

  Future<void> _loadSession() async {
    _token = await _storage.read(key: 'token');
    final username = await _storage.read(key: 'username');
    final id = await _storage.read(key: 'userId');
    final role = await _storage.read(key: 'role');
    
    if (_token != null && username != null && id != null && role != null) {
      _user = User(id: int.parse(id), username: username, 
                   role: Role.values.firstWhere((e) => e.name == role));
      _api.setToken(_token);
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _saveSession(AuthResponse auth) async {
    await _storage.write(key: 'token', value: auth.token);
    await _storage.write(key: 'username', value: auth.username);
    await _storage.write(key: 'userId', value: auth.id.toString());
    await _storage.write(key: 'role', value: auth.role.name);
  }

  Future<String?> login(String username, String password) async {
    try {
      final auth = await _api.login(username, password);
      _token = auth.token;
      _user = User(id: auth.id, username: auth.username, role: auth.role);
      _api.setToken(_token);
      await _saveSession(auth);
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> register(String username, String password, Role role) async {
    try {
      final auth = await _api.register(username, password, role);
      _token = auth.token;
      _user = User(id: auth.id, username: auth.username, role: auth.role);
      _api.setToken(_token);
      await _saveSession(auth);
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> logout() async {
    await _storage.deleteAll();
    _token = null;
    _user = null;
    _api.setToken(null);
    notifyListeners();
  }

  ApiService get api {
    _api.setToken(_token);
    return _api;
  }
}
