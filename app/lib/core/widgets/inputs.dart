import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'rows.dart';

/// 큰 제목 입력 (밑줄형, 높이 56). 이름, 제목처럼 화면의 주인공인 입력에 쓴다.
class UnderlineField extends StatefulWidget {
  const UnderlineField({
    super.key,
    required this.label,
    this.controller,
    this.initialValue,
    this.hint,
    this.helper,
    this.error,
    this.onChanged,
    this.large = true,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hint;
  final String? helper;
  final String? error;
  final ValueChanged<String>? onChanged;
  final bool large;
  final bool autofocus;

  @override
  State<UnderlineField> createState() => _UnderlineFieldState();
}

class _UnderlineFieldState extends State<UnderlineField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController(text: widget.initialValue);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    final hasError = widget.error != null;
    final lineColor = hasError
        ? AppColors.danger
        : (focused ? AppColors.primary : AppColors.grey200);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(
          widget.label,
          style: AppText.captionStrong.copyWith(
            color: focused ? AppColors.primary : AppColors.grey600,
          ),
        ),
        TextField(
          controller: _controller,
          focusNode: _focus,
          autofocus: widget.autofocus,
          onChanged: widget.onChanged,
          style: (widget.large ? AppText.title : AppText.cardTitle).copyWith(
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: widget.hint,
            contentPadding: const EdgeInsets.only(top: 6, bottom: 10),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: lineColor, width: 2),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: lineColor, width: 2),
            ),
          ),
        ),
        if (hasError)
          Text(
            widget.error!,
            style: AppText.caption.copyWith(color: AppColors.danger),
          )
        else if (widget.helper != null)
          Text(
            widget.helper!,
            style: AppText.caption.copyWith(color: AppColors.grey500),
          ),
      ],
    );
  }
}

/// 연회색 채움 입력 (높이 52, 모서리 14). 선택 입력이나 한마디에 쓴다.
class FilledField extends StatelessWidget {
  const FilledField({
    super.key,
    this.label,
    this.controller,
    this.initialValue,
    this.hint,
    this.onChanged,
    this.maxLines = 1,
    this.keyboardType,
    this.trailing,
    this.background = AppColors.grey50,
    this.semanticLabel,
  });

  final String? label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  final TextInputType? keyboardType;
  final Widget? trailing;
  final Color background;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final field = Container(
      constraints: const BoxConstraints(minHeight: AppSizes.inputHeight),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSizes.radiusInput),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              // 칸 위 글자(label)가 없을 때 화면 낭독기가 읽을 이름.
              label: label ?? semanticLabel,
              textField: true,
              child: TextFormField(
                controller: controller,
                initialValue: controller == null ? initialValue : null,
                onChanged: onChanged,
                maxLines: maxLines,
                minLines: 1,
                keyboardType: keyboardType,
                style: AppText.row.copyWith(fontSize: 16),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: hint,
                  contentPadding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );

    if (label == null) {
      return field;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [FieldLabel(label!), field],
    );
  }
}

/// 댓글과 한마디 입력 칸. 보내면 칸을 비운다.
class CommentComposer extends StatefulWidget {
  const CommentComposer({super.key, required this.onSend, required this.hint});

  final Future<void> Function(String text) onSend;
  final String hint;

  @override
  State<CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends State<CommentComposer> {
  final _text = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty || _sending) {
      return;
    }
    setState(() => _sending = true);
    try {
      await widget.onSend(text);
      // 보낸 뒤에 지운다. 먼저 지우면 실패했을 때 쓴 댓글이 사라진다(실패 토스트는 main의 안전망이 띄운다).
      _text.clear();
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FilledField(
      controller: _text,
      hint: widget.hint,
      background: AppColors.grey100,
      trailing: IconButton(
        tooltip: '보내기',
        onPressed: _sending ? null : _send,
        icon: const Icon(Icons.arrow_upward_rounded, color: AppColors.primary),
      ),
    );
  }
}
