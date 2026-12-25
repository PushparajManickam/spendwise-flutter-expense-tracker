import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';

/// Keeps the content of a page at a readable width, also on a tablet.
class const PageBody({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
      child: child,
    ),
  );
}

/// Room at the end of a list, so that the add button covers nothing.
const listPadding = EdgeInsets.only(bottom: 96);

/// A heading above a part of a page.
class const SectionTitle(final String text, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSizes.page,
      AppSizes.large,
      AppSizes.page,
      AppSizes.small,
    ),
    child: Semantics(
      header: true,
      child: Text(text, style: context.textStyles.titleMedium),
    ),
  );
}

/// A sheet of paper with rows, and a line between them.
class const Sheet({required final List<Widget> children, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(horizontal: AppSizes.page),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const Divider(),
          child,
        ],
      ],
    ),
  );
}
