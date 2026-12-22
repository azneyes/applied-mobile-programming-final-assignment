// 지금 열린 메뉴 번호 — 앱 뼈대(S)와 신청 완료(F)가 같이 쓴다.
// F의 "내 동호회에서 보기"가 메뉴를 옮겨야 해서 setState에서 Provider로 올렸다.
import 'package:flutter/foundation.dart';

class MenuViewModel extends ChangeNotifier {
  static const clubIndex = 2;

  int _index = 0;
  int get index => _index;

  void select(int i) {
    if (i == _index) return;
    _index = i;
    notifyListeners();
  }
}
