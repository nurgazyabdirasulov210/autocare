import 'package:flutter/material.dart';

import 'extensions/extensions.dart';

class AssetOr extends StatelessWidget {
  const AssetOr(this.path, this.hint, {super.key, this.width, this.height});
  final String path;
  final String hint;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) => Image.asset(
        path,
        width: width,
        height: height,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Container(
          width: width,
          height: height,
          color: context.colors.surfaceContainerHighest,
          alignment: Alignment.center,
          child: Text(
            hint,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: context.colors.onSurface),
          ),
        ),
      );
}

class RefLayout extends StatelessWidget {
  const RefLayout({
    super.key,
    required this.title,
    required this.year,
    required this.image,
    required this.specs,
    required this.details,
    required this.button,
    required this.onButton,
    required this.onAction,
    this.actionIcon = Icons.bolt,
    this.extra = const [],
    this.heroTag,
  });

  final String title;
  final String year;
  final Widget image;
  final List<(String, String)> specs;
  final List<(String, String)> details;
  final String button;
  final VoidCallback onButton;
  final VoidCallback onAction;
  final IconData actionIcon;
  final List<Widget> extra;
  final Object? heroTag;

  Widget _pair(BuildContext context, (String, String) item) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.$1,
            style: TextStyle(
              fontSize: 13,
              color: context.colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            item.$2,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: context.colors.onSurface,
              letterSpacing: -0.4,
              height: 1.25,
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final back = context.colors.surfaceContainerHighest;
    final paper = context.colors.surface;
    final ink = context.colors.onSurface;
    final subtle = context.colors.onSurfaceVariant;
    final big = TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w600,
      color: ink,
      letterSpacing: -1.2,
      height: 1.08,
    );

    final imageWidget = heroTag != null
        ? Hero(tag: heroTag!, child: image)
        : image;

    return Scaffold(
      backgroundColor: back,
      body: SafeArea(
        bottom: false,
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (Navigator.canPop(context))
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor:
                              context.colors.secondaryContainer,
                        ),
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.arrow_back, color: ink),
                      ),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: big,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(year, style: big.copyWith(color: subtle)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: context.colors.secondaryContainer,
                    ),
                    onPressed: onAction,
                    icon: Icon(actionIcon, color: ink),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 195,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: imageWidget,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
              decoration: BoxDecoration(
                color: paper,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IntrinsicHeight(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (var i = 0; i < specs.length; i++) ...[
                          if (i > 0)
                            VerticalDivider(
                              color: context.colors.outlineVariant,
                              width: 16,
                            ),
                          Expanded(child: _pair(context, specs[i])),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < details.length; i++) ...[
                        if (i > 0) const SizedBox(width: 16),
                        Expanded(child: _pair(context, details[i])),
                      ],
                    ],
                  ),
                  ...extra,
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        color: paper,
        padding: EdgeInsets.fromLTRB(
          20,
          10,
          20,
          16 + MediaQuery.of(context).padding.bottom,
        ),
        child: FilledButton(
          onPressed: onButton,
          child: Text(button),
        ),
      ),
    );
  }
}
