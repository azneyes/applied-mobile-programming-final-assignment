// 화면 F: 신청 완료 — 서버에 저장된 신청 내용을 그대로 보여 준다
//
// ┌──────── 디자인 가이드 대응표: F 신청 완료 ──────────────────────────────────┐
// │ 번호 │ Flutter 위젯명                    │ 비즈니스 명칭(한글)   │ 원칙(P번호)   │
// │ F-1  │ Icon + Text                       │ 저장 완료 안내        │ P01 가시성    │
// │ F-2  │ Card(ListTile × 5)                │ 신청 내용             │ P01 · P06     │
// │ F-3  │ FilledButton                      │ 대회로 돌아가기       │ P03 통제·자유 │
// │ F-4  │ OutlinedButton                    │ 내 동호회에서 보기    │ P07 효율성    │
// └────────────────────────────────────────────────────────────────────────────┘
// 전환: E 저장 성공 → F 쌓기(push) · D '신청 완료' 버튼 → F 쌓기(push)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../view_models/menu_view_model.dart';
import '../widgets.dart';

class EntryResultScreen extends StatelessWidget {
  const EntryResultScreen({super.key, required this.entry});

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final rows = [
      (Icons.emoji_events_outlined, '대회', e.tournamentName),
      (Icons.category_outlined, '참가 부문', e.division),
      (
        e.partnerName == null ? Icons.person_outline : Icons.people_outline,
        e.partnerName == null ? '별명' : '팀',
        e.team,
      ),
      (Icons.event_available, '신청일', e.createdAt),
      (Icons.confirmation_number_outlined, '신청 번호', '${e.id ?? '-'}'),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('신청 완료')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 16),
          Icon(
            Icons.check_circle,
            size: 72,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            '신청이 저장되었습니다', // F-1 P01
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          Card(
            // F-2
            child: Column(
              children: [
                for (final (icon, label, value) in rows)
                  ListTile(
                    leading: Icon(icon),
                    title: Text(label),
                    subtitle: Text(value),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            // F-3 P03
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('대회로 돌아가기'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            // F-4 P07: 첫 화면까지 닫고 동호회 메뉴를 연다
            onPressed: () {
              context.read<MenuViewModel>().select(MenuViewModel.clubIndex);
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text('내 동호회에서 보기'),
          ),
          const SizedBox(height: 12),
          const DemoNotice('수업 과제용 앱입니다. 실제 협회 대회에 접수되지는 않습니다.'),
        ],
      ),
    );
  }
}
