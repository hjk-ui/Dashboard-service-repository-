class EmailModel {
  const EmailModel({
    required this.sender,
    required this.subject,
    required this.preview,
    required this.time,
    this.isUnread = false,
  });
  final String sender;
  final String subject;
  final String preview;
  final DateTime time;
  final bool isUnread;
}
