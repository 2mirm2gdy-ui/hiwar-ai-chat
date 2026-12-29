import 'package:material_ui/material_ui.dart';

import 'screens/chat_screen.dart';
import 'services/storage_service.dart';
import 'state/chat_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await StorageService.create();
  final controller = ChatController(storage: storage);
  runApp(HiwarChatApp(controller: controller));
}

class HiwarChatApp extends StatelessWidget {
  final ChatController controller;

  const HiwarChatApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'حوار AI',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.settings.themeMode,
          locale: const Locale('ar'),
          supportedLocales: const [
            Locale('ar'),
            Locale('en'),
          ],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: ChatScreen(controller: controller),
        );
      },
    );
  }
}
