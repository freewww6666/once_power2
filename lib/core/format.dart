/// 展示用的格式化函数：把元信息变成人类可读的字符串，不做任何解析。
///
/// 只有 [formatModifyDate] 会读「设置」里的日期格式 —— 那是用户点「今天」
/// 时写进输入框的内容，属于格式的一部分；其余函数都是纯函数。
library;

import 'package:once_power/constant/key.dart';
import 'package:once_power/enmu/date.dart';
import 'package:once_power/service/storage.dart';

/// 1023 B / 1.5 KB / 12.34 MB / 1.23 GB
///
/// [bytes] 是 Rust 侧 `u64`，经 FRB 过桥后是 [BigInt]，所以这里不接收 int。
String formatFileSize(BigInt bytes) {
  const List<String> units = <String>['KB', 'MB', 'GB', 'TB'];
  final double raw = bytes.toDouble();
  if (raw < 1024) return '$bytes B';

  double size = raw / 1024;
  int unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  // 与旧版一致：KB 保留一位小数，其余两位。
  return '${size.toStringAsFixed(unit == 0 ? 1 : 2)} ${units[unit]}';
}

/// 两位数补零：`3` → `03`。
String _two(int value) => value.toString().padLeft(2, '0');

/// 视频播放进度：`1:05 / 3:20`。
String formatVideoTime(Duration total, Duration current) {
  String pad(int value) => value.toString().padLeft(2, '0');
  return '${current.inMinutes}:${pad(current.inSeconds.remainder(60))} / '
      '${total.inMinutes}:${pad(total.inSeconds.remainder(60))}';
}

/// 毫秒时间戳 → `2026-11-26 23:41:05`。
///
/// Rust 侧的 created / modified / accessed / capture 都是毫秒；为 null 时给一个
/// 占位符，免得 tooltip 里出现半行空白。
///
/// [utc] 只给「拍摄时间」用：EXIF 里存的是相机本地墙上时间，Rust 解析时按 UTC
/// 编码成时间戳（见 `av.rs::parse_capture`），所以取回来也要按 UTC 显示，才是
/// 相机上看到的那个时刻。文件系统时间是真的 epoch，走本地时区。
String formatDateTime(int? milliseconds, {bool utc = false}) {
  if (milliseconds == null) return '—';
  final DateTime time = DateTime.fromMillisecondsSinceEpoch(
    milliseconds,
    isUtc: utc,
  );
  return '${time.year}-${_two(time.month)}-${_two(time.day)} '
      '${_two(time.hour)}:${_two(time.minute)}:${_two(time.second)}';
}

/// 「修改」输入框里点「今天」时写进去的日期串，格式来自设置页的
/// 「替换和保留模式日期格式」：`20261130` / `2026-11-30` / `2026年11月30日`
/// 这些。
///
/// 和重命名里 `{日期}` 用的那套不是一回事：那个按位数从 `yyyyMMddHHmmss`
/// 里截前几位（可以精确到秒），这个只到日，是当成一段固定文本塞进名字里的。
String formatModifyDate(DateTime time) {
  final RuleDate style = StorageService.getEnum(
    AppKeys.ruleDate,
    RuleDate.values,
  );
  final RuleDateSeparator separator = StorageService.getEnum(
    AppKeys.ruleDateSeparator,
    RuleDateSeparator.values,
  );
  final String year = time.year.toString();
  final String month = _two(time.month);
  final String day = _two(time.day);
  final List<String> parts = <String>[
    year,
    if (!style.isY) month,
    if (style.isYMD) day,
  ];
  return switch (separator) {
    RuleDateSeparator.none => parts.join(),
    RuleDateSeparator.space => parts.join(' '),
    RuleDateSeparator.dash => parts.join('-'),
    RuleDateSeparator.underscore => parts.join('_'),
    RuleDateSeparator.dot => parts.join('.'),
    // 中文这一档是「单位」不是分隔符：年、月、日各自带在数字后面。
    RuleDateSeparator.chinese => switch (style) {
      RuleDate.yMD => '$year年$month月$day日',
      RuleDate.ym => '$year年$month月',
      RuleDate.y => '$year年',
    },
  };
}

/// 把「修改」输入框里的日期串解析回 DateTime，和 [formatModifyDate] 对称。
///
/// 故意做得宽松：当前设置能生成的六种分隔符格式（含中文「年月日」）、紧凑
/// 写法 `20261130`、`2026-11-30` 这类 ISO 写法，以及用户手输时只给到年 / 年月
/// 的情况都认。认不出来返回 null，调用方据此决定弹窗用不用这个值。
DateTime? parseModifyDate(String input) {
  final String text = input.trim();
  if (text.isEmpty) return null;

  // 把所有数字段抽出来：- _ . 空格 或「年月日」都能一起处理。
  final List<int> parts = <int>[];
  for (final Match m in RegExp(r'\d+').allMatches(text)) {
    final int? n = int.tryParse(m.group(0)!);
    if (n != null) parts.add(n);
  }
  if (parts.isEmpty) return null;

  late final int year;
  late final int month;
  late final int day;
  if (parts.length >= 3) {
    year = parts[0];
    month = parts[1];
    day = parts[2];
  } else if (parts.length == 2) {
    // 「2026 11」这种两段：给到年月，日补 1。
    year = parts[0];
    month = parts[1];
    day = 1;
  } else {
    // 只有一段：按位数判断是 yyyyMMdd / yyyyMM / yyyy。
    final String digits = parts.single.toString();
    if (digits.length >= 8) {
      year = int.parse(digits.substring(0, 4));
      month = int.parse(digits.substring(4, 6));
      day = int.parse(digits.substring(6, 8));
    } else if (digits.length == 6) {
      year = int.parse(digits.substring(0, 4));
      month = int.parse(digits.substring(4, 6));
      day = 1;
    } else if (digits.length == 4) {
      year = int.parse(digits);
      month = 1;
      day = 1;
    } else {
      return null;
    }
  }

  if (year < 1 ||
      year > 9999 ||
      month < 1 ||
      month > 12 ||
      day < 1 ||
      day > 31) {
    return null;
  }
  final DateTime result = DateTime(year, month, day);
  // DateTime 会把 2 月 30 日自动进位成 3 月 2 日，挡掉这种非法输入。
  if (result.month != month || result.day != day) return null;
  return result;
}
