/// Build flavor configuration.
///
/// Each entrypoint (`main.dart`, `main_stg.dart`, `main_prod.dart`) sets the
/// active flavor via [F.appFlavor] before `runApp`. Everything downstream reads
/// flavor-dependent values (base URL, app name) through the [F] helper so no
/// other layer needs to know which flavor is running.
enum Flavor { dev, stg, prod }

class F {
  const F._();

  /// The flavor the app was launched with. Set once, in the entrypoint.
  static Flavor appFlavor = Flavor.dev;

  static String get appName {
    switch (appFlavor) {
      case Flavor.dev:
        return 'Karaoke Coach (Dev)';
      case Flavor.stg:
        return 'Karaoke Coach (Staging)';
      case Flavor.prod:
        return 'Karaoke Coach';
    }
  }

  /// Backend base URL per flavor. The mobile app always talks to the backend —
  /// never to Postgres directly (see repo CLAUDE.md).
  static String get baseUrl {
    switch (appFlavor) {
      case Flavor.dev:
        return 'http://10.195.153.36:3000/api/v1';
      case Flavor.stg:
        return 'https://staging.example.com/api/v1';
      case Flavor.prod:
        return 'https://api.example.com/api/v1';
    }
  }

  static bool get isProd => appFlavor == Flavor.prod;
}
