class Receipt {
  final int? id;
  final DateTime date;
  final String shopName;
  final double totalAmount;
  final String? imagePath;

  Receipt({this.id, required this.date, required this.shopName, required this.totalAmount, this.imagePath});

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'shopName': shopName,
      'totalAmount': totalAmount,
      'imagePath': imagePath,
    };
  }

  factory Receipt.fromMap(Map<String, dynamic> map) {
    return Receipt(
      id: map['id'],
      date: DateTime.parse(map['date']),
      shopName: map['shopName'],
      totalAmount: map['totalAmount'],
      imagePath: map['imagePath'],
    );
  }
}
