import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_sizes.dart';
import '../../../core/widgets/widgets.dart';
import '../data/steps_models.dart';
import '../steps_providers.dart';

/// 5-3. 함께 걷기 설정: 가족 목표와 공유, 알림.
class StepGoalScreen extends ConsumerWidget {
  const StepGoalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: const AppHeader(title: '함께 걷기 설정'),
      body: AsyncBody(
        value: ref.watch(stepSettingsProvider),
        builder: (settings) => _StepGoalForm(initial: settings),
      ),
    );
  }
}

class _StepGoalForm extends ConsumerStatefulWidget {
  const _StepGoalForm({required this.initial});

  final StepSettings initial;

  @override
  ConsumerState<_StepGoalForm> createState() => _StepGoalFormState();
}

class _StepGoalFormState extends ConsumerState<_StepGoalForm> with SavingGuard {
  static const _goals = [30000, 40000, 50000, 60000];

  late StepSettings _value = widget.initial;

  Future<void> _save() async {
    await whileSaving(() async {
      await ref.read(stepsRepositoryProvider).saveSettings(_value);
      ref
        ..invalidate(stepSettingsProvider)
        ..invalidate(stepsTodayProvider);
      if (!mounted) {
        return;
      }
      showSuccessToast(context, '설정을 저장했어요');
      context.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              const SectionTitle('하루 가족 목표'),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.pagePadding,
                ),
                child: ChipWrap(
                  children: [
                    for (final goal in _goals)
                      SelectChip(
                        label: '${goal ~/ 10000}만 걸음',
                        selected: goal == _value.goal,
                        onTap: () => setState(
                          () => _value = _value.copyWith(goal: goal),
                        ),
                      ),
                  ],
                ),
              ),
              const SectionBand(margin: EdgeInsets.only(top: 20)),
              SwitchRow(
                title: '내 걸음 수 보여 주기',
                subtitle: '끄면 가족 합계에서도 빠져요',
                value: _value.shareMine,
                onChanged: (on) =>
                    setState(() => _value = _value.copyWith(shareMine: on)),
              ),
              SwitchRow(
                title: '목표를 채우면 알림',
                value: _value.notifyGoal,
                onChanged: (on) =>
                    setState(() => _value = _value.copyWith(notifyGoal: on)),
              ),
              SwitchRow(
                title: '저녁 9시에 오늘 걸음 정리',
                value: _value.eveningSummary,
                onChanged: (on) => setState(
                  () => _value = _value.copyWith(eveningSummary: on),
                ),
              ),
            ],
          ),
        ),
        BottomActionBar(
          children: [
            PillButton(label: '저장하기', loading: saving, onPressed: _save),
          ],
        ),
      ],
    );
  }
}
