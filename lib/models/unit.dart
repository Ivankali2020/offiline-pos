/// What stock can be counted in, for example Tablet, Strip or Box.
class Unit {
  final int? id;
  final String name;
  final String? createdAt;
  final String? updatedAt;

  Unit({this.id, required this.name, this.createdAt, this.updatedAt});

  factory Unit.fromMap(Map<String, Object?> map) {
    return Unit(
      id: map['id'] as int?,
      name: map['name'] as String,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
