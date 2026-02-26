class Person {
  final int? id;
  final String name;
  final String? groupName;

  Person({this.id, required this.name, this.groupName});

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'groupName': groupName,
    };
  }

  factory Person.fromMap(Map<String, dynamic> map) {
    return Person(
      id: map['id'],
      name: map['name'],
      groupName: map['groupName'],
    );
  }
}
