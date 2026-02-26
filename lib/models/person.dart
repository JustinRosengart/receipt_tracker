class Person {
  final int? id;
  final String name;
  final String? groupName;
  final double balance; // "Guthaben"

  Person({
    this.id, 
    required this.name, 
    this.groupName,
    this.balance = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'groupName': groupName,
      'balance': balance,
    };
  }

  factory Person.fromMap(Map<String, dynamic> map) {
    return Person(
      id: map['id'],
      name: map['name'],
      groupName: map['groupName'],
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Person copyWith({
    int? id,
    String? name,
    String? groupName,
    double? balance,
  }) {
    return Person(
      id: id ?? this.id,
      name: name ?? this.name,
      groupName: groupName ?? this.groupName,
      balance: balance ?? this.balance,
    );
  }
}
