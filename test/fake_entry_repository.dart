import 'package:mid_project_template/api.dart';
import 'package:mid_project_template/data/entry_repository.dart';
import 'package:mid_project_template/models.dart';

/// 서버 없이 테스트하기 위한 Repository — 실패도 일부러 만들 수 있다
class FakeEntryRepository implements EntryRepository {
  final List<Entry> saved = [];
  bool failFetch = false;
  bool failCreate = false;

  @override
  Future<List<Entry>> fetchAll() async {
    if (failFetch) throw const ApiException('테스트: 불러오기 실패');
    return List.of(saved);
  }

  @override
  Future<Entry> create(Entry e) async {
    if (failCreate) throw const ApiException('테스트: 저장 실패');
    for (final s in saved) {
      if (s.tournamentId == e.tournamentId) return s;
    }
    final entry = Entry(
      id: saved.length + 1,
      tournamentId: e.tournamentId,
      tournamentName: e.tournamentName,
      division: e.division,
      nickname: e.nickname,
      partnerName: e.partnerName,
      createdAt: e.createdAt,
    );
    saved.add(entry);
    return entry;
  }
}
