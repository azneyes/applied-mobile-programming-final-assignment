// 참가 신청 상태의 유일한 원본(SSOT).
// 대회 카드 · 대회 상세 · 신청 시트 · 내 동호회가 모두 이 값을 본다.
// 흐름은 한 방향: 화면이 submit() → Repository 저장 → notifyListeners() → 화면이 다시 그려진다.
import 'package:flutter/foundation.dart';

import '../data/entry_repository.dart';
import '../models.dart';

enum EntriesStatus { loading, error, ready }

class EntriesViewModel extends ChangeNotifier {
  EntriesViewModel(this._repository);

  final EntryRepository _repository;

  EntriesStatus _status = EntriesStatus.loading;
  EntriesStatus get status => _status;

  String _errorMessage = '';
  String get errorMessage => _errorMessage;

  List<Entry> _entries = const [];
  List<Entry> get entries => List.unmodifiable(_entries);

  bool _disposed = false;

  /// 이 대회에 이미 신청했으면 그 신청, 아니면 null
  Entry? entryFor(int tournamentId) {
    for (final e in _entries) {
      if (e.tournamentId == tournamentId) return e;
    }
    return null;
  }

  Future<void> load() async {
    _set(EntriesStatus.loading);
    try {
      final loaded = await _repository.fetchAll();
      // 불러오는 사이에 저장한 신청이 사라지지 않게 합친다
      final ids = {for (final e in loaded) e.id};
      _entries = [...loaded, ..._entries.where((e) => !ids.contains(e.id))];
      _set(EntriesStatus.ready);
    } on Exception catch (e) {
      _errorMessage = '$e';
      _set(EntriesStatus.error);
    }
  }

  /// 저장에 성공한 뒤에만 목록에 넣는다. 실패하면 예외가 그대로 화면으로 가고 상태는 바뀌지 않는다.
  Future<Entry> submit(Entry draft) async {
    final saved = await _repository.create(draft);
    _entries = [..._entries.where((e) => e.id != saved.id), saved];
    if (!_disposed) notifyListeners();
    return saved;
  }

  void _set(EntriesStatus s) {
    _status = s;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
