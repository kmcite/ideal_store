import 'dart:async';

import 'package:ideal_store/features/home/current_worth.dart';
import 'package:ideal_store/features/products/product_tile.dart';
import 'package:ideal_store/main.dart';
import 'package:manager_client/manager_client.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  List<Category> categories = [];
  List<Product> products = [];
  List<StreamSubscription> subscriptions = [];
  Category? selectedCategory;
  String searchQuery = '';
  bool isGridView = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    subscriptions.add(client.categories.watch().listen(
          (categories) => setState(() => this.categories = categories),
        ));
    subscriptions.add(client.products.watch().listen(
          (products) => setState(() => this.products = products),
        ));
  }

  @override
  void dispose() {
    subscriptions.forEach((s) => s.cancel());
    _searchController.dispose();
    super.dispose();
  }

  List<Product> get filteredProducts {
    var filtered = products;

    // Filter by category
    if (selectedCategory != null) {
      filtered =
          filtered.where((p) => p.category == selectedCategory!.name).toList();
    }

    // Filter by search query
    if (searchQuery.isNotEmpty) {
      filtered = filtered
          .where((p) =>
              p.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
              p.model.toLowerCase().contains(searchQuery.toLowerCase()))
          .toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final displayProducts = filteredProducts;
    final totalWorth = currentWorth(products);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        title: Text(
          'Product Inventory',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        actions: [
          // Grid/List toggle
          IconButton(
            onPressed: () => setState(() => isGridView = !isGridView),
            icon: Icon(isGridView ? Icons.view_list : Icons.grid_view),
            tooltip: isGridView ? 'List View' : 'Grid View',
          ),
          // Add product button
          IconButton.filledTonal(
            onPressed: () {
              client.products.create(Product());
            },
            icon: Icon(Icons.add_shopping_cart),
            tooltip: 'Add Product',
          ),
          SizedBox(width: 16),
        ],
      ),
      body: Column(
        children: [
          // Header Section with Stats
          Container(
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome to Ideal Store',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 16),
                // Stats Cards
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        context,
                        'Total Products',
                        products.length.toString(),
                        Icons.inventory_2,
                        Colors.blue,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        context,
                        'Total Worth',
                        totalWorth,
                        Icons.attach_money,
                        Colors.green,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        context,
                        'Categories',
                        categories.length.toString(),
                        Icons.category,
                        Colors.orange,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                // Search Bar
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => searchQuery = value),
                  decoration: InputDecoration(
                    hintText: 'Search products by name or model...',
                    prefixIcon: Icon(Icons.search),
                    suffixIcon: searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Category Filter Section
          if (categories.isNotEmpty)
            Container(
              height: 60,
              margin: EdgeInsets.symmetric(vertical: 16),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 16),
                itemCount: categories.length + 1, // +1 for "All" option
                itemBuilder: (context, index) {
                  if (index == 0) {
                    // "All" category
                    return Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: selectedCategory == null,
                        label: Text('All'),
                        onSelected: (_) {
                          setState(() => selectedCategory = null);
                        },
                        avatar: selectedCategory == null
                            ? Icon(Icons.check_circle, size: 18)
                            : Icon(Icons.radio_button_unchecked, size: 18),
                      ),
                    );
                  }

                  final category = categories[index - 1];
                  final isSelected = selectedCategory?.id == category.id;

                  return Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: FilterChip(
                      selected: isSelected,
                      label: Text(category.name),
                      onSelected: (_) {
                        setState(() {
                          selectedCategory = isSelected ? null : category;
                        });
                      },
                      avatar: isSelected
                          ? Icon(Icons.check_circle, size: 18)
                          : Icon(Icons.radio_button_unchecked, size: 18),
                    ),
                  );
                },
              ),
            ),

          // Products Section
          Expanded(
            child: displayProducts.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 80,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        SizedBox(height: 16),
                        Text(
                          searchQuery.isNotEmpty || selectedCategory != null
                              ? 'No products found'
                              : 'No products yet',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w500,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          searchQuery.isNotEmpty || selectedCategory != null
                              ? 'Try adjusting your filters'
                              : 'Add your first product to get started',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                  )
                : isGridView
                    ? GridView.builder(
                        padding: EdgeInsets.all(16),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.75,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: displayProducts.length,
                        itemBuilder: (context, i) {
                          final product = displayProducts[i];
                          return ProductTile(
                            product: product,
                            size: Size.square(200),
                            isGridView: true,
                          );
                        },
                      )
                    : ListView.builder(
                        padding: EdgeInsets.all(16),
                        itemCount: displayProducts.length,
                        itemBuilder: (context, i) {
                          final product = displayProducts[i];
                          return ProductTile(
                            product: product,
                            size: Size(double.infinity, 120),
                            isGridView: false,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
