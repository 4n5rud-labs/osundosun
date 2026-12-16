package com.osondoson.server.domain.notification;

/** 이름 뒤에 붙는 조사. 받침이 있으면 "이", 없으면 "가"처럼 고른다. 한글이 아니면 받침 없는 쪽으로 친다. */
public final class KoreanParticle {

  private static final char HANGUL_FIRST = 0xAC00;
  private static final char HANGUL_LAST = 0xD7A3;
  private static final int FINAL_CONSONANTS = 28;

  private KoreanParticle() {
  }

  /** 주격 조사를 붙인다. "엄마" → "엄마가", "준혁" → "준혁이". Notifier의 {actor} 치환이 쓴다. */
  public static String subject(String word) {
    return word + pick(word, "이", "가");
  }

  /** "이에요/예요"를 붙인다. "엄마예요", "준혁이에요". */
  public static String copula(String word) {
    return word + pick(word, "이에요", "예요");
  }

  /** 마지막 글자의 받침으로 고른다. 한글 음절은 (글자 - 0xAC00) % 28이 0이면 받침이 없다(유니코드 한글 음절 배열 규칙). */
  private static String pick(String word, String withFinal, String withoutFinal) {
    if (word.isEmpty()) {
      return withoutFinal;
    }
    char last = word.charAt(word.length() - 1);
    if (last < HANGUL_FIRST || last > HANGUL_LAST) {
      return withoutFinal;
    }
    if ((last - HANGUL_FIRST) % FINAL_CONSONANTS == 0) {
      return withoutFinal;
    }
    return withFinal;
  }
}
