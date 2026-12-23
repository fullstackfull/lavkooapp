import 'dart:io';

/// The platform itself, served on this machine from a throwaway database by `scripts/ci/serve-a-world.sh` of the server's repository.
///
/// A test of this folder says why it is skipped while no address is given, and asks a real server otherwise. It can reach no other: the
/// address has to be this machine's, and [run] refuses to open a connection to any other host, whatever the code under test asks for.
abstract final class ServedWorld {
  static const String variable = 'SERVED_WORLD_ADDRESS';

  static String? get address => Platform.environment[variable];

  /// Why the tests of this folder are skipped, or null when there is a server to ask.
  static String? get skipped => address == null
      ? 'No server is given. Start scripts/ci/serve-a-world.sh of the server\'s repository and set $variable.'
      : null;

  /// Runs [body] with real connections, to this machine and to nowhere else. A widget test answers every request with a 400 of its own
  /// otherwise.
  static Future<T> run<T>(Future<T> Function(String address) body) {
    final Uri server = Uri.parse(address!);
    if (!isOfThisMachine(server)) {
      throw StateError('$variable names $server, which is not this machine.');
    }

    return HttpOverrides.runWithHttpOverrides(
        () => body(address!), OnlyThisMachine());
  }

  static bool isOfThisMachine(Uri address) =>
      address.scheme == 'http' && address.host == '127.0.0.1';
}

/// Opens connections to 127.0.0.1 alone.
class OnlyThisMachine extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..findProxy = ((Uri _) => 'DIRECT')
        ..connectionFactory = (Uri address, String? _, int? __) {
          if (!ServedWorld.isOfThisMachine(address)) {
            throw StateError('A test asked for $address.');
          }
          return Socket.startConnect(address.host, address.port);
        };
}
