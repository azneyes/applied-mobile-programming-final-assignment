// 화면 X: 다크패턴 예시 — "미리 체크된 선택"을 일부러 만들고 정직한 버전과 비교한다
//
// ┌──────── 디자인 가이드 대응표: X 다크패턴 예시 ──────────────────────────────┐
// │ 번호 │ Flutter 위젯명                    │ 비즈니스 명칭(한글)   │ 원칙(P번호)   │
// │ X-1  │ Card(errorContainer)              │ "다크패턴 예시" 표시  │ P10 도움말    │
// │ X-2  │ SegmentedButton × 2               │ 속이는 · 정직한 전환  │ P03 통제·자유 │
// │ X-3  │ CheckboxListTile × 2              │ 선택 항목             │ P05 오류 예방 │
// │ X-4  │ ListTile                          │ 그대로 신청한 결과    │ P01 가시성    │
// │ X-5  │ Text                              │ 무엇이 속이는가       │ P10 도움말    │
// └────────────────────────────────────────────────────────────────────────────┘
// 비교용 화면이다. 결제 · 저장 · 전송이 없고, 실제 참가 신청(E)에는 이 선택 항목이 없다.
import 'package:flutter/material.dart';

import '../widgets.dart';

const _entryFee = 30000;
const _videoFee = 15000;

String _won(int v) =>
    '${v.toString().replaceAllMapped(RegExp(r'(?=(\d{3})+$)(?!^)'), (_) => ',')}원';

class DarkPatternScreen extends StatefulWidget {
  const DarkPatternScreen({super.key});

  @override
  State<DarkPatternScreen> createState() => _DarkPatternScreenState();
}

class _DarkPatternScreenState extends State<DarkPatternScreen> {
  bool _deceptive = true;
  bool _video = true;
  bool _ads = true;

  void _show(bool deceptive) => setState(() {
    _deceptive = deceptive;
    // 속이는 화면은 켠 채로, 정직한 화면은 끈 채로 시작한다 — 차이는 이 기본값에서 나온다
    _video = deceptive;
    _ads = deceptive;
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    // 속이는 화면: 돈이 드는 선택을 작고 흐리게 쓴다
    final optionStyle = _deceptive
        ? text.bodySmall?.copyWith(color: theme.colorScheme.outlineVariant)
        : text.bodyLarge;
    final total = _entryFee + (_video ? _videoFee : 0);
    return Scaffold(
      appBar: AppBar(title: const Text('다크패턴 예시')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            // X-1 P10
            color: theme.colorScheme.errorContainer,
            child: const ListTile(
              leading: Icon(Icons.warning_amber),
              title: Text('다크패턴 예시 · 미리 체크된 선택'),
              subtitle: Text('비교용 화면입니다. 결제하거나 저장하지 않습니다.'),
            ),
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            // X-2 P03
            segments: const [
              ButtonSegment(value: true, label: Text('× 속이는 화면')),
              ButtonSegment(value: false, label: Text('○ 정직한 화면')),
            ],
            selected: {_deceptive},
            showSelectedIcon: false,
            onSelectionChanged: (s) => _show(s.first),
          ),
          const SectionTitle('참가 신청'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('아마추어 부문 참가비'),
            trailing: Text(_won(_entryFee), style: text.bodyLarge),
          ),
          CheckboxListTile(
            // X-3 P05
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _video,
            onChanged: (v) => setState(() => _video = v ?? false),
            title: Text(
              _deceptive
                  ? '경기 영상 패키지 포함 (+${_won(_videoFee)})'
                  : '[선택] 경기 영상 패키지 추가 +${_won(_videoFee)}',
              style: optionStyle,
            ),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _ads,
            onChanged: (v) => setState(() => _ads = v ?? false),
            title: Text(
              _deceptive ? '제휴사 혜택 정보 수신' : '[선택] 제휴사 광고 알림 받기',
              style: optionStyle,
            ),
          ),
          const Divider(),
          ListTile(
            // X-4 P01
            contentPadding: EdgeInsets.zero,
            title: const Text('이대로 신청하면'),
            subtitle: Text('광고 알림 ${_ads ? '받음' : '받지 않음'}'),
            trailing: Text(_won(total), style: text.titleLarge),
          ),
          const SizedBox(height: 8),
          Text(
            // X-5 P10
            _deceptive
                ? '무엇이 속이나: 고르지 않은 유료 항목과 광고 수신이 이미 켜져 있고, 작고 흐린 글씨라 지나치기 쉽습니다. '
                      '확인하지 않으면 ${_won(_videoFee)}을 더 내게 됩니다.'
                : '무엇이 다른가: 선택 항목은 모두 꺼진 채로 시작하고, 추가 금액과 "광고"라는 말을 같은 크기로 보여 줍니다. '
                      '원하는 사람만 직접 켭니다.',
          ),
        ],
      ),
    );
  }
}
