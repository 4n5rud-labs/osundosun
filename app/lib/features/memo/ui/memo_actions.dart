import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/util/korean.dart';
import '../../../core/widgets/widgets.dart';
import '../data/memo_models.dart';

/// 메모 값 복사. 복사했다는 토스트까지.
Future<void> copyMemoField(BuildContext context, MemoField field) async {
  await Clipboard.setData(ClipboardData(text: field.value));
  if (context.mounted) {
    showSuccessToast(context, '${withJosa(field.label, Josa.eulReul)} 복사했어요');
  }
}

/// 전화 앱을 번호가 채워진 채로 연다. 바로 걸지는 않는다.
Future<void> dialMemoField(BuildContext context, MemoField field) async {
  final number = field.value.replaceAll(RegExp(r'[^0-9]'), '');
  final opened = await launchUrl(Uri(scheme: 'tel', path: number));
  if (!opened && context.mounted) {
    showSuccessToast(context, '전화 앱을 열지 못했어요');
  }
}
