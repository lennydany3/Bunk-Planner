import 'package:flutter/widgets.dart';

/// Moves the text and controls of a page sideways. `PageFrame` uses it for
/// everything except the picture, which changes in place.
class PageSlide extends InheritedWidget {
  const PageSlide({
    super.key,
    required this.offset,
    this.leaving = false,
    required super.child,
  });

  /// In page widths: 0 is in place, -1 is off to the left.
  final Animation<Offset> offset;

  /// The page is on its way out and gave its picture to the next one.
  final bool leaving;

  static bool isLeaving(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PageSlide>()?.leaving ?? false;

  /// Wraps [child] so it moves with the page, if the page moves at all.
  static Widget wrap(BuildContext context, Widget child) {
    final slide = context.dependOnInheritedWidgetOfExactType<PageSlide>();
    if (slide == null) return child;
    return SlideTransition(position: slide.offset, child: child);
  }

  @override
  bool updateShouldNotify(PageSlide oldWidget) =>
      oldWidget.offset != offset || oldWidget.leaving != leaving;
}
