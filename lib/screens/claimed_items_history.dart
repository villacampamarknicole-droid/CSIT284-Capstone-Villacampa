import 'package:flutter/material.dart';
import '../models/items.dart';
import '../services/database_service.dart';
import '../widgets/item_card.dart';
import 'detail_screen.dart';

class ClaimedItemsHistoryScreen extends StatelessWidget {
  const ClaimedItemsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final databaseService = DatabaseService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Claimed Items History'),
      ),
      body: StreamBuilder<List<Item>>(
        stream: databaseService.watchClaimedItems(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading claimed items: ${snapshot.error}'),
            );
          }

          final claimedItems = snapshot.data ?? [];
          if (claimedItems.isEmpty) {
            return const Center(
              child: Text('No claimed items in history yet.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: claimedItems.length,
            itemBuilder: (context, index) {
              final item = claimedItems[index];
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
    );
  }
}