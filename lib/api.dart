// 서버 요청은 이 파일에만 둔다 — 읽기 GET, 참가 신청 저장 POST /entries (관심사 분리)
// 읽기 전용 목록은 화면이 fetch…()를 FutureBuilder로 부르고, 참가 신청은 EntryRepository만 부른다.
//
// 서버 주소 (코드 수정 없이 실행할 때 바꾼다):
//   기본값  Android 에뮬레이터 → http://10.0.2.2:3000   그 외(Chrome·macOS·iOS 시뮬레이터) → http://localhost:3000
//   폰 브라우저  flutter build web 뒤 mock_server에서 npm run app → 폰에서 http://<PC IP>:3000 (같은 Wi-Fi)
//   설치한 앱    flutter run --dart-define=API_BASE=http://192.168.0.10:3000   (같은 Wi-Fi의 PC IP)
//   배포    flutter build web --dart-define=API_BASE=https://<프로젝트>.vercel.app/api   (가산점)
//
// 발표·데모용 상태 스위치 (로딩·오류·빈 상태를 눈으로 보여 주기):
//   --dart-define=DEMO_STATE=loading → 3초 늦게 응답 (로딩 상태)
//   --dart-define=DEMO_STATE=error   → 항상 실패 (오류 상태 + 다시 시도)
//   --dart-define=DEMO_STATE=empty   → 빈 목록 (빈 상태)
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

const _apiBaseOverride = String.fromEnvironment('API_BASE');

/// json-server 주소. API_BASE를 넘기면 그 값, 아니면 실행 대상에 맞는 기본값.
String get apiBase {
  if (_apiBaseOverride.isNotEmpty) return _apiBaseOverride;
  // Android 에뮬레이터 안의 localhost는 에뮬레이터 자신 → PC는 10.0.2.2
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:3000';
  }
  // 웹: 앱을 연 주소의 PC가 곧 서버 → 폰에서 http://<PC IP>:3000으로 열어도 동작한다
  if (kIsWeb && Uri.base.scheme == 'http' && Uri.base.host.isNotEmpty) {
    return 'http://${Uri.base.host}:3000';
  }
  return 'http://localhost:3000';
}

/// loading(=slow) · error · empty — 그 외 값이면 평소처럼 서버에서 가져온다.
const demoState = String.fromEnvironment('DEMO_STATE');

/// 화면에 그대로 보여 줄 수 있는 오류 문장
class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// GET {apiBase}/{path} → JSON 배열
Future<List<Object?>> _getList(String path) async {
  switch (demoState) {
    case 'loading' || 'slow':
      await Future<void>.delayed(const Duration(seconds: 3));
    case 'error':
      throw const ApiException('DEMO_STATE=error 로 일부러 낸 오류입니다.');
    case 'empty':
      return const [];
  }
  final url = '$apiBase/$path';
  final http.Response res;
  try {
    res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 5));
  } on Exception catch (e) {
    debugPrint('[GET 실패] $url — $e');
    // 주소 같은 개발자용 정보는 위 로그에만 남긴다
    throw const ApiException('서버에 연결하지 못했습니다.\n인터넷 연결을 확인한 뒤 다시 시도해 주세요.');
  }
  if (res.statusCode != 200) {
    throw ApiException('서버 응답 오류 (HTTP ${res.statusCode})\n$url');
  }
  // 한글이 깨지지 않도록 bytes를 UTF-8로 직접 디코딩
  final decoded = jsonDecode(utf8.decode(res.bodyBytes));
  if (decoded is! List) {
    throw ApiException('$url 의 응답이 배열이 아닙니다. db.json을 확인하세요.');
  }
  return decoded;
}

/// T 대회 일정: GET /tournaments
Future<List<Tournament>> fetchTournaments() async {
  final list = await _getList('tournaments');
  return list.map(Tournament.fromJson).nonNulls.toList();
}

/// D 대회 상세 '대진표' 탭: GET /brackets?tournamentId=2 (json-server의 필터 — 여전히 GET)
Future<List<BracketMatch>> fetchBrackets(int tournamentId) async {
  final list = await _getList('brackets?tournamentId=$tournamentId');
  return list.map(BracketMatch.fromJson).nonNulls.toList();
}

/// D 대회 상세 '결과' 탭: GET /results?tournamentId=3 (정렬도 json-server가 한다 — 앱은 계산하지 않음)
Future<List<Standing>> fetchResults(int tournamentId) async {
  final list = await _getList('results?tournamentId=$tournamentId&_sort=place');
  return list.map(Standing.fromJson).nonNulls.toList();
}

/// R 선수 랭킹: GET /players?_sort=rank
Future<List<Player>> fetchPlayers() async {
  final list = await _getList('players?_sort=rank');
  return list.map(Player.fromJson).nonNulls.toList();
}

/// P 선수 프로필 경기 기록: GET /matches?playerId=1
Future<List<MatchRecord>> fetchMatches(int playerId) async {
  final list = await _getList(
    'matches?playerId=$playerId&_sort=date&_order=desc',
  );
  return list.map(MatchRecord.fromJson).nonNulls.toList();
}

/// N 소식: GET /news
Future<List<News>> fetchNews() async {
  final list = await _getList('news?_sort=date&_order=desc');
  return list.map(News.fromJson).nonNulls.toList();
}

/// C AI 코치: GET /videos (미리 작성한 분석 결과가 들어 있다 — 실제 영상 분석 없음)
Future<List<MatchVideo>> fetchVideos() async {
  final list = await _getList('videos');
  return list.map(MatchVideo.fromJson).nonNulls.toList();
}

/// K 내 동호회: GET /clubs?mine=true (로그인 없음 — db.json에 고정한 예시 사용자의 동호회)
Future<List<Club>> fetchMyClubs() async {
  final list = await _getList('clubs?mine=true');
  return list.map(Club.fromJson).nonNulls.toList();
}

/// K 회원 목록: GET /members?clubId=1 (임원 먼저 보이도록 db.json 순서 그대로)
Future<List<ClubMember>> fetchClubMembers(int clubId) async {
  final list = await _getList('members?clubId=$clubId');
  return list.map(ClubMember.fromJson).nonNulls.toList();
}

/// 예시 사용자의 동호회 id — 로그인이 없으므로 db.json의 서울 큐클럽(mine: true)으로 고정
const myClubId = 1;

/// E 스카치 더블 파트너 후보: GET /members?clubId=1&me=false (내 동호회 회원, 본인 제외 — json-server 필터)
Future<List<ClubMember>> fetchPartnerCandidates() async {
  final list = await _getList('members?clubId=$myClubId&me=false');
  return list.map(ClubMember.fromJson).nonNulls.toList();
}

/// 저장된 참가 신청: GET /entries (tournamentId를 주면 그 대회 것만)
Future<List<Entry>> fetchEntries({int? tournamentId}) async {
  final filter = tournamentId == null ? '' : '?tournamentId=$tournamentId';
  final list = await _getList('entries$filter');
  return list.map(Entry.fromJson).nonNulls.toList();
}

/// E 참가 신청 저장: POST /entries → 서버가 번호를 붙여 돌려준 신청
Future<Entry> postEntry(Entry entry) async {
  final url = '$apiBase/entries';
  final http.Response res;
  try {
    res = await http
        .post(
          Uri.parse(url),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode(entry.toJson()),
        )
        .timeout(const Duration(seconds: 5));
  } on Exception catch (e) {
    debugPrint('[POST 실패] $url — $e');
    throw const ApiException('서버에 연결하지 못해 신청이 저장되지 않았습니다.');
  }
  if (res.statusCode != 201) {
    throw ApiException('신청이 저장되지 않았습니다. (HTTP ${res.statusCode})');
  }
  final saved = Entry.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
  if (saved == null) throw const ApiException('서버 응답을 읽지 못했습니다.');
  return saved;
}

/// 화면이 데이터를 받는 함수 모양 — 테스트에서는 가짜 함수를 넣는다.
typedef Loader<T> = Future<List<T>> Function();
typedef LoaderById<T> = Future<List<T>> Function(int id);
