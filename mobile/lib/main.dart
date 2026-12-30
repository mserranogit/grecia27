import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/providers.dart';
import 'app/router.dart';
import 'app/theme/egeo_theme.dart';
import 'features/audioguides/audio_mini_player.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: Grecia2027App(),
    ),
  );
}

class Grecia2027App extends ConsumerWidget {
  const Grecia2027App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Grecia 2027',
      debugShowCheckedModeBanner: false,
      theme: EgeoTheme.fromMode(themeMode),
      routerConfig: router,
      builder: (context, child) {
        return Column(
          children: [
            Expanded(child: child ?? const SizedBox.shrink()),
            const AudioMiniPlayer(),
          ],
        );
      },
    );
  }
}
