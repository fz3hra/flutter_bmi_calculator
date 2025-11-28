class ChatMessage {
  final String id;
  final bool fromUser;
  final String text;
  final DateTime at;
  ChatMessage({
    required this.id,
    required this.fromUser,
    required this.text,
    DateTime? at,
  }) : at = at ?? DateTime.now();
}
