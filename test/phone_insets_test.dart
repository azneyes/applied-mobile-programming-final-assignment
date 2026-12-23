// 아이폰에서만 보이던 두 문제: 다이내믹 아일랜드에 제목이 가림, 키보드에 입력 칸이 가림.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mid_project_template/models.dart';
import 'package:mid_project_template/screens/entry_sheet.dart';
import 'package:mid_project_template/view_models/entries_view_model.dart';
import 'package:provider/provider.dart';

import 'fake_entry_repository.dart';

const _t = Tournament(
  id: 5,
  name: '2027 KPA 스카치 더블 페스티벌',
  status: '접수중',
  dDay: '1월 11일 접수 마감',
  startDate: '2027-01-24',
  endDate: '2027-01-24',
  venue: '서울 마포 큐스테이션',
  region: '서울',
  game: '9볼',
  divisions: ['오픈 페어', '혼성 페어', '동호인 페어'],
  entryFee: '팀당 40,000원',
  format: '스카치 더블',
);
final _members = [
  for (var i = 1; i <= 6; i++)
    ClubMember(
      id: i,
      clubId: 1,
      name: '회원$i',
      role: '회원',
      level: 'B급',
      joined: '2024-01',
    ),
];

Future<void> _openSheet(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(402, 874);
  tester.view.padding = const FakeViewPadding(top: 62, bottom: 34);
  tester.view.viewPadding = const FakeViewPadding(top: 62, bottom: 34);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => EntriesViewModel(FakeEntryRepository()),
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => EntrySheet.show(
              context,
              _t,
              loadPartners: () async => _members,
            ),
            child: const Text('열기'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('열기'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('시트 제목이 상태 표시줄 · 다이내믹 아일랜드에 가리지 않는다', (tester) async {
    await _openSheet(tester);
    expect(
      tester.getTopLeft(find.byType(BottomSheet)).dy,
      greaterThanOrEqualTo(62),
    );
  });

  testWidgets('키보드가 올라오면 별명 칸이 키보드 위에 보인다', (tester) async {
    await _openSheet(tester);
    // 칸이 화면 아래쪽(키보드가 덮을 자리)에 보일 만큼만 조금 올린다
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.byType(EditableText)).dy,
      greaterThan(874 - 336),
    );
    await tester.tap(find.byType(TextFormField));
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.byType(EditableText)).dy,
      lessThanOrEqualTo(874 - 336),
    );
  });
}
