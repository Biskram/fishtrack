import 'package:flutter/material.dart';

typedef OpenFeedFn = void Function({String? postId});
typedef OpenMapFn =
    void Function({
      String? waterName,
      double? lat,
      double? lng,
      bool searchMode,
    });
typedef OpenHomeFn = void Function();
typedef OpenProfileFn = void Function();
typedef OpenNotificationsFn = Future<void> Function();
typedef SetShellTopBarVisibleFn = void Function(bool visible);
typedef ShowCatchSavedOverlayFn =
    Future<void> Function({
      required String title,
      required String message,
      required String asset,
      Duration duration,
    });

/// Global navigation actions wired by `AppShellPage`.
///
/// Needed because routes pushed on top of the `AppShellPage` (Navigator)
/// are not descendants of `AppShellScope` (InheritedWidget).
class AppShellActions {
  static BuildContext? overlayContext;
  static OpenFeedFn? openFeed;
  static OpenMapFn? openMap;
  static OpenHomeFn? openHome;
  static OpenProfileFn? openProfile;
  static OpenNotificationsFn? openNotifications;
  static SetShellTopBarVisibleFn? setShellTopBarVisible;
  static ShowCatchSavedOverlayFn? showCatchSavedOverlay;
}
