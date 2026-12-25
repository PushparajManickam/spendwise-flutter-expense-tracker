import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';
import 'package:spendwise/shared/widgets/loading_view.dart';
import 'package:spendwise/shared/widgets/message_view.dart';

/// Shows the state of a [WatchCubit]. So no page can forget one of them.
class const WatchView<C extends WatchCubit<T>, T>({
  required final Widget Function(BuildContext context, T value) builder,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocBuilder<C, Load<T>>(
    builder: (context, state) => switch (state) {
      Loading() => const LoadingView(),
      LoadFailed() => LoadFailedView(
        onTryAgain: () => context.read<C>().tryAgain(),
      ),
      Ready(:final value) => builder(context, value),
    },
  );
}

class const LoadFailedView({required final VoidCallback onTryAgain, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MessageView(
    title: context.texts.loadFailedTitle,
    text: context.texts.loadFailedText,
    action: context.texts.tryAgain,
    onAction: onTryAgain,
    isProblem: true,
  );
}
