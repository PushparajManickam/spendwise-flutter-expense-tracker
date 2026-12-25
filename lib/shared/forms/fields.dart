import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/constants/limits.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/l10n/app_localizations.dart';
import 'package:spendwise/shared/forms/draft_cubit.dart';
import 'package:spendwise/shared/models/typed_text.dart';

String? amountError(Set<Enum> problems, AppLocalizations texts) =>
    switch (problems.whereType<AmountProblem>().firstOrNull) {
      AmountProblem.missing => texts.amountMissing,
      AmountProblem.invalid => texts.amountInvalid,
      AmountProblem.tooLarge => texts.amountTooLarge,
      null => null,
    };

/// The text beside a name. The database is the one that finds a second name.
String? nameError(DraftState<Object> state, AppLocalizations texts) =>
    switch (state.problems.whereType<NameProblem>().firstOrNull) {
      NameProblem.missing => texts.nameMissing,
      NameProblem.tooLong => texts.nameTooLong(Limits.nameLength),
      null => switch (state.failure) {
        AlreadyExists() => texts.failureAlreadyExists,
        _ => null,
      },
    };

class const NameField({
  required final String first,
  required final String? error,
  required final ValueChanged<String> onChanged,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TextFormField(
    initialValue: first,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(
      labelText: context.texts.name,
      errorText: error,
      errorMaxLines: 3,
    ),
    onChanged: onChanged,
  );
}

/// An amount as a person types it. The text is checked when it is saved, so
/// nothing disappears while typing.
class const AmountField({
  required final String label,
  required final String first,
  required final String? error,
  required final ValueChanged<String> onChanged,
  final String? hint,
  final bool autofocus = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TextFormField(
    initialValue: first,
    autofocus: autofocus,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    style: context.textStyles.titleLarge,
    decoration: InputDecoration(
      labelText: label,
      helperText: hint,
      helperMaxLines: 5,
      prefixText: '₹ ',
      errorText: error,
      errorMaxLines: 3,
    ),
    onChanged: onChanged,
  );
}

/// One of a few options, all visible at once.
class const ChoiceField<T>({
  required final String label,
  required final T value,
  required final List<(T, String)> options,
  required final ValueChanged<T> onChanged,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: context.textStyles.titleSmall),
      Wrap(
        spacing: AppSizes.small,
        runSpacing: AppSizes.small / 2,
        children: [
          for (final (option, name) in options)
            ChoiceChip(
              label: Text(name),
              selected: option == value,
              onSelected: (_) => onChanged(option),
            ),
        ],
      ),
    ],
  );
}

/// Looks like a text field, but a tap opens a list or a calendar.
class const PickField({
  required final String label,
  required final String? value,
  required final VoidCallback onTap,
  final Widget? leading,
  final String? error,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      borderRadius: const BorderRadius.all(
        Radius.circular(AppSizes.controlCorner),
      ),
      onTap: onTap,
      child: InputDecorator(
        isEmpty: value == null,
        decoration: InputDecoration(
          labelText: label,
          errorText: error,
          errorMaxLines: 3,
          prefixIcon: value == null || leading == null
              ? null
              : Padding(
                  padding: const EdgeInsets.all(AppSizes.small),
                  child: leading,
                ),
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: value == null ? null : Text(value!),
      ),
    ),
  );
}

/// "I have" or "I owe". So nobody has to type a minus.
class const OwesField({
  required final bool owes,
  required final ValueChanged<bool> onChanged,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChoiceField(
    label: context.texts.owesTitle,
    value: owes,
    options: [(false, context.texts.owesNo), (true, context.texts.owesYes)],
    onChanged: onChanged,
  );
}
