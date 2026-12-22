import 'package:flutter_test/flutter_test.dart';
import 'package:mid_project_template/api.dart';
import 'package:mid_project_template/models.dart';
import 'package:mid_project_template/view_models/entries_view_model.dart';

import 'fake_entry_repository.dart';

const _draft = Entry(
  tournamentId: 5,
  tournamentName: '테스트 스카치 더블',
  division: '오픈 페어',
  nickname: '큐대장',
  partnerName: '회원 나',
  createdAt: '2026-12-23',
);

void main() {
  test('신청 저장에 성공하면 모든 화면이 볼 목록에 들어가고 알림이 간다', () async {
    final vm = EntriesViewModel(FakeEntryRepository());
    await vm.load();
    var notified = 0;
    vm.addListener(() => notified++);

    final saved = await vm.submit(_draft);

    expect(saved.id, isNotNull);
    expect(vm.entryFor(5)?.team, '큐대장 + 회원 나');
    expect(vm.entryFor(1), isNull);
    expect(notified, 1);
  });

  test('저장에 실패하면 신청한 것으로 보이지 않고, 다시 시도하면 저장된다', () async {
    final repo = FakeEntryRepository()..failCreate = true;
    final vm = EntriesViewModel(repo);
    await vm.load();

    await expectLater(vm.submit(_draft), throwsA(isA<ApiException>()));
    expect(vm.entries, isEmpty);

    repo.failCreate = false;
    await vm.submit(_draft);
    expect(vm.entries, hasLength(1));
  });

  test('같은 대회를 다시 저장해도 신청은 한 건이다', () async {
    final vm = EntriesViewModel(FakeEntryRepository());
    await vm.load();
    await vm.submit(_draft);
    await vm.submit(_draft);
    expect(vm.entries, hasLength(1));
  });

  test('불러오기 실패 → 오류 상태 → 다시 불러오면 정상', () async {
    final repo = FakeEntryRepository()..failFetch = true;
    final vm = EntriesViewModel(repo);
    await vm.load();
    expect(vm.status, EntriesStatus.error);
    expect(vm.errorMessage, isNotEmpty);

    repo.failFetch = false;
    await vm.load();
    expect(vm.status, EntriesStatus.ready);
  });

  test('Entry는 JSON으로 바꿨다 되돌려도 같다', () {
    final back = Entry.fromJson({'id': 7, ..._draft.toJson()});
    expect(back?.id, 7);
    expect(back?.team, _draft.team);
    expect(Entry.fromJson({'id': 'x'}), isNull);
  });
}
