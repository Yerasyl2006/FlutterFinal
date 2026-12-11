import 'package:flutter/material.dart';

class ReelsObserver extends NavigatorObserver {
  ReelsObserver(this.changed);
  final VoidCallback changed;
  int depth = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    depth++;
    changed();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    depth--;
    changed();
  }
}
