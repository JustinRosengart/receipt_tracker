class Assignment {
  final int? id;
  final int itemId;
  final int personId;
  final int assignedQuantity;
  final bool isPaid;

  Assignment({
    this.id, 
    required this.itemId, 
    required this.personId, 
    this.assignedQuantity = 1,
    this.isPaid = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'itemId': itemId,
      'personId': personId,
      'assignedQuantity': assignedQuantity,
      'isPaid': isPaid ? 1 : 0,
    };
  }

  factory Assignment.fromMap(Map<String, dynamic> map) {
    return Assignment(
      id: map['id'],
      itemId: map['itemId'],
      personId: map['personId'],
      assignedQuantity: map['assignedQuantity'] ?? 1,
      isPaid: (map['isPaid'] ?? 0) == 1,
    );
  }
}
