# DailyHub — Unified Service Dashboard

DailyHub is a Flutter Material 3 dashboard that puts weather, Gmail, Uber booking, and Spotify status in one place. Riverpod owns service and UI state. The light theme is the default; dark mode is available from the app bar or Profile.

## Run and check

```sh
flutter pub get
flutter run
flutter analyze
flutter test
flutter build apk --debug
```

Android and iOS projects are included. Live account flows must be tested on a signed device after their OAuth settings are registered.

## Design approach

The Home screen leads with location based weather, then shows a compact Gmail summary, an Uber booking shortcut, and the current Spotify track. Each service has a detail panel under Services. Activity combines recent email, current weather, the Uber booking shortcut, and current Spotify playback when connected. Cards share spacing, typography, radius, and accessible labels; wide layouts use columns and a navigation rail.

## What is live

| Service | Behavior | Limits |
| --- | --- | --- |
| Weather | Device location or chosen city through Open-Meteo; current conditions, high/low, humidity, wind, and hourly forecast. | Requires network and location permission unless a city is selected. Forecasts are estimates, not sensor readings. |
| Gmail | Google sign-in and read-only Gmail API; inbox unread count, previews, and paged messages. | Requires the Gmail API, OAuth consent, and matching Android/iOS OAuth clients. |
| Uber | Opens Uber to choose a ride and confirm booking. | The driver map, ETA, and trip history in Services are explicitly marked **demo**. No Uber account or trip API is connected. |
| Spotify | PKCE sign-in, current track, artwork, search, and playback commands through the Personal tier Web API. | Audio plays on an active Spotify device, not inside Flutter. Playback requires an eligible Premium account and active device. |

No third-party client secret is stored in the app. The Google client secret previously shared in chat should be rotated.

## Account setup

**Gmail:** In Google Cloud, enable Gmail API and configure the OAuth consent screen. The Web OAuth client ID is used as `serverClientId`. For Android, register package `com.example.service_dashboard` with the SHA-1 of each signing certificate. For iOS, register the bundle ID shown in Xcode and pass its iOS OAuth client ID with `--dart-define=GOOGLE_IOS_CLIENT_ID=...`. Gmail read-only is a restricted scope and may need verification for public distribution.

**Spotify:** In the [Spotify developer dashboard](https://developer.spotify.com/dashboard), register `dailyhub-login://callback` as a redirect URI. Add test users under User Management for a Personal app. The app uses PKCE and secure token storage; it needs no client secret. The app owner and playback users need Spotify Premium for the relevant API actions.

**Uber:** A developer app and approved rider scopes are needed before genuine ride status or trip history can appear in DailyHub. The current booking button needs no API credentials.

## Submission status

Source code is in this Git repository. Device screenshots from the real-data `main` build are available at [Weather](docs/screenshots/services_weather.png) and [Uber demo](docs/screenshots/services_uber_demo.png). The screenshots avoid personal email contents and OAuth tokens. The separate `mock-data` branch exists for UI demonstrations; it must not be presented as live service data.
