import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/email_model.dart';

class GmailInbox {
  const GmailInbox({
    required this.email,
    required this.unreadCount,
    required this.messages,
    this.nextPageToken,
  });
  final String email;
  final int unreadCount;
  final List<EmailModel> messages;
  final String? nextPageToken;
}

final gmailProvider = AsyncNotifierProvider<GmailController, GmailInbox?>(
  GmailController.new,
);

class GmailController extends AsyncNotifier<GmailInbox?> {
  List<EmailModel> _mockEmails() {
    final now = DateTime.now();
    return [
      EmailModel(
        sender: 'Maya Lin',
        subject: 'Design review — dailyhub v2',
        preview: 'The updated Flutter dashboard screens are ready for review.',
        time: now.subtract(const Duration(minutes: 12)),
        isUnread: true,
      ),
      EmailModel(
        sender: 'Team Update',
        subject: 'Weekly product sync notes',
        preview: 'Action items and timeline for this week’s release.',
        time: now.subtract(const Duration(hours: 1)),
        isUnread: true,
      ),
      EmailModel(
        sender: 'GitHub',
        subject: '[Dashboard-service-repository-] New push to main',
        preview: 'Commit 484179e pushed by hjk-ui.',
        time: now.subtract(const Duration(hours: 3)),
        isUnread: true,
      ),
      EmailModel(
        sender: 'Uber Receipts',
        subject: 'Your Monday trip to Elante Mall',
        preview: 'Thanks for riding with Uber Moto. Total fare: ₹82.',
        time: now.subtract(const Duration(hours: 18)),
        isUnread: false,
      ),
      EmailModel(
        sender: 'Spotify',
        subject: 'Your Weekly Mixtape is ready',
        preview: 'Listen to Midnight City and 29 other tracks picked for you.',
        time: now.subtract(const Duration(days: 1)),
        isUnread: false,
      ),
    ];
  }

  GmailInbox _mockInbox() => GmailInbox(
    email: 'vishal@dailyhub.dev',
    unreadCount: 3,
    messages: _mockEmails(),
    nextPageToken: 'more',
  );

  @override
  Future<GmailInbox?> build() async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    return _mockInbox();
  }

  Future<void> connect() async {
    state = const AsyncLoading();
    await Future<void>.delayed(const Duration(milliseconds: 350));
    state = AsyncData(_mockInbox());
  }

  Future<void> refresh() async {
    if (state.asData?.value == null) return;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    state = AsyncData(_mockInbox());
  }

  Future<void> loadMore() async {
    final current = state.asData?.value;
    if (current == null || current.nextPageToken == null) return;
    final extra = [
      EmailModel(
        sender: 'Figma',
        subject: 'Component library published',
        preview: '3 new icons and card tokens added to dailyhub UI kit.',
        time: DateTime.now().subtract(const Duration(days: 2)),
        isUnread: false,
      ),
    ];
    state = AsyncData(
      GmailInbox(
        email: current.email,
        unreadCount: current.unreadCount,
        messages: [...current.messages, ...extra],
        nextPageToken: null,
      ),
    );
  }

  Future<void> disconnect() async {
    state = const AsyncData(null);
  }
}
