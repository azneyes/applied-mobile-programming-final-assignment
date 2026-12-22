// 글자 200%에서도 넘치지 않는가 — 넘치면 Flutter가 예외를 던져 테스트가 실패한다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mid_project_template/models.dart';
import 'package:mid_project_template/screens/club_screen.dart';
import 'package:mid_project_template/screens/dark_pattern_screen.dart';
import 'package:mid_project_template/screens/entry_result_screen.dart';
import 'package:mid_project_template/screens/entry_sheet.dart';
import 'package:mid_project_template/screens/tournament_detail_screen.dart';
import 'package:mid_project_template/screens/tournaments_screen.dart';
import 'package:mid_project_template/view_models/entries_view_model.dart';
import 'package:mid_project_template/view_models/menu_view_model.dart';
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
const _m = ClubMember(
  id: 2,
  clubId: 1,
  name: '김도윤',
  role: '회장',
  level: '선수 등록',
  joined: '2019-05',
);
const _e = Entry(
  id: 1,
  tournamentId: 5,
  tournamentName: '2027 KPA 스카치 더블 페스티벌',
  division: '오픈 페어',
  nickname: '큐대장',
  partnerName: '김도윤',
  createdAt: '2026-12-23',
);

void main() {
  final screens = <String, (Size, Widget)>{
    '대회 일정(폰)': (
      const Size(360, 760),
      TournamentsScreen(load: () async => [_t]),
    ),
    '대회 일정(넓은 화면)': (
      const Size(900, 900),
      TournamentsScreen(load: () async => [_t]),
    ),
    '대회 상세': (
      const Size(360, 760),
      const TournamentDetailScreen(tournament: _t),
    ),
    '참가 신청': (
      const Size(360, 2400),
      Scaffold(
        body: EntrySheet(tournament: _t, loadPartners: () async => [_m]),
      ),
    ),
    '신청 완료': (const Size(360, 1600), const EntryResultScreen(entry: _e)),
    '내 동호회': (
      const Size(360, 1600),
      ClubScreen(
        load: () async => const [
          Club(
            id: 1,
            name: '서울 큐클럽',
            region: '서울 송파',
            meeting: '매주 수 19:00 · 토 14:00',
            place: 'KPA 당구 아레나 3층',
            founded: '2019',
            intro: '함께 치는 동호회',
          ),
        ],
        loadMembers: (_) async => [_m],
      ),
    ),
    '다크패턴 예시': (const Size(360, 1600), const DarkPatternScreen()),
  };

  for (final MapEntry(key: name, value: (size, screen)) in screens.entries) {
    testWidgets('글자 200% · $name', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => EntriesViewModel(FakeEntryRepository())..load(),
            ),
            ChangeNotifierProvider(create: (_) => MenuViewModel()),
          ],
          child: MaterialApp(home: screen),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // 누를 수 있는 것은 48dp 이상, 모두 이름이 있다 (스크린리더)
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
  }
}
