import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/categories/domain/archive_category.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/domain/category_repository.dart';
import 'package:spendwise/features/categories/domain/save_category.dart';
import 'package:spendwise/shared/forms/draft_cubit.dart';
import 'package:spendwise/shared/models/used_by.dart';

/// Adds or edits a category. Without an id it is a new one of [_newKind].
class CategoryFormCubit(
  final CategoryRepository _repository,
  final SaveCategory _save,
  final ArchiveCategory _archive, {
  final String? _id,
  final CategoryKind _newKind = CategoryKind.expense,
}) extends DraftCubit<CategoryDraft> {
  Category? _original;
  bool _isUsed = true;

  /// What has to be ended before it can be archived.
  List<UsedBy> usedBy = const [];

  bool get isNew => _id == null;
  bool get isArchived => _original?.isArchived ?? false;

  /// A category with entries can only be archived.
  bool get canDelete => !_isUsed;

  @override
  Future<CategoryDraft?> load() async {
    final id = _id;
    if (id == null) {
      return CategoryDraft(kind: _newKind, icon: 'other', color: 'blue');
    }
    final original = (await _repository.all())
        .where((category) => category.id == id)
        .firstOrNull;
    // Nobody can edit the categories of the app.
    if (original == null || original.isBuiltIn) return null;
    _original = original;
    _isUsed = await _repository.isUsed(id);
    usedBy = await _repository.usedBy(id);
    return CategoryDraft(
      kind: original.kind,
      icon: original.icon,
      color: original.color,
      name: original.name,
    );
  }

  @override
  Set<Enum> check(CategoryDraft draft) => _save.check(draft);

  @override
  Future<Result<void>> save(CategoryDraft draft) =>
      _save(draft, original: _original);

  /// Hides the category from forms, or brings it back.
  Future<void> toggleArchived() => run(() => _archive(_original!));

  Future<void> delete() =>
      run(() => _repository.delete(_id!), done: DraftStatus.deleted);
}
