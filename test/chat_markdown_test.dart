import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:ai_chat/features/chat/chat_screen.dart';
import 'package:ai_chat/features/chat/chat_state.dart';
import 'package:ai_chat/features/config/config_state.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

void main() {
  testWidgets('ChatScreen uses MarkdownBody for model messages and Text for user messages', (WidgetTester tester) async {
    final chatState = ChatState();
    final configState = ConfigState();

    // Add a user message
    chatState.addMessage(Message(text: 'Hello User', role: MessageRole.user));
    // Add a model message containing markdown
    chatState.addMessage(Message(text: '**Hello Assistant**', role: MessageRole.assistant));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ChatState>.value(value: chatState),
          ChangeNotifierProvider<ConfigState>.value(value: configState),
        ],
        child: const MaterialApp(
          home: ChatScreen(),
        ),
      ),
    );

    // Give it a moment to build and settle
    await tester.pumpAndSettle();

    // Verify user message is rendered as a normal Text widget (or inside one).
    // Specifically, we expect 'Hello User' to be found within a Text widget, not MarkdownBody.
    final userTextFinder = find.text('Hello User');
    expect(userTextFinder, findsOneWidget);
    
    final userMarkdownFinder = find.descendant(
      of: find.widgetWithText(Container, 'Hello User'),
      matching: find.byType(MarkdownBody),
    );
    expect(userMarkdownFinder, findsNothing);

    // Verify model message uses MarkdownBody.
    final markdownBodyFinder = find.byType(MarkdownBody);
    expect(markdownBodyFinder, findsOneWidget);
  });
}
