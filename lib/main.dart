import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'features/config/config_state.dart';
import 'features/config/config_screen.dart';
import 'features/chat/chat_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final configState = ConfigState();
  await configState.loadConfig();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: configState),
        ChangeNotifierProvider(create: (_) => ChatState()),
      ],
      child: const AIChatApp(),
    ),
  );
}

class AIChatApp extends StatelessWidget {
  const AIChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Chat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.light),
        useMaterial3: true,
      ),
      home: const ConfigScreen(),
    );
  }
}
