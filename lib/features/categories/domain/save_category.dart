import 'package:equatable/equatable.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/domain/category_repository.dart';
import 'package:spendwise/shared/models/typed_text.dart';

/// What the form holds.
final class const CategoryDraft({
  required final CategoryKind kind,
  required final String icon,
  required final String color,
  final String name = '',
}) extends Equatable {
  CategoryDraft copyWith({String? name, String? icon, String? color}) =>
      CategoryDraft(
        kind: kind,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        color: color ?? this.color,
      );

  @override
  List<Object?> get props => [kind, icon, color, name];
}

/// Checks the name, and protects the categories of the app.
final class const SaveCategory(
  final CategoryRepository _repository,
  final Clock _now,
  final String Function() _newId,
) {
  /// [original] is the stored version when a category is edited. Its kind
  /// stays.
  Future<Result<void>> call(CategoryDraft draft, {Category? original}) async {
    if (original?.isBuiltIn ?? false) return const Err(StillInUse());
    final name = draft.name.trim();
    if (checkName(name) case final problem?) {
      return Err(InvalidInput({problem}));
    }
    return await _repository.save(
      Category(
        id: original?.id ?? _newId(),
        kind: original?.kind ?? draft.kind,
        name: name,
        icon: draft.icon,
        color: draft.color,
        createdAt: original?.createdAt ?? _now(),
        archivedAt: original?.archivedAt,
      ),
    );
  }
}
