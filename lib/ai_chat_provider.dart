
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const String openRouterApiKey = String.fromEnvironment(
  'OPENROUTER_API_KEY',
);

class ChatMessage {
  final String role;
  final String content;

  const ChatMessage({
    required this.role,
    required this.content,
  });
}

class ChatState {
  final List<ChatMessage> messages;
  final bool isLoading;
  final String? error;

  const ChatState({
    this.messages = const [],
    this.isLoading = false,
    this.error,
  });

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final aiChatProvider =
NotifierProvider<AiChatNotifier, ChatState>(
  AiChatNotifier.new,
);

class AiChatNotifier extends Notifier<ChatState> {
  late final Dio _dio;

  @override
  ChatState build() {
    _dio = Dio(
      BaseOptions(
        baseUrl: 'https://openrouter.ai/api/v1',
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 60),
        headers: {
          'Content-Type': 'application/json',
        },
      ),
    );

    return const ChatState();
  }

  Future<void> sendMessage(String text) async {
    final message = text.trim();

    if (message.isEmpty || state.isLoading) {
      return;
    }

    if (openRouterApiKey.isEmpty) {
      state = state.copyWith(
        error: 'AI is not configured yet. Add your API key first.',
      );
      return;
    }

    final updatedMessages = [
      ...state.messages,
      ChatMessage(role: 'user', content: message),
    ];

    state = state.copyWith(
      messages: updatedMessages,
      isLoading: true,
      clearError: true,
    );

    try {
      final conversation = [
        {
          'role': 'system',
          'content':
          'You are Travel Mate, a friendly travel assistant. '
              'Help users discover destinations, plan trips, understand '
              'weather, culture, transportation and travel tips. '
              'Be clear, practical and honest. '
              'Do not invent live prices, bookings or weather information. '
              'If information may have changed, tell the user to verify it. '
              'Reply in the same language used by the user.',
        },
        ...updatedMessages.map((item) {
          return {
            'role': item.role,
            'content': item.content,
          };
        }),
      ];

      final response = await _dio.post(
        '/chat/completions',
        options: Options(
          headers: {
            'Authorization': 'Bearer $openRouterApiKey',
          },
        ),
        data: {
          'model': 'openrouter/free',
          'messages': conversation,
          'temperature': 0.7,
          'max_tokens': 1000,
        },
      );

      final data = response.data;

      if (data is! Map) {
        throw Exception('Invalid response from AI service.');
      }

      final choices = data['choices'];

      if (choices is! List || choices.isEmpty) {
        throw Exception('The AI returned an empty response.');
      }

      final firstChoice = choices.first;

      if (firstChoice is! Map) {
        throw Exception('Invalid AI response format.');
      }

      final responseMessage = firstChoice['message'];

      if (responseMessage is! Map) {
        throw Exception('The AI response message is missing.');
      }

      final content = responseMessage['content']?.toString();

      if (content == null || content.trim().isEmpty) {
        throw Exception('The AI response was empty.');
      }

      state = state.copyWith(
        messages: [
          ...updatedMessages,
          ChatMessage(
            role: 'assistant',
            content: content.trim(),
          ),
        ],
        isLoading: false,
        clearError: true,
      );
    } on DioException catch (e) {
      final responseData = e.response?.data;

      String? serverMessage;

      if (responseData is Map) {
        final errorData = responseData['error'];

        if (errorData is Map) {
          serverMessage = errorData['message']?.toString();
        }
      }

      state = state.copyWith(
        isLoading: false,
        error: serverMessage ??
            'Could not connect to the AI service. Please try again.',
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  void clearChat() {
    state = const ChatState();
  }
}
