/// 이름 뒤에 붙는 조사를 받침에 맞춰 고른다. 호칭은 사람마다 달라서 문구에 고정할 수 없다.
///
/// ```dart
/// withJosa('아빠', Josa.eunNeun) // 아빠는
/// withJosa('동생', Josa.iGa)     // 동생이
/// ```
enum Josa {
  eunNeun('은', '는'),
  iGa('이', '가'),
  eulReul('을', '를'),
  gwaWa('과', '와'),
  euroRo('으로', '로'),
  iYa('이야', '야');

  const Josa(this.withBatchim, this.withoutBatchim);

  final String withBatchim;
  final String withoutBatchim;
}

String withJosa(String word, Josa josa) {
  if (word.isEmpty) {
    return word;
  }
  final last = word.codeUnitAt(word.length - 1);
  final isHangul = last >= 0xAC00 && last <= 0xD7A3;
  if (!isHangul) {
    return '$word${josa.withoutBatchim}';
  }

  final batchim = (last - 0xAC00) % 28;
  // (으)로는 ㄹ 받침 뒤에서 "로"를 쓴다.
  final rieul = batchim == 8;
  if (batchim == 0 || (josa == Josa.euroRo && rieul)) {
    return '$word${josa.withoutBatchim}';
  }
  return '$word${josa.withBatchim}';
}
