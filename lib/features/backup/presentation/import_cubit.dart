import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/services/file_dialog.dart';
import 'package:spendwise/features/backup/domain/entry_exchange.dart';
import 'package:spendwise/features/backup/domain/entry_table.dart';

final class const ImportState({
  final bool isBusy = false,
  final ImportPreview? preview,
  final ImportChoice choice = (withDuplicates: false, withNew: false),
  final Failure? failure,

  /// How many entries were added. Then everything is done.
  final int? added,
}) extends Equatable {
  int get chosen => preview == null ? 0 : chosenRows(preview!, choice).length;

  @override
  List<Object?> get props => [isBusy, preview, choice, failure, added];
}

/// Choose a file, look at what it would add, and add it.
class ImportCubit(final EntryExchange _exchange, final FileDialog _files)
    extends Cubit<ImportState> {
  this : super(const ImportState());

  Future<void> choose() async {
    if (state.isBusy) return;
    emit(const ImportState(isBusy: true));
    final chosen = await _files.open();
    final next = switch (chosen) {
      Err(:final failure) => ImportState(failure: failure),
      Ok(value: null) => const ImportState(),
      Ok(value: final file?) => switch (await _exchange.read(file)) {
        Ok(value: final preview) => ImportState(preview: preview),
        Err(:final failure) => ImportState(failure: failure),
      },
    };
    if (chosen case Ok(value: final file?) when file.existsSync()) {
      await file.delete();
    }
    if (!isClosed) emit(next);
  }

  void change(ImportChoice choice) =>
      emit(ImportState(preview: state.preview, choice: choice));

  Future<void> add() async {
    final ImportState(:preview, :choice, :isBusy) = state;
    if (preview == null || isBusy) return;
    emit(ImportState(isBusy: true, preview: preview, choice: choice));
    final result = await _exchange.add(preview, choice);
    if (isClosed) return;
    emit(switch (result) {
      Ok(value: final count) => ImportState(added: count),
      Err(:final failure) => ImportState(
        preview: preview,
        choice: choice,
        failure: failure,
      ),
    });
  }
}
