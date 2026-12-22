// 참가 신청을 어디에 어떻게 저장하는지 아는 유일한 곳.
// ViewModel은 이 클래스만 부른다 → 서버를 바꿔도 화면과 ViewModel은 그대로다.
import '../api.dart';
import '../models.dart';

class EntryRepository {
  const EntryRepository();

  Future<List<Entry>> fetchAll() => fetchEntries();

  /// 저장 전에 서버에 같은 대회 신청이 있는지 먼저 본다.
  /// 응답이 늦어 실패로 보였지만 실제로는 저장된 경우, 다시 눌러도 두 번 저장되지 않는다.
  Future<Entry> create(Entry entry) async {
    final existing = await fetchEntries(tournamentId: entry.tournamentId);
    if (existing.isNotEmpty) return existing.first;
    return postEntry(entry);
  }
}
