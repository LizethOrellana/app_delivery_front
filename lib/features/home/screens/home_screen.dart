import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/services/auth_service.dart';
import '../../restaurants/screens/restaurants_screen.dart';
import '../../orders/screens/orders_screen.dart';
import '../../addresses/screens/addresses_screen.dart';
import '../../cart/screens/cart_screen.dart';
import '../../courier/screens/courier_screen.dart';
import '../../admin/screens/admin_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final isAdmin = auth.isAdmin;
    final isCourier = auth.isCourier;

    final screens = isAdmin
      ? [const AdminScreen(), const RestaurantsScreen(), const OrdersScreen()]
      : isCourier
        ? [const CourierScreen(), const OrdersScreen()]
        : [const RestaurantsScreen(), const OrdersScreen(), const AddressesScreen()];

    final navItems = isAdmin
      ? const [
          BottomNavigationBarItem(icon: Icon(Icons.admin_panel_settings), label: 'Admin'),
          BottomNavigationBarItem(icon: Icon(Icons.restaurant), label: 'Restaurantes'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Pedidos'),
        ]
      : isCourier
        ? const [
            BottomNavigationBarItem(icon: Icon(Icons.local_shipping), label: 'Entregas'),
            BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Historial'),
          ]
        : const [
            BottomNavigationBarItem(icon: Icon(Icons.restaurant), label: 'Restaurantes'),
            BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Pedidos'),
            BottomNavigationBarItem(icon: Icon(Icons.location_on), label: 'Direcciones'),
          ];

    return Scaffold(
      appBar: AppBar(
        title: Text('Hola, ${auth.user?.username ?? ""}'),
        actions: [
          if (!isCourier)
            IconButton(
              icon: const Icon(Icons.shopping_cart),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Cerrar sesión'),
                  content: const Text('¿Estás seguro?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salir')),
                  ],
                ),
              );
              if (confirm == true) await auth.logout();
            },
          ),
        ],
      ),
      body: IndexedStack(index: _currentIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: navItems.map((item) => NavigationDestination(icon: item.icon, label: item.label!)).toList(),
      ),
    );
  }
}
