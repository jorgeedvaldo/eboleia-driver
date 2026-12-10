import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Reports the laid-out size of [child] after each layout in which it changed.
/// Used to reserve space under floating cards whose height depends on the
/// content and the system text size.
class AppMeasureSize extends SingleChildRenderObjectWidget {
  final ValueChanged<Size> onChange;

  const AppMeasureSize({super.key, required this.onChange, required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMeasureSize(onChange);

  @override
  void updateRenderObject(BuildContext context, covariant RenderObject renderObject) {
    (renderObject as _RenderMeasureSize).onChange = onChange;
  }
}

class _RenderMeasureSize extends RenderProxyBox {
  ValueChanged<Size> onChange;
  Size? _previous;

  _RenderMeasureSize(this.onChange);

  @override
  void performLayout() {
    super.performLayout();
    final Size current = child?.size ?? Size.zero;
    if (_previous == current) return;
    _previous = current;
    WidgetsBinding.instance.addPostFrameCallback((_) => onChange(current));
  }
}
