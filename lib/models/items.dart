class Item {
  final String id;
  final String title;
  final String description;
  final String category;
  final String location;
  final String contact;
  final String status; // 'Lost' or 'Found'
  final bool isClaimed;
  final String? claimedBy;
  final DateTime? claimedAt;
  final String? imageUrl;
  final DateTime createdAt;

  Item({
    required this.id,
    required this.title,
    this.description = '',
    required this.category,
    required this.location,
    required this.contact,
    this.status = 'Lost',
    this.isClaimed = false,
    this.claimedBy,
    this.claimedAt,
    this.imageUrl,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Item copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    String? location,
    String? contact,
    String? status,
    bool? isClaimed,
    String? claimedBy,
    bool clearClaimedBy = false,
    DateTime? claimedAt,
    bool clearClaimedAt = false,
    String? imageUrl,
    DateTime? createdAt,
  }) {
    return Item(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      location: location ?? this.location,
      contact: contact ?? this.contact,
      status: status ?? this.status,
      isClaimed: isClaimed ?? this.isClaimed,
      claimedBy: clearClaimedBy ? null : (claimedBy ?? this.claimedBy),
      claimedAt: clearClaimedAt ? null : (claimedAt ?? this.claimedAt),
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'location': location,
      'contact': contact,
      'status': status,
      'isClaimed': isClaimed,
      'claimedBy': claimedBy,
      'claimedAt': claimedAt?.toIso8601String(),
      'imageUrl': imageUrl,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Item.fromMap(Map<dynamic, dynamic> map, {String? fallbackId}) {
    final rawId = map['id']?.toString().trim() ?? '';
    final resolvedId = rawId.isNotEmpty ? rawId : (fallbackId?.trim() ?? '');
    final rawDate = map['createdAt']?.toString();
    final rawClaimedDate = map['claimedAt']?.toString();
    final claimed = map['isClaimed'] == true;

    return Item(
      id: resolvedId,
      title: (map['title'] ?? 'Untitled Item').toString(),
      description: (map['description'] ?? '').toString(),
      category: (map['category'] ?? 'Others').toString(),
      location: (map['location'] ?? 'Campus').toString(),
      contact: (map['contact'] ?? '').toString(),
      status: (map['status'] ?? 'Lost').toString(),
      isClaimed: claimed,
      claimedBy: claimed ? map['claimedBy']?.toString() : null,
      claimedAt:
          claimed && rawClaimedDate != null ? DateTime.tryParse(rawClaimedDate) : null,
      imageUrl: map['imageUrl']?.toString(),
      createdAt: rawDate != null
          ? (DateTime.tryParse(rawDate) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}