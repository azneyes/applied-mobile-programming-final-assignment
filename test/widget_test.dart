// 3상태(로딩·오류·빈) + 화면 흐름(push · tab · modal) + 적응형(600dp · 840dp) 위젯 테스트.
// 네트워크를 쓰지 않도록 화면에 가짜 loader를 넣는다 → json-server 없이 `flutter test`가 돈다.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:mid_project_template/main.dart';
import 'package:mid_project_template/models.dart';
import 'package:mid_project_template/screens/club_screen.dart';
import 'package:mid_project_template/screens/dark_pattern_screen.dart';
import 'package:mid_project_template/screens/entry_sheet.dart';
import 'package:mid_project_template/screens/tournaments_screen.dart';
import 'package:mid_project_template/view_models/entries_view_model.dart';
import 'package:mid_project_template/view_models/menu_view_model.dart';
import 'package:mid_project_template/widgets.dart';

import 'fake_entry_repository.dart';

const _open = Tournament(
  id: 1,
  name: '테스트 9볼 오픈',
  status: '접수중',
  dDay: '접수 마감 D-5',
  startDate: '2026-11-14',
  endDate: '2026-11-16',
  venue: '테스트 아레나',
  region: '서울',
  game: '9볼',
  divisions: ['남자 오픈', '아마추어'],
  entryFee: '50,000원',
);

const _live = Tournament(
  id: 2,
  name: '테스트 10볼 챔피언십',
  status: '진행중',
  dDay: '오늘 8강 진행',
  startDate: '2026-10-28',
  endDate: '2026-10-30',
  venue: '테스트 센터',
  region: '부산',
  game: '10볼',
);

const _doubles = Tournament(
  id: 5,
  name: '테스트 스카치 더블',
  status: '접수중',
  dDay: '접수 마감 D-9',
  startDate: '2026-11-22',
  endDate: '2026-11-22',
  venue: '테스트 큐스테이션',
  region: '서울',
  game: '9볼',
  divisions: ['오픈 페어'],
  entryFee: '팀당 40,000원',
  format: '스카치 더블',
);

const _members = [
  ClubMember(
    id: 2,
    clubId: 1,
    name: '회원 가',
    role: '회장',
    level: 'A급',
    joined: '2019-05',
  ),
  ClubMember(
    id: 3,
    clubId: 1,
    name: '회원 나',
    role: '회원',
    level: 'B급',
    joined: '2024-01',
  ),
];

const _club = Club(
  id: 1,
  name: '테스트 큐클럽',
  region: '서울',
  meeting: '매주 수 19:00',
  place: '테스트 아레나',
  founded: '2019',
  intro: '테스트 동호회',
);

const _bracket = [
  BracketMatch(
    id: 1,
    round: '8강',
    table: '1번 테이블',
    time: '14:00',
    playerA: '선수 가',
    playerB: '선수 나',
    status: '종료',
    scoreA: 9,
    scoreB: 6,
  ),
];

Future<List<BracketMatch>> _brackets(int _) async => _bracket;
Future<List<Standing>> _noResults(int _) async => const [];
Future<List<ClubMember>> _partners() async => _members;

Widget _provide(FakeEntryRepository? entries, {required Widget child}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) =>
              EntriesViewModel(entries ?? FakeEntryRepository())..load(),
        ),
        ChangeNotifierProvider(create: (_) => MenuViewModel()),
      ],
      child: child,
    );

Widget _app(
  Future<List<Tournament>> Function() load, {
  FakeEntryRepository? entries,
}) => _provide(
  entries,
  child: MaterialApp(
    home: TournamentsScreen(
      load: load,
      loadBrackets: _brackets,
      loadResults: _noResults,
      loadPartners: _partners,
    ),
  ),
);

/// 확인 사항 체크 (별명은 호출하는 쪽에서 입력)
Future<void> _checkAll(WidgetTester tester) async {
  for (final box in find.byType(Checkbox).evaluate().toList()) {
    await tester.tap(find.byWidget(box.widget));
  }
  await tester.pumpAndSettle();
}

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('3상태: 로딩 → 오류 → 다시 시도 → 성공', (tester) async {
    _setSize(tester, const Size(400, 800));

    final first = Completer<List<Tournament>>();
    var calls = 0;
    await tester.pumpWidget(
      _app(() => ++calls == 1 ? first.future : Future.value([_open, _live])),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('대회 일정을 불러오는 중…'), findsOneWidget);

    first.completeError(Exception('테스트 오류'));
    await tester.pumpAndSettle();
    expect(find.text('대회 일정을 불러오지 못했습니다.'), findsOneWidget);

    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('테스트 9볼 오픈'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('3상태: 빈 상태', (tester) async {
    _setSize(tester, const Size(400, 800));
    await tester.pumpWidget(_app(() async => const []));
    await tester.pumpAndSettle();
    expect(find.text('아직 등록된 대회가 없습니다.'), findsOneWidget);
  });

  testWidgets('필터: 고른 상태의 대회가 없으면 안내', (tester) async {
    _setSize(tester, const Size(400, 800));
    await tester.pumpWidget(_app(() async => [_open]));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '종료'));
    await tester.pumpAndSettle();
    expect(find.text("'종료' 대회가 없습니다."), findsOneWidget);
  });

  testWidgets('흐름: 진행중 대회 → push 상세(대진표 탭부터)', (tester) async {
    _setSize(tester, const Size(400, 800));
    await tester.pumpWidget(_app(() async => [_open, _live]));
    await tester.pumpAndSettle();

    await tester.tap(find.text('테스트 10볼 챔피언십'));
    await tester.pumpAndSettle();
    expect(find.text('선수 가'), findsOneWidget); // 진행중 → 대진표 탭이 먼저
    expect(find.text('8강'), findsOneWidget);

    await tester.tap(find.text('결과'));
    await tester.pumpAndSettle();
    expect(find.text('대회가 끝나면 최종 순위가 표시됩니다.'), findsOneWidget);
  });

  testWidgets('흐름: 접수중 → 신청 저장 → 신청 완료 → 상세 버튼도 바뀐다', (tester) async {
    _setSize(tester, const Size(400, 1000));
    final repo = FakeEntryRepository();
    await tester.pumpWidget(_app(() async => [_open], entries: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('테스트 9볼 오픈'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '참가 신청'));
    await tester.pumpAndSettle();

    // 다 채우기 전에는 꺼져 있고 남은 항목을 알려 준다 (P05)
    final submit = find.widgetWithText(FilledButton, '신청하기');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(find.text('남은 항목: 참가 부문 · 별명 · 확인 사항'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, '아마추어'));
    await _checkAll(tester);
    await tester.enterText(find.byType(TextFormField), '큐');
    await tester.pumpAndSettle();
    expect(find.text('두 글자 이상 입력해 주세요. (지금 1자)'), findsOneWidget);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);

    await tester.enterText(find.byType(TextFormField), '큐대장');
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('신청이 저장되었습니다'), findsOneWidget);
    expect(repo.saved.single.division, '아마추어');

    await tester.tap(find.text('대회로 돌아가기'));
    await tester.pumpAndSettle();
    expect(find.text('신청 완료 · 내용 보기'), findsOneWidget); // D-5

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('신청 완료'), findsOneWidget); // T-10 목록 카드도 바뀐다
  });

  testWidgets('저장 실패: 이유를 보여 주고 입력을 지킨 채 다시 시도', (tester) async {
    _setSize(tester, const Size(400, 1100));
    final repo = FakeEntryRepository()..failCreate = true;
    await tester.pumpWidget(_app(() async => [_open], entries: repo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('테스트 9볼 오픈'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '참가 신청'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '아마추어'));
    await _checkAll(tester);
    await tester.enterText(find.byType(TextFormField), '큐대장');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '신청하기'));
    await tester.pumpAndSettle();
    expect(find.text('테스트: 저장 실패'), findsOneWidget);
    expect(find.text('큐대장'), findsOneWidget);
    expect(repo.saved, isEmpty);

    repo.failCreate = false;
    await tester.tap(find.widgetWithText(FilledButton, '다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('신청이 저장되었습니다'), findsOneWidget);
  });

  testWidgets('내 동호회: 신청 내역 오류 → 다시 시도 → 내역 → 신청 내용', (tester) async {
    _setSize(tester, const Size(400, 1200));
    final repo = FakeEntryRepository()..failFetch = true;
    await repo.create(
      const Entry(
        tournamentId: 5,
        tournamentName: '테스트 스카치 더블',
        division: '오픈 페어',
        nickname: '큐대장',
        partnerName: '회원 나',
        createdAt: '2026-12-23',
      ),
    );
    await tester.pumpWidget(
      _provide(
        repo,
        child: MaterialApp(
          home: ClubScreen(
            load: () async => [_club],
            loadMembers: (_) async => _members,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('신청 내역을 불러오지 못했습니다.'), findsOneWidget);

    repo.failFetch = false;
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('오픈 페어 · 큐대장 + 회원 나'));
    await tester.pumpAndSettle();
    expect(find.text('신청이 저장되었습니다'), findsOneWidget);
  });

  testWidgets('종목 공은 카드에서 상세로 날아가고, 동작 줄이기면 바로 바뀐다', (tester) async {
    _setSize(tester, const Size(400, 900));
    Future<double> ballTopAfter50ms({required bool reduce}) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: reduce);
      await tester.pumpWidget(
        KeyedSubtree(key: UniqueKey(), child: _app(() async => [_open])),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('테스트 9볼 오픈'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final moving = tester.getTopLeft(find.byType(PoolBall).last).dy;
      await tester.pumpAndSettle();
      return moving - tester.getTopLeft(find.byType(PoolBall).last).dy;
    }

    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    expect(await ballTopAfter50ms(reduce: false), greaterThan(1));
    expect(await ballTopAfter50ms(reduce: true), 0);
  });

  testWidgets('다크패턴 예시: 속이는 화면은 45,000원, 정직한 화면은 30,000원', (tester) async {
    _setSize(tester, const Size(400, 900));
    await tester.pumpWidget(const MaterialApp(home: DarkPatternScreen()));
    expect(find.text('다크패턴 예시 · 미리 체크된 선택'), findsOneWidget);
    expect(find.text('45,000원'), findsOneWidget);
    expect(find.text('광고 알림 받음'), findsOneWidget);

    await tester.tap(find.text('○ 정직한 화면'));
    await tester.pumpAndSettle();
    expect(find.text('45,000원'), findsNothing);
    expect(find.text('광고 알림 받지 않음'), findsOneWidget);
  });

  test('별명 검증 규칙', () {
    expect(validateNickname(''), isNotNull);
    expect(validateNickname('큐'), isNotNull);
    expect(validateNickname('열한글자가넘는별명입니다'), isNotNull);
    expect(validateNickname('큐 대장'), isNotNull);
    expect(validateNickname('큐대장9'), isNull);
  });

  testWidgets('적응형: 600dp 이상 격자 · 840dp 이상 측면 메뉴', (tester) async {
    _setSize(tester, const Size(1000, 800));
    await tester.pumpWidget(_app(() async => [_open, _live]));
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsOneWidget);

    await tester.pumpWidget(const KpaNowApp());
    await tester.pump();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('KPA NOW'), findsOneWidget); // S-6 브랜드 바
  });

  testWidgets('스카치 더블: 배지 → 파트너를 골라야 신청 가능 → 팀 완료 안내', (tester) async {
    _setSize(tester, const Size(400, 1400));
    await tester.pumpWidget(_app(() async => [_doubles]));
    await tester.pumpAndSettle();
    expect(find.text('스카치 더블 · 2인 1팀'), findsOneWidget); // T-9

    await tester.tap(find.text('테스트 스카치 더블'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '참가 신청'));
    await tester.pumpAndSettle();
    expect(find.text('회원 가'), findsOneWidget); // E-7 GET 결과

    await tester.tap(find.widgetWithText(ChoiceChip, '오픈 페어'));
    await _checkAll(tester);
    await tester.enterText(find.byType(TextFormField), '큐대장');
    await tester.pumpAndSettle();
    final submit = find.byType(FilledButton).last;
    expect(tester.widget<FilledButton>(submit).onPressed, isNull); // 파트너 없음
    expect(find.text('남은 항목: 파트너'), findsOneWidget);

    await tester.tap(find.text('회원 나'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('회원 나님과 신청하기'));
    await tester.pumpAndSettle();
    expect(find.text('큐대장 + 회원 나'), findsOneWidget);
  });

  testWidgets('동호회: 정보 + 회원 목록 · 회원 빈 상태', (tester) async {
    _setSize(tester, const Size(400, 900));
    await tester.pumpWidget(
      _provide(
        FakeEntryRepository(),
        child: MaterialApp(
          home: ClubScreen(
            load: () async => [_club],
            loadMembers: (_) async => _members,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('테스트 큐클럽'), findsOneWidget);
    expect(find.text('회원 2명'), findsOneWidget);
    expect(find.textContaining('아직 신청한 대회가 없습니다.'), findsOneWidget); // K-8
    expect(find.text('회장'), findsOneWidget);

    await tester.pumpWidget(
      _provide(
        FakeEntryRepository(),
        child: MaterialApp(
          home: ClubScreen(
            key: UniqueKey(),
            load: () async => [_club],
            loadMembers: (_) async => const [],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('아직 회원이 없습니다.'), findsOneWidget);
  });
}
