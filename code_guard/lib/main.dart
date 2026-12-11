import 'package:material_ui/material_ui.dart';

import 'di/dependencies.dart';
import 'view/screens/input_screen.dart';
import 'view/screens/analysis_result_screen.dart';

void main() {
  runApp(const CodeGuardApp());
}

class CodeGuardApp extends StatelessWidget {
  const CodeGuardApp({super.key, this.dependencies = const Dependencies()});

  final Dependencies dependencies;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CodeGuard',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home: Builder(
        builder: (context) => InputScreen(
          dependencies: dependencies,
          onAnalyze: (input) => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AnalysisResultScreen(
                input: input,
                dependencies: dependencies,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
