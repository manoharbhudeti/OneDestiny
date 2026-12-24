import 'package:flutter/material.dart';

/// Keeps tile ink above the background and inside the rounded edges.
class TileSurface extends StatelessWidget {
  const TileSurface({
    super.key,
    required this.decoration,
    required this.child,
    this.padding,
    this.margin,
    this.height,
  });

  final BoxDecoration decoration;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      margin: margin,
      decoration: decoration,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: decoration.borderRadius?.resolve(Directionality.of(context)),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
      ),
    );
  }
}
