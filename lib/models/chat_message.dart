/// One bubble in the coach chat. Lives only in memory on the phone.
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime time;

  /// True for a failed request. Shown with a "Tap to retry" action and never
  /// sent back to the server as part of the conversation.
  final bool isError;

  /// For an error bubble: the user text to send again.
  final String? retryText;

  ChatMessage(
    this.text, {
    required this.isUser,
    this.isError = false,
    this.retryText,
    DateTime? time,
  }) : time = time ?? DateTime.now();
}
