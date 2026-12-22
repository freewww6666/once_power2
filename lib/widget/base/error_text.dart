import 'package:material_ui/material_ui.dart';

import 'package:once_power/constant/number.dart';
import 'package:once_power/model/notification.dart';

/// 错误明细的富文本：文件名用主题色，原因里的 [ErrorEntry.highlight] 用错误色。
///
/// 通知卡片和底部浮窗共用这一份，保证「原名主题色、目标名红色」在两处一致。
/// [fontSize] 不传走主题正文；两列详情弹窗里传 13，底部浮窗传 12。
List<InlineSpan> errorEntrySpans(
  BuildContext context,
  ErrorEntry entry, {
  double? fontSize,
  Color? nameColor,
  Color? highlightColor,
}) {
  final ThemeData theme = Theme.of(context);
  final Color primary = nameColor ?? theme.colorScheme.primary;
  final Color error = highlightColor ?? theme.colorScheme.error;
  final TextStyle base =
      theme.textTheme.bodyMedium?.copyWith(fontSize: fontSize) ??
      TextStyle(fontSize: fontSize);
  final List<InlineSpan> spans = <InlineSpan>[];

  if (entry.name.isNotEmpty) {
    spans.add(
      TextSpan(
        text: entry.name,
        style: base.copyWith(color: primary, fontWeight: FontWeight.w500),
      ),
    );
    spans.add(const TextSpan(text: ' '));
  }

  final String? mark = entry.highlight;
  if (mark != null && mark.isNotEmpty) {
    final int at = entry.reason.indexOf(mark);
    if (at >= 0) {
      if (at > 0) {
        spans.add(TextSpan(text: entry.reason.substring(0, at), style: base));
      }
      spans.add(
        TextSpan(
          text: mark,
          style: base.copyWith(color: error, fontWeight: FontWeight.w500),
        ),
      );
      final int rest = at + mark.length;
      if (rest < entry.reason.length) {
        spans.add(TextSpan(text: entry.reason.substring(rest), style: base));
      }
      return spans;
    }
  }
  spans.add(TextSpan(text: entry.reason, style: base));
  return spans;
}

/// 一段错误明细：图标位之后的那一行文字。
class ErrorEntryText extends StatelessWidget {
  const ErrorEntryText(
    this.entry, {
    super.key,
    this.fontSize,
    this.maxLines = 1,
  });

  final ErrorEntry entry;
  final double? fontSize;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(children: errorEntrySpans(context, entry, fontSize: fontSize)),
      maxLines: maxLines,
      overflow: maxLines == null ? TextOverflow.clip : TextOverflow.ellipsis,
    );
  }
}

/// 错误明细区：只让明细滚动，标题和概览留在卡片顶部固定可见。
///
/// 高度封顶到窗口的 60%（扣掉标题、概览、按钮的预留），超出部分在区内滚动。
/// 这样多条错误不会把整张卡片顶出窗口，也不会连标题一起滚走。滚动方向保持
/// 正序（从第一条开始），不反向，避免一弹出来就停在末尾。
class ErrorRowsView extends StatelessWidget {
  const ErrorRowsView(this.rows, {super.key, this.fontSize = 13});

  final List<ErrorEntry> rows;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    // 标题、概览、内边距、关闭按钮加起来大约占这些高度，先扣掉再取 60%。
    const double reserved = 96;
    final double limit = MediaQuery.sizeOf(context).height * 0.6 - reserved;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: limit > 80 ? limit : 80),
      child: ScrollConfiguration(
        // 通知卡片里的滚动条又细又挤，直接藏掉，留干净的文字区。
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppNumber.spaceSmall,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final ErrorEntry row in rows)
                ErrorEntryText(row, fontSize: fontSize, maxLines: null),
            ],
          ),
        ),
      ),
    );
  }
}
