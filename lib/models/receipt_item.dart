class ReceiptItem {
  final int? id;
  final int receiptId;
  final String name;
  final double price;
  final int quantity;

  ReceiptItem({this.id, required this.receiptId, required this.name, required this.price, this.quantity = 1});

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'receiptId': receiptId,
      'name': name,
      'price': price,
      'quantity': quantity,
    };
  }

  factory ReceiptItem.fromMap(Map<String, dynamic> map) {
    return ReceiptItem(
      id: map['id'],
      receiptId: map['receiptId'],
      name: map['name'],
      price: map['price'],
      quantity: map['quantity'] ?? 1,
    );
  }
}
