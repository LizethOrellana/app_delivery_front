import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/models/models.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/widgets/common_widgets.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(controller: _tabController, tabs: const [
          Tab(icon: Icon(Icons.restaurant), text: 'Restaurantes'),
          Tab(icon: Icon(Icons.fastfood), text: 'Productos'),
        ]),
        Expanded(
          child: TabBarView(controller: _tabController, children: const [
            _RestaurantsTab(),
            _ProductsTab(),
          ]),
        ),
      ],
    );
  }
}

// === RESTAURANTS TAB ===
class _RestaurantsTab extends StatefulWidget {
  const _RestaurantsTab();
  @override
  State<_RestaurantsTab> createState() => _RestaurantsTabState();
}

class _RestaurantsTabState extends State<_RestaurantsTab> {
  List<Restaurant> _restaurants = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      _restaurants = await context.read<AuthService>().api.getRestaurants();
    } catch (e) {
      _error = getErrorMessage(e);
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _add() async {
    final result = await showDialog<Map<String, dynamic>>(
        context: context, builder: (_) => const _RestaurantDialog());
    if (result != null) {
      try {
        await context
            .read<AuthService>()
            .api
            .createRestaurant(result['name'], result['description']);
        await _load();
        if (mounted)
          showSuccessSnackbar(context, 'Restaurante creado exitosamente');
      } catch (e) {
        if (mounted) showErrorSnackbar(context, getErrorMessage(e));
      }
    }
  }

  Future<void> _edit(Restaurant r) async {
    final result = await showDialog<Map<String, dynamic>>(
        context: context, builder: (_) => _RestaurantDialog(restaurant: r));
    if (result != null) {
      try {
        await context.read<AuthService>().api.updateRestaurant(
            r.id, result['name'], result['description'], result['active']);
        await _load();
        if (mounted) showSuccessSnackbar(context, 'Restaurante actualizado');
      } catch (e) {
        if (mounted) showErrorSnackbar(context, getErrorMessage(e));
      }
    }
  }

  Future<void> _delete(Restaurant r) async {
    final confirm = await showConfirmDialog(context,
        title: 'Eliminar restaurante',
        message: 'Eliminar "${r.name}"? Esta accion no se puede deshacer.',
        confirmText: 'Eliminar');
    if (confirm == true) {
      try {
        await context.read<AuthService>().api.deleteRestaurant(r.id);
        await _load();
        if (mounted) showSuccessSnackbar(context, 'Restaurante eliminado');
      } catch (e) {
        if (mounted) showErrorSnackbar(context, getErrorMessage(e));
      }
    }
  }

  Future<void> _uploadImage(Restaurant r) async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (image != null) {
      try {
        final bytes = await File(image.path).readAsBytes();
        final base64Image = base64Encode(bytes);
        await context.read<AuthService>().api.updateRestaurantImage(r.id, base64Image);
        await _load();
        if (mounted) showSuccessSnackbar(context, 'Imagen actualizada');
      } catch (e) {
        if (mounted) showErrorSnackbar(context, getErrorMessage(e));
      }
    }
  }

  Widget _buildImage(Restaurant r) {
    if (r.imageBase64 != null && r.imageBase64!.isNotEmpty) {
      try {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(
            base64Decode(r.imageBase64!),
            width: 50,
            height: 50,
            fit: BoxFit.cover,
          ),
        );
      } catch (_) {}
    }
    return CircleAvatar(
      backgroundColor: r.active ? Colors.green.shade100 : Colors.grey.shade200,
      child: Icon(Icons.restaurant, color: r.active ? Colors.green : Colors.grey),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    if (_restaurants.isEmpty) {
      return EmptyState(
        icon: Icons.restaurant_menu,
        title: 'Sin restaurantes',
        subtitle: 'Agrega tu primer restaurante para comenzar',
        action: FilledButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add),
            label: const Text('Agregar')),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: const Text('Agregar restaurante')),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _restaurants.length,
              itemBuilder: (context, i) {
                final r = _restaurants[i];
                return Card(
                  child: ListTile(
                    leading: GestureDetector(
                      onTap: () => _uploadImage(r),
                      child: _buildImage(r),
                    ),
                    title: Text(r.name),
                    subtitle: Text(r.description ?? 'Sin descripcion'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                            icon: const Icon(Icons.image),
                            onPressed: () => _uploadImage(r),
                            tooltip: 'Subir imagen'),
                        IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () => _edit(r)),
                        IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _delete(r)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

// === PRODUCTS TAB ===
class _ProductsTab extends StatefulWidget {
  const _ProductsTab();
  @override
  State<_ProductsTab> createState() => _ProductsTabState();
}

class _ProductsTabState extends State<_ProductsTab> {
  List<Restaurant> _restaurants = [];
  List<Product> _products = [];
  Restaurant? _selectedRestaurant;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRestaurants();
  }

  Future<void> _loadRestaurants() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      _restaurants = await context.read<AuthService>().api.getRestaurants();
      if (_restaurants.isNotEmpty) {
        _selectedRestaurant = _restaurants.first;
        await _loadProducts();
      }
    } catch (e) {
      _error = getErrorMessage(e);
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _loadProducts() async {
    if (_selectedRestaurant == null) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      _products = await context
          .read<AuthService>()
          .api
          .getProducts(restaurantId: _selectedRestaurant!.id);
    } catch (e) {
      _error = getErrorMessage(e);
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _add() async {
    if (_selectedRestaurant == null) {
      showErrorSnackbar(context, 'Selecciona un restaurante primero');
      return;
    }
    final result = await showDialog<Map<String, dynamic>>(
        context: context, builder: (_) => const _ProductDialog());
    if (result != null) {
      setState(() => _isLoading = true);
      try {
        await context.read<AuthService>().api.createProduct(
            _selectedRestaurant!.id,
            result['name'],
            result['description'],
            result['price']);
        await _loadProducts();
        if (mounted)
          showSuccessSnackbar(context, 'Producto creado exitosamente');
      } catch (e) {
        if (mounted) showErrorSnackbar(context, getErrorMessage(e));
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _edit(Product p) async {
    final result = await showDialog<Map<String, dynamic>>(
        context: context, builder: (_) => _ProductDialog(product: p));
    if (result != null) {
      setState(() => _isLoading = true);
      try {
        await context.read<AuthService>().api.updateProduct(
            p.id,
            result['name'],
            result['description'],
            result['price'],
            result['available']);
        await _loadProducts();
        if (mounted) showSuccessSnackbar(context, 'Producto actualizado');
      } catch (e) {
        if (mounted) showErrorSnackbar(context, getErrorMessage(e));
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _delete(Product p) async {
    final confirm = await showConfirmDialog(context,
        title: 'Eliminar producto',
        message: 'Eliminar "${p.name}"? Esta accion no se puede deshacer.',
        confirmText: 'Eliminar');
    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
        await context.read<AuthService>().api.deleteProduct(p.id);
        await _loadProducts();
        if (mounted) showSuccessSnackbar(context, 'Producto eliminado');
      } catch (e) {
        if (mounted) showErrorSnackbar(context, getErrorMessage(e));
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _uploadImage(Product p) async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (image != null) {
      try {
        final bytes = await File(image.path).readAsBytes();
        final base64Image = base64Encode(bytes);
        await context.read<AuthService>().api.updateProductImage(p.id, base64Image);
        await _loadProducts();
        if (mounted) showSuccessSnackbar(context, 'Imagen actualizada');
      } catch (e) {
        if (mounted) showErrorSnackbar(context, getErrorMessage(e));
      }
    }
  }

  Widget _buildProductImage(Product p) {
    if (p.imageBase64 != null && p.imageBase64!.isNotEmpty) {
      try {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(
            base64Decode(p.imageBase64!),
            width: 50,
            height: 50,
            fit: BoxFit.cover,
          ),
        );
      } catch (_) {}
    }
    return CircleAvatar(
      backgroundColor: p.available ? Colors.green.shade100 : Colors.grey.shade200,
      child: Icon(Icons.fastfood, color: p.available ? Colors.green : Colors.grey),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _restaurants.isEmpty)
      return const Center(child: CircularProgressIndicator());
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: DropdownButtonFormField<Restaurant>(
            value: _selectedRestaurant,
            decoration: const InputDecoration(
                labelText: 'Seleccionar restaurante',
                border: OutlineInputBorder()),
            items: _restaurants
                .map((r) => DropdownMenuItem(value: r, child: Text(r.name)))
                .toList(),
            onChanged: (r) {
              setState(() => _selectedRestaurant = r);
              _loadProducts();
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FilledButton.icon(
              onPressed: _selectedRestaurant != null ? _add : null,
              icon: const Icon(Icons.add),
              label: const Text('Agregar producto')),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadProducts,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _products.length,
                    itemBuilder: (context, i) {
                      final p = _products[i];
                      return Card(
                        child: ListTile(
                          leading: GestureDetector(
                            onTap: () => _uploadImage(p),
                            child: _buildProductImage(p),
                          ),
                          title: Text(p.name),
                          subtitle: Text(
                              '\$${p.price.toStringAsFixed(2)} - ${p.description ?? "Sin descripcion"}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                  icon: const Icon(Icons.image),
                                  onPressed: () => _uploadImage(p),
                                  tooltip: 'Subir imagen'),
                              IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () => _edit(p)),
                              IconButton(
                                  icon: const Icon(Icons.delete,
                                      color: Colors.red),
                                  onPressed: () => _delete(p)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

// === DIALOGS ===
class _RestaurantDialog extends StatefulWidget {
  final Restaurant? restaurant;
  const _RestaurantDialog({this.restaurant});
  @override
  State<_RestaurantDialog> createState() => _RestaurantDialogState();
}

class _RestaurantDialogState extends State<_RestaurantDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late bool _active;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.restaurant?.name ?? '');
    _descCtrl =
        TextEditingController(text: widget.restaurant?.description ?? '');
    _active = widget.restaurant?.active ?? true;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.restaurant == null
          ? 'Nuevo restaurante'
          : 'Editar restaurante'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (v) => v!.isEmpty ? 'Requerido' : null),
            const SizedBox(height: 12),
            TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(labelText: 'Descripcion'),
                maxLines: 2),
            if (widget.restaurant != null) ...[
              const SizedBox(height: 12),
              SwitchListTile(
                  title: const Text('Activo'),
                  value: _active,
                  onChanged: (v) => setState(() => _active = v)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar')),
        FilledButton(
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              Navigator.pop(context, {
                'name': _nameCtrl.text,
                'description': _descCtrl.text.isEmpty ? null : _descCtrl.text,
                'active': _active
              });
            },
            child: const Text('Guardar')),
      ],
    );
  }
}

class _ProductDialog extends StatefulWidget {
  final Product? product;
  const _ProductDialog({this.product});
  @override
  State<_ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<_ProductDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _priceCtrl;
  late bool _available;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.product?.name ?? '');
    _descCtrl = TextEditingController(text: widget.product?.description ?? '');
    _priceCtrl =
        TextEditingController(text: widget.product?.price.toString() ?? '');
    _available = widget.product?.available ?? true;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title:
          Text(widget.product == null ? 'Nuevo producto' : 'Editar producto'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (v) => v!.isEmpty ? 'Requerido' : null),
            const SizedBox(height: 12),
            TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(labelText: 'Descripcion'),
                maxLines: 2),
            const SizedBox(height: 12),
            TextFormField(
                controller: _priceCtrl,
                decoration: const InputDecoration(labelText: 'Precio'),
                keyboardType: TextInputType.number,
                validator: (v) => double.tryParse(v ?? '') == null
                    ? 'Precio invalido'
                    : null),
            if (widget.product != null) ...[
              const SizedBox(height: 12),
              SwitchListTile(
                  title: const Text('Disponible'),
                  value: _available,
                  onChanged: (v) => setState(() => _available = v)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar')),
        FilledButton(
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              Navigator.pop(context, {
                'name': _nameCtrl.text,
                'description': _descCtrl.text.isEmpty ? null : _descCtrl.text,
                'price': double.parse(_priceCtrl.text),
                'available': _available
              });
            },
            child: const Text('Guardar')),
      ],
    );
  }
}
