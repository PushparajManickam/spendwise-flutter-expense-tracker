import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/failure_text.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/shared/forms/draft_cubit.dart';
import 'package:spendwise/shared/loading/watch_view.dart';
import 'package:spendwise/shared/widgets/ask_before.dart';
import 'package:spendwise/shared/widgets/loading_view.dart';
import 'package:spendwise/shared/widgets/message_view.dart';
import 'package:spendwise/shared/widgets/page_body.dart';
import 'package:spendwise/shared/widgets/show_message.dart';

/// The page around the fields of a form.
///
/// It closes after saving, explains a failure, and asks before typed text is
/// thrown away.
class const DraftForm<C extends DraftCubit<D>, D extends Object>({
  required final String title,
  required final List<Widget> Function(
    BuildContext context,
    DraftState<D> state,
  )
  fields,

  /// More actions than "Save", for example "Delete".
  final List<Widget> Function(BuildContext context, DraftState<D> state)?
  actions,

  /// Instead of closing the page.
  final void Function(BuildContext context)? onDeleted,
  super.key,
}) extends StatelessWidget {
  Future<void> _askToLeave(BuildContext context) async {
    final leave = await askBefore(
      context,
      title: context.texts.discardTitle,
      text: context.texts.discardText,
      action: context.texts.discard,
    );
    if (leave && context.mounted) closePage(context);
  }

  void _onState(BuildContext context, DraftState<D> state) {
    if (state.failure case final failure?) {
      showMessage(context, failureText(failure, context.texts));
    } else if (state.status == DraftStatus.deleted && onDeleted != null) {
      onDeleted!(context);
    } else if (state.isDone) {
      closePage(context);
    }
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<C, DraftState<D>>(
    // Correcting a field changes the problems, but that is no news.
    listenWhen: (old, now) =>
        old.status != now.status ||
        old.failure == null &&
            now.failure != null &&
            now.failure is! InvalidInput,
    listener: _onState,
    builder: (context, state) {
      final texts = context.texts;
      final isOpen = state.draft != null;
      return PopScope(
        canPop: !state.isChanged || state.isDone,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_askToLeave(context));
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(title),
            actions: [
              if (isOpen) ...[
                ...?actions?.call(context, state),
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSizes.small,
                    end: AppSizes.medium,
                  ),
                  child: FilledButton(
                    onPressed: state.status == DraftStatus.editing
                        ? () => context.read<C>().submit()
                        : null,
                    child: Text(texts.save),
                  ),
                ),
              ],
            ],
          ),
          body: switch (state.status) {
            DraftStatus.loading => const LoadingView(),
            DraftStatus.loadFailed => LoadFailedView(
              onTryAgain: context.read<C>().tryAgain,
            ),
            DraftStatus.missing => MessageView(
              title: texts.missingTitle,
              text: texts.missingText,
              action: texts.goBack,
              onAction: () => closePage(context),
              isProblem: true,
            ),
            _ => PageBody(
              child: SingleChildScrollView(
                // A new round gets new fields, so the old text is gone.
                key: ValueKey(state.round),
                padding: const EdgeInsets.all(AppSizes.page),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSizes.medium,
                  children: fields(context, state),
                ),
              ),
            ),
          },
        ),
      );
    },
  );
}

/// Back to the page below. A page that was opened by its address has none.
void closePage(BuildContext context) =>
    context.canPop() ? context.pop() : context.go(Routes.home);
