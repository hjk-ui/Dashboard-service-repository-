import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../models/email_model.dart';

const _gmailScope = 'https://www.googleapis.com/auth/gmail.readonly';
const _googleClientId = String.fromEnvironment(
  'GOOGLE_CLIENT_ID',
  defaultValue: '290540154533-jnp73a0kj76iq8mkg7s5k3bhv4efh9jt.apps.googleusercontent.com',
);
const _googleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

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
  GoogleSignInAccount? _account;
  bool _initialized = false;

  Future<GoogleSignIn> _ensureInitialized() async {
    final signIn = GoogleSignIn.instance;
    if (!_initialized) {
      await signIn.initialize(
        clientId: _googleIosClientId.isEmpty ? null : _googleIosClientId,
        serverClientId: _googleClientId,
      );
      _initialized = true;
    }
    return signIn;
  }

  @override
  Future<GmailInbox?> build() async {
    if (_googleClientId.isEmpty) return null;
    try {
      final signIn = await _ensureInitialized();
      final attempt = signIn.attemptLightweightAuthentication();
      final account = attempt == null ? null : await attempt;
      if (account == null) return null;
      final headers = await account.authorizationClient.authorizationHeaders(
        const [_gmailScope],
      );
      if (headers == null) return null;
      _account = account;
      return await _fetch(account);
    } catch (_) {
      return null;
    }
  }

  Future<void> connect() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      if (_googleClientId.isEmpty) {
        throw StateError(
          'Google client ID is missing. Run with --dart-define=GOOGLE_CLIENT_ID=...',
        );
      }
      final signIn = await _ensureInitialized();
      if (!signIn.supportsAuthenticate()) {
        throw StateError(
          'Google sign-in needs the provider button on this platform. Use Android or iOS for now.',
        );
      }
      late final GoogleSignInAccount account;
      try {
        account = await signIn.authenticate();
      } on GoogleSignInException catch (error) {
        if (error.code == GoogleSignInExceptionCode.clientConfigurationError ||
            error.toString().contains('ApiException: 10') ||
            error.toString().contains('28444')) {
          throw StateError(
            'Google sign-in setup is incomplete. Add an Android OAuth client for '
            'com.example.service_dashboard with this build’s SHA-1 in the same '
            'Google Cloud project as the Web client ID.',
          );
        }
        if (error.code == GoogleSignInExceptionCode.canceled) {
          final detail = error.description;
          throw StateError(
            'Google sign-in was canceled'
            '${detail != null && detail.isNotEmpty ? ': $detail' : '.'} '
            'If you did not cancel it, verify your Web client ID, OAuth test users, '
            'and Android OAuth SHA-1 in Google Cloud.',
          );
        }
        rethrow;
      }
      _account = account;
      await account.authorizationClient.authorizeScopes(const [_gmailScope]);
      return _fetch(account);
    });
  }

  Future<void> refresh() async {
    final account = _account;
    if (account == null) return;
    state = await AsyncValue.guard(() => _fetch(account));
  }

  Future<void> loadMore() async {
    final account = _account;
    final current = state.asData?.value;
    final token = current?.nextPageToken;
    if (account == null || current == null || token == null) return;
    final next = await _fetch(account, pageToken: token, previous: current);
    state = AsyncData(next);
  }

  Future<void> disconnect() async {
    if (_initialized) await GoogleSignIn.instance.signOut();
    _account = null;
    state = const AsyncData(null);
  }

  Future<GmailInbox> _fetch(
    GoogleSignInAccount account, {
    String? pageToken,
    GmailInbox? previous,
  }) async {
    final headers = await account.authorizationClient.authorizationHeaders(
      const [_gmailScope],
    );
    if (headers == null) {
      throw StateError('Gmail access was not granted. Connect again.');
    }
    Future<Map<String, dynamic>> get(Uri uri) async {
      final response = await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw StateError(
          'Gmail request failed (${response.statusCode}). Check API access and reconnect.',
        );
      }
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    final (profile, inboxLabel, list) = await (
      get(Uri.https('gmail.googleapis.com', '/gmail/v1/users/me/profile')),
      get(Uri.https('gmail.googleapis.com', '/gmail/v1/users/me/labels/INBOX')),
      get(
        Uri.https('gmail.googleapis.com', '/gmail/v1/users/me/messages', {
          'maxResults': '20',
          'labelIds': 'INBOX',
          'pageToken': ?pageToken,
        }),
      ),
    ).wait;
    final refs = (list['messages'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final messages = await Future.wait(
      refs.map((ref) async {
        final data = await get(
          Uri.https(
            'gmail.googleapis.com',
            '/gmail/v1/users/me/messages/${ref['id']}',
            {
              'format': 'metadata',
              'metadataHeaders': ['From', 'Subject', 'Date'],
            },
          ),
        );
        final payload = data['payload'] as Map<String, dynamic>? ?? {};
        final headers = (payload['headers'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
        String header(String name) {
          for (final item in headers) {
            if ((item['name'] as String?)?.toLowerCase() ==
                name.toLowerCase()) {
              return item['value'] as String? ?? '';
            }
          }
          return '';
        }

        return EmailModel(
          sender: header('From'),
          subject: header('Subject').isEmpty
              ? '(No subject)'
              : header('Subject'),
          preview: data['snippet'] as String? ?? '',
          time: DateTime.fromMillisecondsSinceEpoch(
            int.parse(data['internalDate'] as String),
          ),
          isUnread: (data['labelIds'] as List<dynamic>? ?? []).contains(
            'UNREAD',
          ),
        );
      }),
    );
    final allMessages = [...?previous?.messages, ...messages];
    final unreadFromLabel = (inboxLabel['messagesUnread'] as num?)?.toInt();
    return GmailInbox(
      email: profile['emailAddress'] as String? ?? account.email,
      unreadCount:
          unreadFromLabel ?? allMessages.where((m) => m.isUnread).length,
      messages: allMessages,
      nextPageToken: list['nextPageToken'] as String?,
    );
  }
}
