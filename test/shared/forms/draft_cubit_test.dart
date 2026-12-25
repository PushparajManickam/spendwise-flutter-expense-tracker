import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/shared/forms/draft_cubit.dart';
import 'package:spendwise/shared/models/typed_text.dart';

/// A form with one text that must not be empty.
class _Form extends DraftCubit<String> {
  final saved = <String>[];
  Completer<Result<void>> answer = Completer();

  bool isDamaged = false;
  bool isBroken = false;

  @override
  Future<String?> load() async {
    if (isDamaged) throw StateError('damaged');
    return '';
  }

  @override
  Set<Enum> check(String draft) => {?checkName(draft)};

  @override
  Future<Result<void>> save(String draft) {
    if (isBroken) throw StateError('broken');
    if (check(draft).isNotEmpty) {
      return Future.syncValue(Err(InvalidInput(check(draft))));
    }
    saved.add(draft);
    return answer.future;
  }
}

void main() {
  late _Form form;
  setUp(() async {
    form = _Form();
    await pumpEventQueue();
  });
  tearDown(() => form.close());

  test('nothing is wrong before the first try to save', () async {
    form
      ..change('a')
      ..change('');
    expect(form.state.problems, isEmpty);
    await form.submit();
    expect(form.state.problems, {NameProblem.missing});
    form.change('a');
    expect(form.state.problems, isEmpty);
  });

  test('W6: while saving, a second tap and more typing do nothing', () async {
    form.change('a');
    final first = form.submit();
    await form.submit();
    form.change('b');
    expect(form.state.status, DraftStatus.saving);
    form.answer.complete(const Ok(null));
    await first;
    expect(form.saved, ['a']);
    expect(form.state.status, DraftStatus.saved);
    expect(form.state.draft, 'a');
  });

  test('W6: after a failure, the text is there and can be saved', () async {
    form.change('a');
    form.answer.complete(const Err(StorageFull()));
    await form.submit();
    expect(form.state.failure, isA<StorageFull>());
    expect((form.state.status, form.state.draft), (DraftStatus.editing, 'a'));
    form.answer = Completer()..complete(const Ok(null));
    await form.submit();
    expect(form.state.status, DraftStatus.saved);
  });

  test('B1: "and add another" never looks finished in between', () async {
    final seen = <DraftStatus>[];
    final sub = form.stream.listen((state) => seen.add(state.status));
    form.change('a');
    form.answer.complete(const Ok(null));
    await form.submit(then: '');
    expect(seen, isNot(contains(DraftStatus.saved)));
    expect((form.state.round, form.state.isChanged), (1, false));
    await sub.cancel();
  });

  test('W8: a problem while reading is reported, and can be retried', () async {
    final before = FlutterError.onError;
    final reported = <Object>[];
    FlutterError.onError = (details) => reported.add(details.exception);
    addTearDown(() => FlutterError.onError = before);
    form
      ..isDamaged = true
      ..tryAgain();
    await pumpEventQueue();
    expect(form.state.status, DraftStatus.loadFailed);
    expect(reported, hasLength(1));
    form
      ..isDamaged = false
      ..tryAgain();
    await pumpEventQueue();
    expect(form.state.status, DraftStatus.editing);
  });

  test('W6: an unexpected error while saving keeps the form usable', () async {
    final before = FlutterError.onError;
    final reported = <Object>[];
    FlutterError.onError = (details) => reported.add(details.exception);
    addTearDown(() => FlutterError.onError = before);
    form
      ..change('a')
      ..isBroken = true;
    await form.submit().onError((_, _) {});
    expect((form.state.status, form.state.draft), (DraftStatus.editing, 'a'));
    expect(form.state.failure, isA<StorageFailed>());
    expect(reported, hasLength(1));
  });

  test('a form that is closed while saving stays silent', () async {
    form.change('a');
    final saving = form.submit();
    await form.close();
    form.answer.complete(const Ok(null));
    await saving;
  });
}
