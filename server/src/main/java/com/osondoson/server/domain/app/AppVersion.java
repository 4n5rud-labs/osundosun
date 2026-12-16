package com.osondoson.server.domain.app;

import java.util.Arrays;

/**
 * "1.2.3" 같은 점 세 자리 버전을 비교한다. 빌드 번호(+5)와 꼬리(-beta)는 무시한다.
 */
public final class AppVersion {

  private AppVersion() {
  }

  /** 두 버전을 비교한다. 문자열 비교는 "1.10.0" < "1.9.0"이 되어 버리므로 자리마다 숫자로 비교한다. 빠진 자리는 0으로 친다("1.2"는 "1.2.0"). */
  public static int compare(String left, String right) {
    int[] a = parse(left);
    int[] b = parse(right);
    for (int i = 0; i < 3; i++) {
      if (a[i] != b[i]) {
        return Integer.compare(a[i], b[i]);
      }
    }
    return 0;
  }

  /** version이 than보다 낮으면 true. AppService가 업데이트 필요 여부를 정할 때 쓴다. */
  public static boolean isOlder(String version, String than) {
    return compare(version, than) < 0;
  }

  /** "1.2.3+45"에서 앞의 세 자리만 숫자 배열로. */
  private static int[] parse(String version) {
    String core = version.strip().split("[+-]", 2)[0];
    int[] parts = Arrays.stream(core.split("\\."))
        .limit(3)
        .mapToInt(AppVersion::parsePart)
        .toArray();
    return Arrays.copyOf(parts, 3);
  }

  /** 숫자가 아닌 자리는 0. 이상한 버전 문자열 때문에 500이 나지 않게 한다. */
  private static int parsePart(String part) {
    try {
      return Integer.parseInt(part);
    } catch (NumberFormatException e) {
      return 0;
    }
  }
}
