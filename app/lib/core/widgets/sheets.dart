import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import '../util/korean.dart';
import 'buttons.dart';
import 'inputs.dart';

/// 아래에서 올라오는 시트. 손잡이, 제목, 내용, 아래 버튼 순서.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 14),
                decoration: BoxDecoration(
                  color: AppColors.grey200,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.formPadding,
                0,
                AppSizes.formPadding,
                8,
              ),
              child: Semantics(
                header: true,
                child: Text(title, style: AppText.heading),
              ),
            ),
            Flexible(child: builder(context)),
          ],
        ),
      );
    },
  );
}

/// 시트 안에서 동그라미로 하나 또는 여럿을 고르는 행.
class SheetCheckRow extends StatelessWidget {
  const SheetCheckRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.formPadding,
            ),
            child: Row(
              spacing: 14,
              children: [
                ?leading,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 2,
                    children: [
                      Text(title, style: AppText.bodyStrong),
                      if (subtitle != null)
                        Text(subtitle!, style: AppText.caption),
                    ],
                  ),
                ),
                CheckDot(selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 고르면 보라색 원 안에 체크, 아니면 회색 테두리 원.
class CheckDot extends StatelessWidget {
  const CheckDot({super.key, required this.selected, this.size = 24});

  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: selected ? AppColors.primary : AppColors.white,
        shape: BoxShape.circle,
        border: selected
            ? null
            : Border.all(color: AppColors.grey200, width: 2),
      ),
      child: selected
          ? Icon(Icons.check_rounded, size: size * 0.62, color: AppColors.white)
          : null,
    );
  }
}

/// 시트 안의 동작 하나.
class SheetAction {
  const SheetAction(this.label, {this.danger = false});

  final String label;
  final bool danger;
}

/// 동작 고르기 시트. 고른 동작의 번호를 돌려준다(닫으면 null).
Future<int?> showActionSheet(
  BuildContext context, {
  required String title,
  required List<SheetAction> actions,
}) {
  return showAppSheet<int>(
    context,
    title: title,
    builder: (context) => SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, action) in actions.indexed)
            InkWell(
              onTap: () => Navigator.of(context).pop(index),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.formPadding,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      action.label,
                      style: AppText.bodyStrong.copyWith(
                        color: action.danger
                            ? AppColors.dangerInk
                            : AppColors.grey900,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

/// 글 한두 줄을 고치는 시트(폴더 이름, 사진 설명). 저장하면 고친 글을, 닫으면 null을 돌려준다.
Future<List<String>?> showTextFieldsSheet(
  BuildContext context, {
  required String title,
  required List<SheetTextField> fields,
  String saveLabel = '저장하기',
}) {
  return showAppSheet<List<String>>(
    context,
    title: title,
    builder: (context) => _TextFieldsBody(fields: fields, saveLabel: saveLabel),
  );
}

class SheetTextField {
  const SheetTextField({
    required this.label,
    this.initial,
    this.hint,
    this.required = false,
  });

  final String label;
  final String? initial;
  final String? hint;

  /// 비우면 저장할 수 없다.
  final bool required;
}

class _TextFieldsBody extends StatefulWidget {
  const _TextFieldsBody({required this.fields, required this.saveLabel});

  final List<SheetTextField> fields;
  final String saveLabel;

  @override
  State<_TextFieldsBody> createState() => _TextFieldsBodyState();
}

class _TextFieldsBodyState extends State<_TextFieldsBody> {
  late final _controllers = [
    for (final field in widget.fields)
      TextEditingController(text: field.initial),
  ];
  String? _error;

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    final values = _controllers.map((c) => c.text.trim()).toList();
    for (final (index, field) in widget.fields.indexed) {
      if (field.required && values[index].isEmpty) {
        setState(
          () => _error = '${withJosa(field.label, Josa.eulReul)} 입력해 주세요',
        );
        return;
      }
    }
    Navigator.of(context).pop(values);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.formPadding,
          8,
          AppSizes.formPadding,
          12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            for (final (index, field) in widget.fields.indexed)
              UnderlineField(
                label: field.label,
                controller: _controllers[index],
                hint: field.hint,
                large: false,
                autofocus: index == 0,
                error: index == 0 ? _error : null,
                onChanged: (_) => setState(() => _error = null),
              ),
            PillButton(label: widget.saveLabel, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
