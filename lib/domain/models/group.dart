class LoyaltyGroup {
  final String id; // The category name is the unique identifier
  final int order; // Ordering index

  const LoyaltyGroup({
    required this.id,
    required this.order,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'order': order,
    };
  }

  factory LoyaltyGroup.fromMap(Map<String, dynamic> map) {
    return LoyaltyGroup(
      id: map['id'] as String,
      order: map['order'] as int? ?? 0,
    );
  }

  LoyaltyGroup copyWith({
    String? id,
    int? order,
  }) {
    return LoyaltyGroup(
      id: id ?? this.id,
      order: order ?? this.order,
    );
  }
}
