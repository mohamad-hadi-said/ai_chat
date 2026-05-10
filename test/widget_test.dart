import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:ai_chat/main.dart';
import 'package:ai_chat/features/config/config_state.dart';
import 'package:ai_chat/features/chat/chat_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App starts at configuration screen', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final configState = ConfigState();
    
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: configState),
          ChangeNotifierProvider(create: (_) => ChatState()),
        ],
        child: const AIChatApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('AI Chat Setup'), findsOneWidget);
  });
}
