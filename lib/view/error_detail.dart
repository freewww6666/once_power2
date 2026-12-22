import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:once_power/config/theme/theme.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/constant/number.dart';
import 'package:once_power/model/notification.dart';
import 'package:once_power/widget/base/dialog.dart';
import 'package:once_power/widget/base/error_text.dart';
import 'package:once_power/widget/base/text.dart';

/// 错误详情弹窗：两列表格，左列文件名（主题色），右列原因（目标名红色）。
///
/// 通知卡片和底部错误浮窗点开的是同一张表。用 [EasyDialog] 和其余弹窗保持
/// 同一套（居中标题 + 底部按钮），只读内容只留一个「关闭」。
class ErrorDetailDialog extends StatelessWidget {
  const ErrorDetailDialog({super.key, required this.report});

  final ErrorReport report;

  static TextStyle? _textStyle(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13);

  static const EdgeInsets _padHead = EdgeInsets.symmetric(
    horizontal: AppNumber.paddingMedium,
    vertical: AppNumber.paddingSmall,
  );

  Map<int, TableColumnWidth> _columns(BuildContext context) {
    // 文件名列按内容里的长名字量，封顶在弹窗宽度的一半，剩下的给原因。
    double widest = 0;
    for (final ErrorEntry entry in report.entries) {
      if (entry.name.isEmpty) continue;
      final TextPainter painter = TextPainter(
        text: TextSpan(text: entry.name, style: _textStyle(context)),
        textDirection: Directionality.of(context),
        maxLines: 1,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      widest = widest > painter.width ? widest : painter.width;
      painter.dispose();
    }
    final double nameWidth = (widest + _padHead.horizontal).clamp(96.0, 240.0);
    return <int, TableColumnWidth>{
      0: FixedColumnWidth(nameWidth),
      1: const FlexColumnWidth(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final Color line = context.tableLine;
    final Color headColor = Theme.of(context).hintColor;
    final Map<int, TableColumnWidth> columns = _columns(context);
    return EasyDialog(
      title: report.title,
      width: 600,
      // 只读弹窗：只有「关闭」一个按钮，Enter 不该把它关掉。
      saveLabel: context.tr(AppL10n.logClose),
      onSave: () {},
      hideCancel: true,
      submitOnEnter: false,
      padding: const .symmetric(horizontal: AppNumber.padding),
      child: ScrollConfiguration(
        // 表格里那条滚轮压在细密的表格线上很难看；内容可滚，但不画滚轮。
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (report.summary.isNotEmpty) ...<Widget>[
                BaseText(report.summary, fontSize: 13, color: headColor),
                const SizedBox(height: AppNumber.spaceMedium),
              ],
              Table(
                columnWidths: columns,
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                border: TableBorder(
                  top: BorderSide(color: line),
                  bottom: BorderSide(color: line),
                  left: BorderSide(color: line),
                  right: BorderSide(color: line),
                  horizontalInside: BorderSide(color: line),
                  verticalInside: BorderSide(color: line),
                ),
                children: <TableRow>[
                  TableRow(
                    children: <Widget>[
                      _cell(
                        BaseText(
                          context.tr(AppL10n.notifyErrorDetailName),
                          fontSize: 13,
                          color: headColor,
                        ),
                      ),
                      _cell(
                        BaseText(
                          context.tr(AppL10n.notifyErrorDetailReason),
                          fontSize: 13,
                          color: headColor,
                        ),
                      ),
                    ],
                  ),
                  for (final ErrorEntry entry in report.entries)
                    TableRow(
                      children: <Widget>[
                        _cell(
                          Text.rich(
                            TextSpan(
                              children: errorEntrySpans(
                                context,
                                ErrorEntry(name: entry.name, reason: ''),
                                fontSize: 13,
                                nameColor: Theme.of(context)
                                    .colorScheme
                                    .primary,
                              ),
                            ),
                          ),
                        ),
                        _cell(
                          Text.rich(
                            TextSpan(
                              children: errorEntrySpans(
                                context,
                                ErrorEntry(
                                  name: '',
                                  reason: entry.reason,
                                  highlight: entry.highlight,
                                ),
                                fontSize: 13,
                              ),
                            ),
                            maxLines: null,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(Widget child) => Padding(padding: _padHead, child: child);
}
