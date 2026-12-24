import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/dot_tone.dart';
import 'dot_picture.dart';
import 'page_glitch.dart';

/// The layout shared by all screens: top row, headline, picture, content and
/// a pinned bottom.
///
/// Spare height goes between content and bottom. When there is too little,
/// the picture gets shorter first, then [contentGap], then the content
/// scrolls.
class PageFrame extends StatelessWidget {
  const PageFrame({
    super.key,
    this.topLeft,
    this.topRight,
    required this.headline,
    this.headlineGap = 16,
    this.picture,
    this.pictureShape = 390 / 321,
    this.smallestPicture = 120,
    this.onPicture,
    this.contentGap = 0,
    required this.content,
    this.contentScrolls = true,
    this.bottom = const SizedBox.shrink(),
  });

  static const sideMargin = 20.0;

  final Widget? topLeft;
  final Widget? topRight;
  final Widget headline;

  /// Space between the headline and what follows.
  final double headlineGap;
  final Widget? picture;

  /// Width divided by height.
  final double pictureShape;
  final double smallestPicture;

  /// Sits on the picture, near its bottom left corner.
  final Widget? onPicture;
  final double contentGap;
  final Widget content;

  /// Off for content that fits itself into the height it gets.
  final bool contentScrolls;

  /// Includes its own space to the bottom edge.
  final Widget bottom;

  @override
  Widget build(BuildContext context) {
    final picture = this.picture;
    final tone = picture is DotPicture ? picture.tone : DotTone.skip;
    final glitch = PageGlitch.of(context);
    final keepsPicture = glitch?.betweenRoutes ?? false;
    final isLeaving = glitch?.leaving ?? false;
    return CustomMultiChildLayout(
      delegate: _FrameLayout(
        shape: picture == null ? null : pictureShape,
        smallestPicture: smallestPicture,
        contentGap: contentGap,
      ),
      children: [
        LayoutId(
          id: _Slot.top,
          child: GlitchLayer(
            tone: tone,
            isAbovePicture: true,
            child: _Top(
              left: topLeft,
              right: topRight,
              headline: headline,
              gap: headlineGap,
            ),
          ),
        ),
        if (picture != null)
          LayoutId(
            id: _Slot.picture,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (keepsPicture)
                  GlitchLayer(tone: tone, child: picture)
                else if (!isLeaving)
                  picture,
                if (onPicture case final child?)
                  Positioned(left: sideMargin, bottom: 16, child: child),
              ],
            ),
          ),
        LayoutId(
          id: _Slot.content,
          child: GlitchLayer(
            tone: tone,
            child: contentScrolls
                ? SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: sideMargin),
                    child: content,
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: sideMargin),
                    child: content,
                  ),
          ),
        ),
        LayoutId(
          id: _Slot.bottom,
          child: GlitchLayer(
            tone: tone,
            isPinnedToBottom: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: sideMargin),
              child: bottom,
            ),
          ),
        ),
      ],
    );
  }
}

class _Top extends StatelessWidget {
  const _Top({
    required this.left,
    required this.right,
    required this.headline,
    required this.gap,
  });

  final Widget? left;
  final Widget? right;
  final Widget headline;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(PageFrame.sideMargin, 14, 0, gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.only(right: PageFrame.sideMargin),
              child: Row(
                children: [
                  Expanded(
                    child: Align(alignment: Alignment.centerLeft, child: left),
                  ),
                  ?right,
                ],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Padding(padding: const EdgeInsets.only(right: 12), child: headline),
        ],
      ),
    );
  }
}

enum _Slot { top, picture, content, bottom }

class _FrameLayout extends MultiChildLayoutDelegate {
  _FrameLayout({
    required this.shape,
    required this.smallestPicture,
    required this.contentGap,
  });

  static const _smallestGap = 12.0;

  final double? shape;
  final double smallestPicture;
  final double contentGap;

  @override
  void performLayout(Size size) {
    final wide = BoxConstraints.tightFor(width: size.width);
    final top = layoutChild(_Slot.top, wide).height;
    final bottom = layoutChild(_Slot.bottom, wide).height;
    final space = math.max(0.0, size.height - top - bottom);

    final shape = this.shape;
    final ideal = shape == null ? 0.0 : size.width / shape;
    final smallest = math.min(ideal, smallestPicture);
    final content = layoutChild(
      _Slot.content,
      wide.copyWith(
        maxHeight: math.max(
          0,
          space - smallest - math.min(contentGap, _smallestGap),
        ),
      ),
    ).height;
    final gap = math.min(contentGap, space - smallest - content);
    final picture = math.max(0.0, math.min(ideal, space - content - gap));

    positionChild(_Slot.top, Offset.zero);
    if (hasChild(_Slot.picture)) {
      layoutChild(
        _Slot.picture,
        BoxConstraints.tight(Size(size.width, picture)),
      );
      positionChild(_Slot.picture, Offset(0, top));
    }
    positionChild(_Slot.content, Offset(0, top + picture + gap));
    positionChild(_Slot.bottom, Offset(0, size.height - bottom));
  }

  @override
  bool shouldRelayout(_FrameLayout oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.smallestPicture != smallestPicture ||
      oldDelegate.contentGap != contentGap;
}
