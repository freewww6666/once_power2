import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_calendar/flutter_calendar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:once_power/constant/icon.dart';
import 'package:once_power/constant/l10n.dart';
import 'package:once_power/core/format.dart';
import 'package:once_power/provider/input.dart';
import 'package:once_power/provider/toggle.dart';
import 'package:once_power/widget/action/input.dart';
import 'package:once_power/widget/action/item.dart';

class ModifyInput extends ConsumerWidget {
  const ModifyInput({super.key});

  /// 输入框里能解析出日期时，上下键改成前一天 / 后一天。
  KeyEventResult _stepDate(WidgetRef ref, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final LogicalKeyboardKey key = event.logicalKey;
    final int delta;
    if (key == LogicalKeyboardKey.arrowUp) {
      delta = -1;
    } else if (key == LogicalKeyboardKey.arrowDown) {
      delta = 1;
    } else {
      return KeyEventResult.ignored;
    }
    final DateTime? current = parseModifyDate(ref.read(modifyProvider));
    if (current == null) return KeyEventResult.ignored;
    ref
        .read(modifyProvider.notifier)
        .update(formatModifyDate(current.add(Duration(days: delta))));
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ActionItem(
      tip: context.tr(AppL10n.ignore),
      icon: AppIcons.cases,
      checked: ref.watch(isIgnoreCaseProvider),
      onIconPressed: ref.read(isIgnoreCaseProvider.notifier).toggle,
      child: EasyInput(
        hintText: context.tr(AppL10n.modify),
        value: ref.watch(modifyProvider),
        onChanged: ref.read(modifyProvider.notifier).update,
        onKeyEvent: (KeyEvent event) => _stepDate(ref, event),
        suffixIcon: AppIcons.today,
        suffixTip: context.tr(AppL10n.today),
        onSuffixPressed: () {
          ref
              .read(modifyProvider.notifier)
              .update(formatModifyDate(DateTime.now()));
        },
        onSuffixLongPressed: () async {
          // 弹窗要等用户点，await 之后再碰 ref 时这个 widget 可能已经销毁了；
          // 先把 notifier 和输入框当前值取到手里，回来只调它的 update。
          final Modify modify = ref.read(modifyProvider.notifier);
          // 输入框里已经有日期就接着它往下选，没有或解析不了才用今天。
          final DateTime initial =
              parseModifyDate(ref.read(modifyProvider)) ?? DateTime.now();
          final DateTime? picked = await showCalendarDatePicker(
            context,
            selectedDate: initial,
          );
          if (picked == null) return;
          modify.update(formatModifyDate(picked));
        },
      ),
    );
  }
}
