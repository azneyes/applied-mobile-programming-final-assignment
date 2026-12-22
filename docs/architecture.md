# 시스템 아키텍처와 데이터 흐름

## 1. 시스템 아키텍처

```mermaid
flowchart TB
  subgraph UI["화면 lib/screens — 그리기와 입력"]
    T[T 대회 일정] --> D[D 대회 상세] --> E[E 참가 신청] --> F[F 신청 완료] --> K[K 내 동호회]
  end
  VM["ViewModel lib/view_models<br/>EntriesViewModel — 신청 상태의 유일한 원본"]
  R["Repository lib/data<br/>EntryRepository — 저장과 조회"]
  API["lib/api.dart — HTTP 요청"]
  S[("json-server<br/>db.local.json")]
  E -- "submit()" --> VM
  VM -- "notifyListeners()" --> UI
  VM --> R --> API --> S
  T -. "읽기 전용 목록: FutureBuilder" .-> API
```

| 층 | 하는 일 | 왜 나눴나 | 코드 |
|---|---|---|---|
| 화면 | 그리기, 입력 받기 | 서버를 몰라도 화면을 고칠 수 있다 | `lib/screens/` |
| ViewModel | 여러 화면이 같이 쓰는 신청 상태 | 카드 · 상세 · 내 동호회가 서로 다른 말을 하지 않는다 | `lib/view_models/entries_view_model.dart` |
| Repository | 저장 · 조회, 중복 저장 막기 | 테스트에서 가짜로 바꿔 실패 상황을 만들 수 있다 | `lib/data/entry_repository.dart` |
| API | 주소, HTTP, 오류 문장 | 요청이 한 파일에만 있다 | `lib/api.dart` |
| 서버 | 데이터 보관 | 앱을 껐다 켜도 신청이 남는다 | `mock_server/` |

- 대회 · 랭킹 · 소식처럼 **읽기만 하는 목록**은 한 화면에서만 쓰므로 ViewModel 없이 `FutureBuilder`로 바로 읽는다.
- 필터 · 입력 중인 폼처럼 **한 화면 안에서 끝나는 상태**는 `setState`로 둔다.

## 2. 데이터 흐름 뷰 — 신청 한 건이 지나가는 길

```mermaid
sequenceDiagram
  actor U as 선수
  participant E as 참가 신청 시트
  participant VM as EntriesViewModel
  participant R as EntryRepository
  participant S as json-server
  U->>E: 부문 · 파트너 · 별명 입력
  E->>E: Form 검증 (틀리면 여기서 멈춤)
  U->>E: 신청하기
  E->>VM: submit(신청)
  VM->>R: create(신청)
  R->>S: GET /entries?tournamentId=5
  alt 아직 없음
    R->>S: POST /entries
    S-->>R: 201 · 신청 번호
  else 이미 있음
    S-->>R: 저장된 신청
  end
  R-->>VM: 저장된 신청
  VM-->>E: 성공 → 신청 완료 화면
  VM-->>VM: notifyListeners()
  Note over VM: 대회 카드 · 상세 버튼 · 내 동호회가 함께 바뀜
  Note over E,S: 연결 실패면 VM은 그대로, 시트는 입력을 지키고 "다시 시도"
```

## 3. 코드와 확인하기

| 그림의 화살표 | 확인하는 명령 |
|---|---|
| 화면은 HTTP를 직접 부르지 않는다 | `grep -rn "http\." lib/screens` → 결과 없음 |
| 요청은 한 파일에만 있다 | `grep -rln "package:http" lib` → `lib/api.dart` |
| 신청 상태를 보는 화면 | `grep -rln "EntriesViewModel" lib/screens` → 4개 |
