import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Saves the screenshots and timings from the device test.
Future<void> main() => integrationDriver(
      onScreenshot: (name, bytes, [args]) async {
        File('screenshots/$name.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes);
        return true;
      },
    );
