// Start file for store pictures on a connected iPhone or iPad: opens the seven
// tools in the order of the store text, eight seconds each, then starts over.
// The 4th Step opens on its entries, the rest on their first tab.
//
// Build with `flutter build ios --release -t tool/store_pictures.dart`; the
// demo data and the rest of the steps are in docs/deployment.md.
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelvestepsapp/main.dart' as app;
import 'package:twelvestepsapp/shared/models/app_entry.dart';
import 'package:twelvestepsapp/shared/services/app_switcher_service.dart';

const _tools = [
  AvailableApps.fourthStepInventory,
  AvailableApps.eighthStepAmends,
  AvailableApps.morningRitual,
  AvailableApps.eveningRitual,
  AvailableApps.gratitude,
  AvailableApps.agnosticism,
  AvailableApps.notifications,
];

Future<void> main() async {
  _QuietBinding();
  app.main();
  await Future<void>.delayed(const Duration(seconds: 5));
  while (true) {
    for (final tool in _tools) {
      await AppSwitcherService.setSelectedAppId(tool);
      await Future<void>.delayed(const Duration(seconds: 1));
      if (tool == AvailableApps.fourthStepInventory) _tapSecondTab();
      await Future<void>.delayed(const Duration(seconds: 7));
    }
  }
}

void _tapSecondTab() {
  final tabs = <RenderBox>[];
  void visit(Element element) {
    if (element.widget is Tab) tabs.add(element.renderObject! as RenderBox);
    element.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
  if (tabs.length < 2) return;
  final at = tabs[1].localToGlobal(tabs[1].size.center(Offset.zero));
  final view = WidgetsBinding.instance.platformDispatcher.views.first.viewId;
  GestureBinding.instance
    ..handlePointerEvent(
      PointerDownEvent(pointer: 77, position: at, viewId: view),
    )
    ..handlePointerEvent(
      PointerUpEvent(pointer: 77, position: at, viewId: view),
    );
}

class _QuietBinding extends WidgetsFlutterBinding {
  @override
  BinaryMessenger createBinaryMessenger() =>
      QuietMessenger(super.createBinaryMessenger());
}

/// Answers every call to the notification plugin with "done" and passes none on,
/// so no question covers the pictures and no demo reminder is set. A call to
/// Google sign-in gets no answer, which the plugin takes as a failure: a phone
/// keeps the sign-in of an app that was removed, and demo data must never get
/// beside someone's backup.
class QuietMessenger implements BinaryMessenger {
  QuietMessenger(this._inner);

  final BinaryMessenger _inner;

  @override
  Future<ByteData?>? send(String channel, ByteData? message) =>
      channel.contains('google_sign_in')
      ? Future.value()
      : channel == 'dexterous.com/flutter/local_notifications'
      ? Future.value(const StandardMethodCodec().encodeSuccessEnvelope(null))
      : _inner.send(channel, message);

  @override
  void setMessageHandler(String channel, MessageHandler? handler) =>
      _inner.setMessageHandler(channel, handler);

  @override
  Future<void> handlePlatformMessage(
    String channel,
    ByteData? data,
    ui.PlatformMessageResponseCallback? callback,
  ) => throw UnsupportedError('not used');
}
