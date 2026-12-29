import 'package:get/get.dart';

class Payment {
  final int? id;
  final String name;
  final String? note;
  final bool isPublished;

  /// The money in the drawer. There is exactly one such method, and it cannot be
  /// changed or deleted.
  final bool isCash;
  final String? createdAt;
  final String? updatedAt;

  Payment({
    this.id,
    required this.name,
    this.note,
    required this.isPublished,
    this.isCash = false,
    this.createdAt,
    this.updatedAt,
  });

  /// The name to show. The one of the cash method is fixed, so the app translates
  /// it.
  String get label => isCash ? 'cash'.tr : name;

  /// Whether [name] means the cash method, in any language of the app.
  static bool isCashName(String name) => Get.translations.values.any(
    (texts) => texts['cash']?.toLowerCase() == name.trim().toLowerCase(),
  );

  /// The [label] of the method called [name], which is all that expenses store.
  static String labelOf(String name) => isCashName(name) ? 'cash'.tr : name;

  factory Payment.fromMap(Map<String, Object?> map) {
    return Payment(
      id: map['id'] as int?,
      name: map['name'] as String,
      note: map['note'] as String?,
      isPublished: ((map['is_published'] as num?)?.toInt() ?? 0) == 1,
      isCash: ((map['is_cash'] as num?)?.toInt() ?? 0) == 1,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'note': note,
      'is_published': isPublished ? 1 : 0,
      'is_cash': isCash ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
