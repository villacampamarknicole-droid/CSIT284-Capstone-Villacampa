import 'package:flutter/material.dart';
import '../models/items.dart';
import '../services/database_service.dart';
import '../widgets/item_card.dart';
import 'add_item_screen.dart';
import 'claimed_items_history.dart';
import 'detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseService _databaseService = DatabaseService();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _statusFilter = 'All'; // 'All', 'Lost', 'Found'
  String _categoryFilter = 'All';

  final List<String> _categories = [
    'All',
    'Electronics',
    'IDs & Cards',
    'Bags',
    'Keys',
    'Clothing',
    'Others',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _statusFilter = 'All';
      _categoryFilter = 'All';
    });
  }

  List<Item> _filterItems(List<Item> items) {
    final q = _searchQuery.trim().toLowerCase();
    return items.where((item) {
      if (item.isClaimed) return false;

      final matchesStatus = _statusFilter == 'All' ||
          item.status.trim().toLowerCase() == _statusFilter.toLowerCase();
      final matchesCategory = _categoryFilter == 'All' ||
          item.category.trim().toLowerCase() == _categoryFilter.toLowerCase();
      final matchesSearch = q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q) ||
          item.location.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q);
      return matchesStatus && matchesCategory && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final hasActiveFilters = _searchQuery.trim().isNotEmpty ||
        _statusFilter != 'All' ||
        _categoryFilter != 'All';

    return Scaffold(
      appBar: AppBar(
        title: const Text('CAMPUS FINDER'),
        actions: [
          IconButton(
            tooltip: 'Claimed Items History',
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ClaimedItemsHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddItemScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Post Item'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search item or location...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: ['All', 'Lost', 'Found'].map((status) {
                final selected = _statusFilter == status;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(status),
                    selected: selected,
                    onSelected: (_) => setState(() => _statusFilter = status),
                  ),
                );
              }).toList(),
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = _categories[index];
                return FilterChip(
                  label: Text(category),
                  selected: _categoryFilter == category,
                  onSelected: (_) => setState(() => _categoryFilter = category),
                );
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Item>>(
              stream: _databaseService.streamItems(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error loading items: ${snapshot.error}'),
                  );
                }

                final activeItems =
                    (snapshot.data ?? []).where((i) => !i.isClaimed).toList();
                final filtered = _filterItems(activeItems);

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          activeItems.isEmpty
                              ? 'No active items posted yet.'
                              : 'No matching items found.',
                        ),
                        if (hasActiveFilters) ...[
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: _resetFilters,
                            child: const Text('Reset Filters'),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 84),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return ItemCard(
                      item: item,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailScreen(item: item),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}