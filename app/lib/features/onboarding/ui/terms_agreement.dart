import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';

/// 가입할 때 받는 동의. 가족 만들기(1-2)와 초대받아 들어오기(1-5)에 같이 쓴다.
/// 동의는 서버 POST /me/consents로 보내고, 약관 글은 GET /legal/{terms|privacy}로 읽는다.
class TermsAgreement extends StatefulWidget {
  const TermsAgreement({super.key, required this.onChanged});

  /// 모두 동의했는지.
  final ValueChanged<bool> onChanged;

  @override
  State<TermsAgreement> createState() => _TermsAgreementState();
}

class _TermsAgreementState extends State<TermsAgreement> {
  static const _terms = [
    (label: '서비스 이용약관', slug: 'terms'),
    (label: '개인정보 수집과 이용', slug: 'privacy'),
    (label: '만 14세 이상이에요', slug: null),
  ];

  final Set<int> _agreed = {};

  bool get _allAgreed => _agreed.length == _terms.length;

  void _update(VoidCallback change) {
    setState(change);
    widget.onChanged(_allAgreed);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AgreeRow(
          label: '모두 동의해요',
          strong: true,
          selected: _allAgreed,
          onTap: () => _update(() {
            if (_allAgreed) {
              _agreed.clear();
            } else {
              _agreed.addAll(List.generate(_terms.length, (i) => i));
            }
          }),
        ),
        const Divider(height: 16, color: AppColors.grey100),
        for (final (index, term) in _terms.indexed)
          _AgreeRow(
            label: '(필수) ${term.label}',
            selected: _agreed.contains(index),
            onTap: () => _update(() {
              if (!_agreed.remove(index)) {
                _agreed.add(index);
              }
            }),
            trailing: term.slug == null
                ? null
                : TextLink(
                    label: '보기',
                    onPressed: () => context.push(Routes.legal(term.slug!)),
                  ),
          ),
      ],
    );
  }
}

class _AgreeRow extends StatelessWidget {
  const _AgreeRow({
    required this.label,
    required this.selected,
    required this.onTap,
    this.strong = false,
    this.trailing,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool strong;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            checked: selected,
            button: true,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                height: 48,
                child: Row(
                  spacing: 12,
                  children: [
                    CheckDot(selected: selected, size: 22),
                    Expanded(
                      child: Text(
                        label,
                        style: strong ? AppText.bodyStrong : AppText.body,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
