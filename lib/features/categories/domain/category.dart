import 'package:equatable/equatable.dart';
import 'package:spendwise/core/constants/built_in_categories.dart';
import 'package:spendwise/shared/models/money.dart';

enum CategoryKind { income, expense }

/// What a list needs to draw a category.
typedef CategoryLook = ({String name, String icon, String color});

/// What an entry was for.
final class const Category({
  required final String id,
  required final CategoryKind kind,
  required final String name,

  /// Names from a fixed set. The screen knows the picture and the shade.
  required final String icon,
  required final String color,
  required final DateTime createdAt,
  final DateTime? archivedAt,
}) extends Equatable {
  bool get isArchived => archivedAt != null;

  /// Belongs to the app, so nobody can change it.
  bool get isBuiltIn => id == correctionIncomeId || id == correctionExpenseId;

  CategoryLook get look => (name: name, icon: icon, color: color);

  Category withArchivedAt(DateTime? archivedAt) => Category(
    id: id,
    kind: kind,
    name: name,
    icon: icon,
    color: color,
    createdAt: createdAt,
    archivedAt: archivedAt,
  );

  @override
  List<Object?> get props => [
    id,
    kind,
    name,
    icon,
    color,
    createdAt,
    archivedAt,
  ];
}

/// What a category earned or cost in some period.
typedef CategoryTotal = ({Category category, Money amount});
