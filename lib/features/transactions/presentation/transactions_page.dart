import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/constants/limits.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/accounts/presentation/widgets/account_filter.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_filter.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/features/transactions/presentation/transactions_bloc.dart';
import 'package:spendwise/features/transactions/presentation/widgets/transaction_list.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';
import 'package:spendwise/shared/loading/watch_view.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/date_range.dart';
import 'package:spendwise/shared/widgets/filter_button.dart';
import 'package:spendwise/shared/widgets/loading_view.dart';
import 'package:spendwise/shared/widgets/message_view.dart';
import 'package:spendwise/shared/widgets/page_body.dart';
import 'package:spendwise/shared/widgets/page_buttons.dart';

/// All entries, with search and filters.
///
/// The filters stand in the address of the page. So the dashboard can open
/// it with a filter, and there is one place that says what is filtered. The
/// text of the search is added here.
class const TransactionsPage({
  required final TransactionFilter filter,

  /// The day on the clock, which is the last one that can be chosen.
  required final CalendarDate Function() today,
  super.key,
}) extends StatefulWidget {
  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final _search = TextEditingController();

  /// Keeps the cursor in the search while the page changes between a list and
  /// "nothing found".
  final GlobalKey<State<StatefulWidget>> _headerKey = GlobalKey();

  TransactionFilter get _filter => TransactionFilter(
    text: _search.text,
    accountId: widget.filter.accountId,
    categoryId: widget.filter.categoryId,
    dates: widget.filter.dates,
  );

  @override
  void initState() {
    super.initState();
    _request();
  }

  @override
  void didUpdateWidget(TransactionsPage old) {
    super.didUpdateWidget(old);
    if (old.filter != widget.filter) _request();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _request({int limit = pageSize, bool isTyping = false}) => context
      .read<TransactionsBloc>()
      .add(TransactionsRequested(_filter, limit: limit, isTyping: isTyping));

  void _open({String? account, String? category, DateRange? dates}) =>
      context.go(
        Routes.filteredTransactions(
          account: account,
          category: category,
          from: dates?.from.iso,
          until: dates?.until.iso,
        ),
      );

  void _clear() {
    _search.clear();
    // Without filters in the address, only the text has to go.
    if (widget.filter.isEmpty) {
      _request();
    } else {
      _open();
    }
  }

  Future<void> _chooseDates() async {
    final dates = widget.filter.dates;
    final first = CalendarDate.parse(Limits.firstDate).asDateTime;
    final last = widget.today().asDateTime;
    final initial = dates == null
        ? null
        : (from: dates.from.asDateTime, to: dates.until.addDays(-1).asDateTime);
    final chosen = await showDateRangePicker(
      context: context,
      currentDate: last,
      firstDate: first,
      lastDate: initial != null && initial.to.isAfter(last) ? initial.to : last,
      initialDateRange: initial == null
          ? null
          : DateTimeRange(start: initial.from, end: initial.to),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (chosen == null || !mounted) return;
    _open(
      account: widget.filter.accountId,
      category: widget.filter.categoryId,
      dates: (
        from: CalendarDate.of(chosen.start),
        until: CalendarDate.of(chosen.end).addDays(1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final TransactionFilter(:accountId, :categoryId, :dates) = widget.filter;
    // Part of the list, so that they scroll away on a small screen.
    final header = Padding(
      key: _headerKey,
      padding: const EdgeInsets.fromLTRB(
        AppSizes.page,
        AppSizes.small,
        AppSizes.page,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.small,
        children: [
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: texts.search,
              prefixIcon: const Icon(Icons.search),
            ),
            onChanged: (_) => _request(isTyping: true),
          ),
          Wrap(
            spacing: AppSizes.small,
            children: [
              FilterButton(
                label: texts.dates,
                value: dates == null ? null : formatRange(dates, texts),
                onTap: _chooseDates,
                onRemove: () => _open(account: accountId, category: categoryId),
              ),
              AccountFilter(
                selectedId: accountId,
                onChanged: (id) =>
                    _open(account: id, category: categoryId, dates: dates),
              ),
              CategoryFilter(
                selectedId: categoryId,
                onChanged: (id) =>
                    _open(account: accountId, category: id, dates: dates),
              ),
            ],
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(texts.tabTransactions),
        actions: const [SettingsButton()],
      ),
      body: PageBody(
        child: BlocBuilder<TransactionsBloc, TransactionsState>(
          builder: (context, state) => switch (state.list) {
            Ready(:final value) when value.isNotEmpty => TransactionList(
              header: header,
              items: [
                for (final item in value)
                  (
                    item: item,
                    amount: signedAmount(item.transaction),
                    note: null,
                  ),
              ],
              onEnd: () {
                if (state.hasMore) _request(limit: state.limit + pageSize);
              },
            ),
            final other => ListView(
              padding: listPadding,
              children: [
                header,
                const SizedBox(height: AppSizes.large),
                switch (other) {
                  Loading() => const LoadingView(),
                  LoadFailed() => LoadFailedView(onTryAgain: _request),
                  // "Nothing yet" and "nothing with this filter" are two
                  // different things.
                  Ready() when state.filter.isEmpty => MessageView(
                    title: texts.noEntriesTitle,
                    text: texts.noEntriesText,
                    action: texts.addEntry,
                    onAction: () =>
                        unawaited(context.push(Routes.newTransaction())),
                  ),
                  Ready() => MessageView(
                    title: texts.nothingFoundTitle,
                    text: texts.nothingFoundText,
                    action: texts.clearFilters,
                    onAction: _clear,
                  ),
                },
              ],
            ),
          },
        ),
      ),
    );
  }
}
