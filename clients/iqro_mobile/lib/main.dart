import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/app_dependencies.dart';
import 'core/observability/error_reporting.dart';
import 'core/startup/startup_gate.dart';
import 'core/startup/startup_trace.dart';

void main() {
  StartupTrace.begin();
  WidgetsFlutterBinding.ensureInitialized();
  startErrorReporting();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const <String>[
      'Amiri Quran',
    ], await rootBundle.loadString('assets/fonts/AmiriQuran-OFL.txt'));
    yield LicenseEntryWithLineBreaks(const <String>[
      'three.js',
    ], await rootBundle.loadString('assets/salah3d/LICENSE-three.txt'));
    // The recitation check's model and what runs it.
    yield LicenseEntryWithLineBreaks(
      const <String>['HisnLabs Tajweed v2'],
      'HisnLabs Tajweed v2 (huggingface.co/Hisnlabs/tajweed-v2), '
      'Copyright HisnLabs (HISNLABS CYBER AI - FZCO). Built on '
      'tarteel-ai/whisper-base-ar-quran (Apache-2.0) and the labels of '
      'obadx/muaalem-model-v3_2 (MIT); the expected sounds are written '
      'with quran-transcript (MIT).\n\n'
      '${await rootBundle.loadString('assets/recitation_model/LICENSE-Apache-2.0.txt')}',
    );
    yield LicenseEntryWithLineBreaks(
      const <String>['ONNX Runtime'],
      await rootBundle.loadString(
        'assets/recitation_model/LICENSE-onnxruntime.txt',
      ),
    );
  });
  StartupTrace.mark('runApp');
  runApp(const _IqroBootstrap());
}

// The audio platform is not part of this: the player starts it on first use
// (ListeningMediaService.ensureStarted), after the first screen.
Future<AppDependencies> _initialize() =>
    StartupTrace.step('dependencies', AppDependencies.initialize);

class _IqroBootstrap extends StatelessWidget {
  const _IqroBootstrap();

  @override
  Widget build(BuildContext context) => StartupGate<AppDependencies>(
    initialize: _initialize,
    readyBuilder: (dependencies) => ProviderScope(
      overrides: dependencies.overrides,
      child: const IqroApp(),
    ),
  );
}
