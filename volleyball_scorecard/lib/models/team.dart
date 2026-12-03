class Team {
  final String id;
  final String name;
  final DateTime createdAt;

  const Team({required this.id, required this.name, required this.createdAt});

  Map<String, Object> toJson() {
    return {'id': id, 'name': name, 'createdAt': createdAt.toIso8601String()};
  }

  factory Team.fromJson(Map<String, dynamic> json) {
    return Team(
      id: json['id'] as String,
      name: json['name'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
