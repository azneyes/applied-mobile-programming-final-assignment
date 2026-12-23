// 화면 E: 참가 신청 — 덮기(modal)
//
// ┌──────── 디자인 가이드 대응표: E 참가 신청 ──────────────────────────────────┐
// │ 번호 │ Flutter 위젯명                   │ 비즈니스 명칭(한글)   │ 원칙(P번호)   │
// │ E-1  │ showModalBottomSheet + 손잡이    │ 참가 신청 시트        │ P03 통제·자유 │
// │ E-2  │ ChoiceChip × 부문 수             │ 참가 부문 선택        │ P06 재인      │
// │ E-3  │ ListTile                         │ 참가비 안내           │ P01 가시성    │
// │ E-4  │ CheckboxListTile × 2             │ 신청 전 확인 사항     │ P05 오류 예방 │
// │ E-5  │ FilledButton + 남은 항목 안내    │ 신청하기 버튼         │ P05 오류 예방 │
// │ E-6  │ ErrorView 대신 시트 안 오류 카드 │ 저장 실패 안내        │ P09 오류 복구 │
// │ E-7  │ FutureBuilder(GET /members) +    │ 스카치 더블 파트너    │ P06 재인      │
// │      │ ListTile(선택 표시) × n          │ 선택(내 동호회 회원)  │ P01 · P09     │
// │ E-8  │ Form + TextFormField(validator)  │ 대진표 별명 입력      │ P05 · P09     │
// │ E-9  │ TextButton → X                   │ 다크패턴 예시 보기    │ P10 도움말    │
// └────────────────────────────────────────────────────────────────────────────┘
// E-7은 스카치 더블 대회(tournament.isScotchDoubles)에서만 보인다.
// 전환: 저장 성공 → 시트를 닫고 F 신청 완료로 쌓기(push). 실패 → 입력을 그대로 둔 채 다시 시도.
//
// 로그인 · 결제가 없다. 실명과 연락처를 받지 않고 대진표에 보일 별명만 저장한다(최소 수집).
// 파트너에게 초대·알림을 보내지 않는다.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api.dart';
import '../models.dart';
import '../view_models/entries_view_model.dart';
import '../widgets.dart';
import 'dark_pattern_screen.dart';
import 'entry_result_screen.dart';

const _checks = ['대회 요강(경기 방식 · 복장 규정)을 확인했습니다.', '참가비는 현장에서 납부합니다.'];

/// E-8 별명 규칙: 2~10자, 한글 · 영문 · 숫자만. 문제가 없으면 null
String? validateNickname(String? value) {
  final v = (value ?? '').trim();
  if (v.isEmpty) return '별명을 입력해 주세요.';
  if (v.length < 2) return '두 글자 이상 입력해 주세요. (지금 ${v.length}자)';
  if (v.length > 10) return '10자까지 쓸 수 있어요. (지금 ${v.length}자)';
  if (!RegExp(r'^[가-힣a-zA-Z0-9]+$').hasMatch(v)) {
    return '한글 · 영문 · 숫자만, 띄어쓰기 없이 써 주세요.';
  }
  return null;
}

class EntrySheet extends StatefulWidget {
  const EntrySheet({
    super.key,
    required this.tournament,
    this.loadPartners = fetchPartnerCandidates,
  });

  final Tournament tournament;

  /// 스카치 더블 파트너 후보(내 동호회 회원, 본인 제외) — 테스트는 가짜 함수를 넣는다.
  final Loader<ClubMember> loadPartners;

  /// 덮기(modal): 지금 화면 위에 잠깐 띄우고 닫는다.
  static Future<void> show(
    BuildContext context,
    Tournament t, {
    Loader<ClubMember> loadPartners = fetchPartnerCandidates,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true, // E-1 P03
      isScrollControlled: true,
      useSafeArea: true, // 노치 · 다이내믹 아일랜드에 제목이 가리지 않게
      builder: (_) => EntrySheet(tournament: t, loadPartners: loadPartners),
    );
  }

  @override
  State<EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<EntrySheet> {
  // 입력 중인 값은 이 시트에서만 쓴다 → setState.
  // 저장된 신청은 여러 화면이 쓴다 → EntriesViewModel(Provider).
  final _formKey = GlobalKey<FormState>();
  final _nickname = TextEditingController();
  bool _saving = false;
  String? _saveError;
  String? _division;
  ClubMember? _partner;
  final _checked = List<bool>.filled(_checks.length, false);

  // 스카치 더블이 아니면 파트너 목록을 부르지 않는다
  late Future<List<ClubMember>>? _partnersFuture =
      widget.tournament.isScotchDoubles ? widget.loadPartners() : null;

  bool get _needsPartner => widget.tournament.isScotchDoubles;

  /// 아직 채우지 않은 것 — 버튼이 왜 꺼져 있는지 알려 준다 (P05)
  List<String> get _missing => [
    if (_division == null) '참가 부문',
    if (_needsPartner && _partner == null) '파트너',
    if (validateNickname(_nickname.text) != null) '별명',
    if (_checked.contains(false)) '확인 사항',
  ];

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  void _retryPartners() {
    setState(() {
      _partnersFuture = widget.loadPartners();
    });
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final navigator = Navigator.of(context);
    final entries = context.read<EntriesViewModel>();
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final saved = await entries.submit(
        Entry(
          tournamentId: widget.tournament.id,
          tournamentName: widget.tournament.name,
          division: _division!,
          nickname: _nickname.text.trim(),
          partnerName: _partner?.name,
          createdAt: DateTime.now().toIso8601String().substring(0, 10),
        ),
      );
      if (!mounted) return;
      navigator.pop();
      navigator.push(kpaRoute(context, (_) => EntryResultScreen(entry: saved)));
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tournament;
    final text = Theme.of(context).textTheme;
    final missing = _missing;
    // 키보드 높이만큼 스크롤 영역 자체를 줄인다. 안쪽 여백으로만 주면
    // 입력 칸이 키보드 뒤에 있어도 "보인다"고 여겨 따라 올라오지 않는다.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('참가 신청', style: text.titleLarge),
                const SizedBox(height: 4),
                Text(t.name, style: text.bodyMedium),
                if (_needsPartner) ...[
                  const SizedBox(height: 8),
                  const ScotchDoublesBadge(),
                ],
                const SectionTitle('참가 부문'),
                Wrap(
                  // E-2 P06: 부문 이름을 직접 고른다 (기억해서 입력하지 않게)
                  spacing: 8,
                  children: [
                    for (final d in t.divisions)
                      ChoiceChip(
                        label: Text(d),
                        selected: _division == d,
                        onSelected: (_) => setState(() {
                          _division = d;
                        }),
                      ),
                  ],
                ),
                if (_partnersFuture case final partners?) ...[
                  const SectionTitle(
                    '파트너 선택 (내 동호회 회원)',
                    icon: Icons.group_add_outlined,
                  ),
                  AsyncListView<ClubMember>(
                    // E-7 P01 · P09
                    future: partners,
                    onRetry: _retryPartners,
                    loadingLabel: '동호회 회원을 불러오는 중…',
                    errorTitle: '동호회 회원을 불러오지 못했습니다.',
                    emptyMessage: '함께 신청할 동호회 회원이 없습니다.',
                    builder: (context, members) => Column(
                      children: [
                        for (final m in members)
                          ListTile(
                            // E-7 P06: 이름을 입력하지 않고 회원 목록에서 고른다
                            contentPadding: EdgeInsets.zero,
                            selected: _partner?.id == m.id,
                            leading: CircleAvatar(
                              child: Text(m.name.characters.first),
                            ),
                            title: Text(m.name),
                            subtitle: Text('${m.role} · ${m.level}'),
                            trailing: Icon(
                              _partner?.id == m.id
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                            ),
                            onTap: () => setState(() {
                              _partner = m;
                            }),
                          ),
                      ],
                    ),
                  ),
                ],
                const SectionTitle('대진표에 보일 별명', icon: Icons.badge_outlined),
                TextFormField(
                  // E-8 P05 · P09: 치는 동안 바로 무엇을 고칠지 알려 준다
                  controller: _nickname,
                  enabled: !_saving,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: validateNickname,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: '별명',
                    helperText: '2~10자. 실명과 연락처는 받지 않습니다.',
                    border: OutlineInputBorder(),
                  ),
                ),
                ListTile(
                  // E-3 P01
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('참가비'),
                  subtitle: Text(t.entryFee),
                ),
                for (final (i, c) in _checks.indexed)
                  CheckboxListTile(
                    // E-4 P05
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _checked[i],
                    onChanged: (v) => setState(() {
                      _checked[i] = v ?? false;
                    }),
                    title: Text(c),
                  ),
                const SizedBox(height: 8),
                if (_saveError case final message?)
                  Card(
                    // E-6 P09: 무엇이 실패했고 입력이 남아 있다는 것을 알린다
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: ListTile(
                      leading: const Icon(Icons.error_outline),
                      title: Text(message),
                      subtitle: const Text('입력한 내용은 그대로 있습니다. 다시 시도해 주세요.'),
                    ),
                  ), // E-6 P09
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    // E-5 P05: 다 채우기 전과 저장 중에는 눌리지 않는다
                    onPressed: missing.isEmpty && !_saving ? _submit : null,
                    child: Text(
                      _saving
                          ? '신청을 저장하는 중…'
                          : _saveError != null
                          ? '다시 시도'
                          : _partner != null
                          ? '${_partner!.name}님과 신청하기'
                          : '신청하기',
                    ),
                  ),
                ),
                if (missing.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  DemoNotice('남은 항목: ${missing.join(' · ')}'), // E-5 P05
                ],
                const SizedBox(height: 8),
                const DemoNotice('참가비는 앱에서 결제하지 않고 현장에서 냅니다.'),
                TextButton(
                  // E-9 → X: 이 신청 화면에 쓰지 않은 속임수를 비교해서 보여 준다
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).push(
                          kpaRoute(context, (_) => const DarkPatternScreen()),
                        ),
                  child: const Text('이 앱이 쓰지 않는 다크패턴 예시 보기'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
