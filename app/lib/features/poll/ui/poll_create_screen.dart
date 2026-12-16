import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/util/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../calendar/ui/date_time_sheets.dart';
import '../data/poll_models.dart';
import '../poll_providers.dart';

/// 5-11. 투표 만들기. 버킷리스트에서 오면 질문이 채워져 있다.
class PollCreateScreen extends ConsumerStatefulWidget {
  const PollCreateScreen({super.key, this.initialQuestion});

  final String? initialQuestion;

  @override
  ConsumerState<PollCreateScreen> createState() => _PollCreateScreenState();
}

class _PollCreateScreenState extends ConsumerState<PollCreateScreen>
    with SavingGuard {
  static const _maxOptions = 10;

  late final _question = TextEditingController(text: widget.initialQuestion);
  final _options = [TextEditingController(), TextEditingController()];
  bool _multiple = true;
  bool _allowAdd = true;
  DateTime? _deadline = KDate.dateOnly(DateTime.now())
      .add(const Duration(days: 3));

  @override
  void dispose() {
    _question.dispose();
    for (final option in _options) {
      option.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final today = KDate.dateOnly(DateTime.now());
    final picked = await showDateSheet(
      context,
      initial: _deadline ?? today.add(const Duration(days: 3)),
      allowLunar: false,
      title: '언제까지 받을까요?',
    );
    if (picked == null) {
      return;
    }
    if (picked.date.isBefore(today)) {
      showErrorBanner('마감은 오늘이나 그 뒤로 골라 주세요');
      return;
    }
    setState(() => _deadline = picked.date);
  }

  Future<void> _create() async {
    final question = _question.text.trim();
    final options = _options
        .map((controller) => controller.text.trim())
        .where((label) => label.isNotEmpty)
        .toSet()
        .toList();
    if (question.isEmpty) {
      showErrorBanner('물어볼 것을 입력해 주세요');
      return;
    }
    if (options.length < 2) {
      showErrorBanner('선택지를 두 개 이상 적어 주세요');
      return;
    }
    await whileSaving(() async {
      final poll = await ref
          .read(pollRepositoryProvider)
          .create(
            PollDraft(
              question: question,
              options: options,
              multiple: _multiple,
              allowAdd: _allowAdd,
              deadline: _deadline,
            ),
          );
      invalidatePolls(ref);
      if (!mounted) {
        return;
      }
      showSuccessToast(context, '가족에게 투표를 보냈어요');
      context.pushReplacement(Routes.poll(poll.id));
    });
  }

  @override
  Widget build(BuildContext context) {
    final deadline = _deadline;
    return Scaffold(
      appBar: const AppHeader(title: '투표 만들기', leading: HeaderLeading.close),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.formPadding,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      UnderlineField(
                        label: '무엇을 물어볼까요?',
                        controller: _question,
                        hint: '이번 주말 저녁 뭐 먹을까?',
                        autofocus: widget.initialQuestion == null,
                      ),
                      const SizedBox(height: 24),
                      const FieldLabel('선택지'),
                      const SizedBox(height: 10),
                      for (final (index, controller) in _options.indexed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: FilledField(
                            controller: controller,
                            hint: '선택지 ${index + 1}',
                            semanticLabel: '선택지 ${index + 1}',
                            trailing: _options.length > 2
                                ? CircleIconButton(
                                    icon: Icons.close_rounded,
                                    label: '선택지 ${index + 1} 빼기',
                                    background: Colors.transparent,
                                    onPressed: () => setState(() {
                                      _options.removeAt(index).dispose();
                                    }),
                                  )
                                : null,
                          ),
                        ),
                      if (_options.length < _maxOptions)
                        TextLink(
                          label: '선택지 더하기',
                          leading: Icons.add_rounded,
                          onPressed: () => setState(
                            () => _options.add(TextEditingController()),
                          ),
                        ),
                    ],
                  ),
                ),
                const SectionBand(margin: EdgeInsets.only(top: 16)),
                SwitchRow(
                  title: '여러 개 고르기',
                  value: _multiple,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.formPadding,
                  ),
                  onChanged: (on) => setState(() => _multiple = on),
                ),
                SwitchRow(
                  title: '가족도 선택지 더하기',
                  value: _allowAdd,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.formPadding,
                  ),
                  onChanged: (on) => setState(() => _allowAdd = on),
                ),
                PickerRow(
                  label: '마감',
                  value: deadline == null
                      ? '정하지 않음'
                      : '${KDate.monthDayWeekday(deadline)}까지',
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.formPadding,
                  ),
                  onTap: _pickDeadline,
                ),
                if (deadline != null)
                  Padding(
                    padding: const EdgeInsets.only(
                      left: AppSizes.formPadding - 8,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextLink(
                        label: '마감 없이 받기',
                        color: AppColors.grey600,
                        onPressed: () => setState(() => _deadline = null),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          BottomActionBar(
            children: [
              PillButton(
                label: '가족에게 보내기',
                loading: saving,
                onPressed: _create,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
