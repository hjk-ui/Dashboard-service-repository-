import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light;
  void toggle() =>
      state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
}

final navigationProvider = NotifierProvider<NavigationController, int>(
  NavigationController.new,
);

class NavigationController extends Notifier<int> {
  @override
  int build() => 0;
  void select(int index) => state = index;
}
