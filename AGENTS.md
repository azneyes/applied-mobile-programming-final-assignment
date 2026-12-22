# AGENTS.md — GAI3008 기말: 실제로 도는 KPA NOW v2

중간고사(UI만)의 다음 버전이다. 중간고사 규칙(GET만 · 상태관리 금지)은 커밋 `f74ad4d`까지의 규칙이며 지금은 쓰지 않는다.
목표는 `docs/goal.md`, 고른 확장은 `docs/menu.md`, 진행 기록은 `docs/progress.md`.

## 구조 (화면 → ViewModel → Repository → json-server)
- `lib/screens/` 화면: 그리기와 입력만. `http`를 직접 부르지 않는다.
- `lib/view_models/` ChangeNotifier: 화면끼리 나눠 쓰는 상태의 유일한 원본(SSOT). `provider`로 앱 맨 위에서 넣는다.
- `lib/data/` Repository: 저장과 조회를 맡는다. 테스트에서는 가짜 Repository로 바꾼다.
- `lib/api.dart` 서버 주소와 HTTP 요청. 요청은 이 파일에만 둔다.
- 한 화면에서만 쓰는 상태(필터 · 탭 · 입력 중인 폼)는 `setState`로 둔다. 읽기 전용 목록은 `FutureBuilder`로 그린다.

## 지킬 것
- 서버 데이터를 쓰는 화면은 로딩 · 오류(다시 시도) · 빈 상태 · 데이터 4상태를 모두 그린다.
- 애니메이션은 "왜 움직이나"를 주석 한 줄로 답하고, Reduce Motion이면 끈다.
- 다크패턴은 `dark_pattern_screen.dart` 한 곳에만 두고 "다크패턴 예시"라고 표시한다. 실제 신청 흐름에는 넣지 않는다.
- Firebase · 실제 결제 · 실제 개인정보를 쓰지 않는다. AI 결과는 "미리 작성한 예시"라고 화면에 밝힌다.
- API 키 · 비밀번호 · 개인정보를 커밋하지 않는다 (`.env`는 `.gitignore`에).

## 과정 기록 규칙 (예외 없이 지킨다)
1. 코드를 바꾼 뒤에는 항상 순서대로 실행한다: `flutter analyze` → `flutter test` → 빌드.
   - 빌드는 `flutter build apk --debug`. 이 컴퓨터에는 Android SDK가 없어 `flutter build web`으로 대신한다.
2. 셋 다 에러 없이 끝나면 다음 작업 전에 즉시 커밋한다: `<feat|fix|docs|test>: <무엇을> - <왜> (build OK)`
3. 에러가 하나라도 있으면 커밋하지 않는다. 새 기능을 시작하지 않고 먼저 고친다.
4. 커밋 메시지에 AI 사용을 적는다: `AI: <도구> / 받아들임: … / 고침: … / 버림: …`
5. 커밋 하나에는 변경 하나만 담는다.
6. 커밋할 때마다 `docs/progress.md` 맨 아래에 한 줄을 더한다: 날짜 | 커밋 해시 | 무엇 | 막힌 것
7. 작업을 마칠 때 `git push` 한다.
8. 기록을 지우거나 고치지 않는다: `git push --force`, `git rebase`, `git reset --hard`, `git commit --amend` 금지.
