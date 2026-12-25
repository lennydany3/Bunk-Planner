import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'line_row.dart';

/// A list row to type in.
class TextRow extends StatefulWidget {
  const TextRow({
    super.key,
    required this.title,
    required this.controller,
    this.isNumber = false,
    this.longest = 24,
    this.isLast = false,
  });

  final String title;
  final TextEditingController controller;

  /// Digits only.
  final bool isNumber;
  final int longest;

  /// Closes the keyboard instead of moving to the next row.
  final bool isLast;

  @override
  State<TextRow> createState() => _TextRowState();
}

class _TextRowState extends State<TextRow> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.isNumber) _focus.addListener(_focusChanged);
  }

  /// Typing replaces the number that is there.
  void _focusChanged() {
    if (_focus.hasFocus) _selectAll();
  }

  /// A 0 is never added to, also when it is tapped again.
  void _tapped() {
    if (widget.isNumber && widget.controller.text == '0') _selectAll();
  }

  void _selectAll() => widget.controller.selection = TextSelection(
    baseOffset: 0,
    extentOffset: widget.controller.text.length,
  );

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: _focus.requestFocus,
        child: Container(
          height: 56,
          decoration: const BoxDecoration(border: Border(bottom: LineRow.line)),
          child: Row(
            children: [
              Text(
                widget.title,
                maxLines: 1,
                style: AppTextStyles.row.copyWith(
                  color: AppColors.greyHeadline,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  onTap: _tapped,
                  textAlign: TextAlign.right,
                  style: AppTextStyles.row.copyWith(color: AppColors.white),
                  cursorColor: AppColors.white,
                  cursorWidth: 2,
                  keyboardAppearance: Brightness.dark,
                  keyboardType: widget.isNumber
                      ? TextInputType.number
                      : TextInputType.text,
                  textCapitalization: widget.isNumber
                      ? TextCapitalization.none
                      : TextCapitalization.words,
                  textInputAction: widget.isLast
                      ? TextInputAction.done
                      : TextInputAction.next,
                  inputFormatters: [
                    if (widget.isNumber) FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(widget.longest),
                  ],
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
