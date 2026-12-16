import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/app_failure.dart';
import '../model/mascot_color.dart';
import '../router/routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'buttons.dart';
import 'feedback.dart';
import 'mascot.dart';
import 'update_button.dart';

/// 실패 화면 본문: 캐릭터 하나, 제목 한 줄, 설명 한 줄, 버튼 하나(서버 문제만 둘).
class FailureView extends StatelessWidget {
  const FailureView({super.key, required this.failure, this.onRetry});

  final AppFailure failure;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final copy = _FailureCopy.of(failure);

    final List<Widget> actions = switch (failure) {
      NetworkFailure() => [PillButton(label: '다시 시도하기', onPressed: onRetry)],
      ServerFailure() => [
        PillButton(label: '다시 시도하기', onPressed: onRetry),
        PillButton(
          label: '홈으로',
          tone: ButtonTone.neutral,
          onPressed: () => context.go(Routes.home),
        ),
      ],
      GoneFailure(:final what) => [
        PillButton(
          label: what == GoneWhat.photo ? '앨범으로 가기' : '홈으로 가기',
          onPressed: () =>
              context.go(what == GoneWhat.photo ? Routes.album : Routes.home),
        ),
      ],
      InviteExpiredFailure() || InviteInvalidFailure() => [
        PillButton(
          label: '링크 다시 붙여넣기',
          onPressed: onRetry ?? () => context.go(Routes.joinLink),
        ),
      ],
      UpdateRequiredFailure() => [const UpdateButton()],
      ValidationFailure() => [PillButton(label: '다시 시도하기', onPressed: onRetry)],
      SignedOutFailure() => [
        PillButton(
          label: '다시 로그인하기',
          onPressed: () => context.go(Routes.start),
        ),
      ],
    };

    return Column(
      children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  const Mascot(
                    color: MascotColor.lavender,
                    size: AppSizes.mascotLg,
                    pose: MascotPose.rest,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    copy.title,
                    textAlign: TextAlign.center,
                    style: AppText.heading,
                  ),
                  Text(
                    copy.body,
                    textAlign: TextAlign.center,
                    style: AppText.row.copyWith(color: AppColors.grey600),
                  ),
                ],
              ),
            ),
          ),
        ),
        BottomActionBar(children: actions),
      ],
    );
  }
}

class _FailureCopy {
  const _FailureCopy(this.title, this.body);

  final String title;
  final String body;

  static _FailureCopy of(AppFailure failure) {
    return switch (failure) {
      NetworkFailure() => const _FailureCopy(
        '인터넷 연결이 끊겼어요',
        '와이파이나 데이터를 켠 뒤 다시 시도해 주세요.',
      ),
      ServerFailure() => const _FailureCopy(
        '잠시 문제가 생겼어요',
        '저희 쪽 문제예요. 조금 뒤에 다시 열어 주세요.',
      ),
      GoneFailure(:final what) => _goneCopy(what),
      InviteExpiredFailure() => const _FailureCopy(
        '초대 링크가 만료됐어요',
        '초대 링크는 24시간 동안만 쓸 수 있어요. 초대한 가족에게 새 링크를 받아 주세요.',
      ),
      InviteInvalidFailure() => const _FailureCopy(
        '쓸 수 없는 초대 링크예요',
        '링크가 잘렸거나 가족이 새 링크를 받았어요. 초대한 가족에게 새 링크를 받아 주세요.',
      ),
      UpdateRequiredFailure() => const _FailureCopy(
        '새 버전이 나왔어요',
        '업데이트해야 가족 소식을 계속 볼 수 있어요.',
      ),
      ValidationFailure(:final message) => _FailureCopy(
        message,
        '입력한 내용을 확인해 주세요.',
      ),
      SignedOutFailure() => const _FailureCopy(
        '다시 로그인해 주세요',
        '오래 쓰지 않아 로그인이 풀렸어요. 지난번과 같은 방법으로 들어오면 가족이 그대로 있어요.',
      ),
    };
  }

  static _FailureCopy _goneCopy(GoneWhat what) {
    final title = switch (what) {
      GoneWhat.photo => '이미 지워진 사진이에요',
      GoneWhat.memo => '이미 지워진 메모예요',
      GoneWhat.event => '이미 지워진 일정이에요',
      GoneWhat.poll => '이미 지워진 투표예요',
      GoneWhat.content => '이미 지워진 내용이에요',
    };
    final body = what == GoneWhat.photo
        ? '올린 가족이 지웠거나 폴더를 옮겼어요.'
        : '가족 중 누군가 지웠어요.';
    return _FailureCopy(title, body);
  }
}

/// [AsyncValue]를 받아 불러오는 중, 실패, 내용을 나눠 그린다.
///
/// Spring으로 치면 컨트롤러 어드바이스처럼, 화면마다 같은 로딩과 에러 처리를 반복하지 않게 한다.
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({
    super.key,
    required this.value,
    required this.builder,
    this.onRetry,
    this.skeletonRows = 4,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback? onRetry;
  final int skeletonRows;

  @override
  Widget build(BuildContext context) {
    // 순서가 중요하다. 내용이 있으면 내용을, 없는데 오류가 있으면 실패 화면을 먼저 본다.
    // Riverpod 3은 실패한 provider를 스스로 다시 부르는데, 그동안 상태가 "불러오는 중(+오류)"으로 남는다.
    // 예전처럼 AsyncLoading이면 무조건 스켈레톤을 그리면, 서버에 닿지 못할 때 다시 부르기가 끝날 때까지
    // 수십 초 동안 화면이 멈춘 것처럼 보였다(2026-11-05 홈, 캘린더). 그래서 hasValue, hasError로 나눈다.
    if (value.hasValue) {
      return builder(value.requireValue);
    }
    if (value.hasError) {
      final error = value.error;
      return FailureView(
        failure: error is AppFailure ? error : const ServerFailure(),
        onRetry: onRetry,
      );
    }
    return SkeletonList(rows: skeletonRows);
  }
}

/// 라우터에서 바로 띄우는 실패 화면 (업데이트 필요 등).
class FailureScreen extends StatelessWidget {
  const FailureScreen({super.key, required this.failure});

  final AppFailure failure;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: FailureView(failure: failure)),
    );
  }
}
