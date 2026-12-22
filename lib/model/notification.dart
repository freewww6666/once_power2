/// 一条失败明细：哪个文件、什么原因。
///
/// 通知卡片、底部错误浮窗、详情弹窗三处共用这一份：文件名用主题色，
/// [highlight] 是原因里要单独标红的子串（比如目标名 `c.jpg`）。
class ErrorEntry {
  const ErrorEntry({required this.name, required this.reason, this.highlight});

  /// 文件名；只有一句纯文本的错误传空串。
  final String name;

  /// 原因（普通前景色）。
  final String reason;

  /// 原因里要标红的子串，找不到就整段按普通色画。
  final String? highlight;

  @override
  String toString() => name.isEmpty ? reason : '$name $reason';
}

/// 一次错误提示的完整内容：标题 + 概要 + 若干明细。
///
/// [summary] 是通知卡片上的一行计数（如「选中 3 个中 1 个失败」），
/// 详情弹窗里单独一行展示；[entries] 是两列表格的数据源。
class ErrorReport {
  const ErrorReport({
    required this.title,
    required this.entries,
    this.summary = '',
  });

  final String title;
  final String summary;
  final List<ErrorEntry> entries;
}

/// 一次重命名（或撤销）里失败的那一条：哪条、为什么。
class RenameFailure {
  RenameFailure({
    required this.original,
    required this.message,
    this.highlight,
  });

  /// 动手前的文件名。
  final String original;

  /// 给用户看的原因，已经翻译好。
  final String message;

  /// 原因里要标红的子串（目标名），没有则为空。
  final String? highlight;

  ErrorEntry toEntry() =>
      ErrorEntry(name: original, reason: message, highlight: highlight);

  @override
  String toString() => 'RenameFailure(original: $original, message: $message)';
}
