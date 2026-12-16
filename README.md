# DailyHub — Unified Service Dashboard

A premium Flutter dashboard for daily weather, Gmail, Uber booking, and Spotify playback.

## Run

```sh
flutter pub get
flutter run
```

## Design

DailyHub uses Material 3, Riverpod, a dark first palette, restrained service accents, 26px card corners, generous spacing, and a floating four destination navigation bar. The Weather section leads the home screen because conditions can affect immediate plans. Gmail and Uber follow as actions and updates; music connects to Spotify when the user authorizes the app. A light theme is available in Profile. The layout stacks on narrow phones and uses columns on wider screens.

## Service status

| Service | Current behavior |
| --- | --- |
| Weather | Live device location or selected city via Open-Meteo; humidity, wind, and hourly forecast. Choose a city when GPS is unavailable. |
| Gmail | Google Sign-In and read-only Gmail API. Shows unread count and recent messages after authorization. |
| Uber | Opens Uber to select a destination and confirm a booking. No ride status is claimed in DailyHub. |
| Music | Spotify Personal tier Web API via PKCE. Shows the current track, searches the Spotify catalog, and sends selected songs to the active Spotify device; play/pause/skip controls work for eligible users. |

## Gmail setup

The supplied Web OAuth client ID is configured. The client secret is not stored in the app; rotate the secret that was pasted into chat. In the same Google Cloud project, enable Gmail API and configure the OAuth consent screen. For Android, register package `com.example.service_dashboard` and the SHA-1 for each signing certificate. For iOS, register bundle `com.example.serviceDashboard`, add its reversed client ID to `ios/Runner/Info.plist`, and pass the iOS client ID with `--dart-define=GOOGLE_IOS_CLIENT_ID=...`. Gmail read-only is a restricted scope and may require verification for public release.

## Spotify setup

The Spotify app is created with a confirmed **Personal** Web API tier. In its [Dashboard settings](https://developer.spotify.com/dashboard), add the exact redirect URI `dailyhub-login://callback` and save. The Client ID is configured in the app; no client secret is used. OAuth runs with PKCE. The app requests only `user-read-currently-playing` and `user-modify-playback-state`. Tokens are stored in platform secure storage and refreshed when needed. The app owner needs Spotify Premium; playback commands also require Premium for the signed-in user. Personal tier access is limited to the owner and up to five users added under User Management. This uses Spotify Web API, not Android App Remote. Audio plays on a Spotify Connect device, not through a Flutter audio player inside DailyHub. After connecting, use the search icon on the Music card to find a track; Spotify must have an active device for Play to work.

## Validation

```sh
flutter analyze
flutter test
flutter build apk --debug
```

Physical device authorization, GPS, Uber handoff, and Spotify playback require device and account verification.
# Dashboard-service-repository-
