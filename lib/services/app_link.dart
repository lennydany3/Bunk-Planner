import 'dart:isolate';
import 'dart:ui';

/// How code that runs next to the app reaches it. They share no memory.
abstract final class AppLink {
  static const _changes = 'bunk_planner.changes';
  static const _screen = 'bunk_planner.screen';

  static ReceivePort? _port;

  /// Runs [onChange] in the app after the background code saved something.
  static void listen(void Function() onChange) {
    final port = ReceivePort()..listen((_) => onChange());
    _port?.close();
    _port = port;
    IsolateNameServer.removePortNameMapping(_changes);
    IsolateNameServer.registerPortWithName(port.sendPort, _changes);
  }

  static void stop() {
    _port?.close();
    _port = null;
    IsolateNameServer.removePortNameMapping(_changes);
    isOnScreen = false;
  }

  static void tellApp() =>
      IsolateNameServer.lookupPortByName(_changes)?.send(null);

  /// Also right for the background code.
  static bool get isOnScreen =>
      IsolateNameServer.lookupPortByName(_screen) != null;

  static set isOnScreen(bool value) {
    IsolateNameServer.removePortNameMapping(_screen);
    if (_port case final port? when value) {
      IsolateNameServer.registerPortWithName(port.sendPort, _screen);
    }
  }
}
