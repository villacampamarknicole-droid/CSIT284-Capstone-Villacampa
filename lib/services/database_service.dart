import 'package:firebase_database/firebase_database.dart';
import '../models/items.dart';

class DatabaseService {
  final DatabaseReference _itemsRef = FirebaseDatabase.instance.ref('items');

  Future<void> addItem(Item item) async {
    final newRef = _itemsRef.push();
    final itemId =
        newRef.key ?? DateTime.now().millisecondsSinceEpoch.toString();

    final itemToSave = item.copyWith(
      id: itemId,
      imageUrl: item.imageUrl?.trim() ?? '',
    );

    await newRef.set(itemToSave.toMap());
  }

  Future<void> updateItem(Item item) async {
    final cleanId = item.id.trim();
    if (cleanId.isEmpty) return;

    final itemToSave = item.copyWith(
      imageUrl: item.imageUrl?.trim() ?? '',
    );

    await _itemsRef.child(cleanId).update(itemToSave.toMap());
  }

  Stream<List<Item>> streamItems() {
    return _itemsRef.onValue.map((event) {
      final value = event.snapshot.value;
      if (value == null) return <Item>[];

      final list = <Item>[];

      if (value is Map) {
        value.forEach((key, entry) {
          if (entry is Map) {
            list.add(Item.fromMap(entry, fallbackId: key.toString()));
          }
        });
      } else if (value is List) {
        for (var i = 0; i < value.length; i++) {
          final entry = value[i];
          if (entry is Map) {
            list.add(Item.fromMap(entry, fallbackId: i.toString()));
          }
        }
      }

      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<Item>> watchClaimedItems() {
    return streamItems().map(
      (items) => items.where((item) => item.isClaimed).toList(),
    );
  }

  Future<void> markAsClaimed(Item item, {required String claimedBy}) async {
    final cleanId = item.id.trim();
    if (cleanId.isEmpty) return;

    final now = DateTime.now();
    await _itemsRef.child(cleanId).update({
      'isClaimed': true,
      'claimedBy': claimedBy.trim(),
      'claimedAt': now.toIso8601String(),
    });
  }

  Future<void> markAsUnclaimed(Item item) async {
    final cleanId = item.id.trim();
    if (cleanId.isEmpty) return;

    await _itemsRef.child(cleanId).update({
      'isClaimed': false,
      'claimedBy': null,
      'claimedAt': null,
    });
  }

  Future<void> toggleClaimed(Item item) async {
    if (item.isClaimed) {
      await markAsUnclaimed(item);
    } else {
      await markAsClaimed(item, claimedBy: 'Verified on Campus');
    }
  }

  Future<void> deleteItem(Item item) async {
    final cleanId = item.id.trim();
    if (cleanId.isEmpty) return;

    await _itemsRef.child(cleanId).remove();
  }
}