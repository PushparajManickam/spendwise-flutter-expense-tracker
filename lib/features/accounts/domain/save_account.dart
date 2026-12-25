import 'package:equatable/equatable.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/typed_text.dart';

/// What the form holds. Nobody types a minus: [owes] says it in words.
final class const AccountDraft({
  final String name = '',
  final AccountType type = AccountType.bank,
  final String amountText = '',
  final bool owes = false,
}) extends Equatable {
  AccountDraft copyWith({
    String? name,
    AccountType? type,
    String? amountText,
    bool? owes,
  }) => AccountDraft(
    name: name ?? this.name,
    type: type ?? this.type,
    amountText: amountText ?? this.amountText,
    owes: owes ?? this.owes,
  );

  @override
  List<Object?> get props => [name, type, amountText, owes];
}

final class const SaveAccount(
  final AccountRepository _repository,
  final Clock _now,
  final String Function() _newId,
) {
  /// An empty amount means that there was nothing at the start.
  ({Money? money, AmountProblem? problem}) _opening(AccountDraft draft) =>
      draft.amountText.trim().isEmpty
      ? (money: Money.zero, problem: null)
      : readAmount(draft.amountText);

  /// All problems at once.
  Set<Enum> check(AccountDraft draft) => {
    ?checkName(draft.name.trim()),
    ?_opening(draft).problem,
  };

  /// [original] is the stored version when an account is edited.
  Future<Result<void>> call(AccountDraft draft, {Account? original}) async {
    final problems = check(draft);
    if (problems.isNotEmpty) return Err(InvalidInput(problems));

    final opening = _opening(draft).money!;
    return await _repository.save(
      Account(
        id: original?.id ?? _newId(),
        name: draft.name.trim(),
        type: draft.type,
        openingBalance: draft.owes ? -opening : opening,
        createdAt: original?.createdAt ?? _now(),
        archivedAt: original?.archivedAt,
      ),
    );
  }
}
