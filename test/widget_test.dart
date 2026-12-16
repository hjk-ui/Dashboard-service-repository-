import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:service_dashboard/app/app.dart';
import 'package:service_dashboard/models/weather_model.dart';
import 'package:service_dashboard/providers/dashboard_provider.dart';
import 'package:service_dashboard/providers/spotify_provider.dart';

void main() {
  testWidgets(
    'dashboard shows live weather state and navigates across sections',
    (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            spotifyProvider.overrideWith(_DisconnectedSpotify.new),
            weatherProvider.overrideWith(
              (ref) async => const WeatherModel(
                location: 'Chandigarh',
                temperature: 24,
                feelsLike: 25,
                high: 27,
                low: 16,
                description: 'Partly cloudy',
                code: 2,
                humidity: 56,
                windSpeed: 8,
              ),
            ),
          ],
          child: const DashboardApp(),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
        Brightness.light,
      );
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('dailyhub'), findsOneWidget);
      expect(find.text('24°'), findsOneWidget);
      expect(find.text('Connect Gmail'), findsOneWidget);
      expect(find.text('Book with Uber'), findsOneWidget);
      expect(find.text('Music'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Services').last);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Your services'), findsOneWidget);
      expect(find.text('dailyhub · Services'), findsOneWidget);
      expect(find.text('24°'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Gmail service'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Connect Gmail'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Uber service'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Sample ride · Driver on the way'), findsOneWidget);
      expect(find.text('Sample ride history'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Spotify service'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Connect Spotify'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Activity').last);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('dailyhub · Activity'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Profile').last);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('dailyhub · Profile'), findsOneWidget);
      expect(find.text('Light appearance'), findsOneWidget);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(SwitchListTile), findsOneWidget);
    },
  );

  testWidgets('activity shows the connected Spotify track', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          spotifyProvider.overrideWith(_PlayingSpotify.new),
          weatherProvider.overrideWith(
            (ref) async => const WeatherModel(
              location: 'Chandigarh',
              temperature: 24,
              feelsLike: 25,
              high: 27,
              low: 16,
              description: 'Partly cloudy',
              code: 2,
            ),
          ),
        ],
        child: const DashboardApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Activity').last);
    await tester.pumpAndSettle();
    expect(find.text('Test track'), findsOneWidget);
    expect(find.text('Test artist'), findsOneWidget);
  });

  testWidgets('home fits a narrow phone without layout errors', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          spotifyProvider.overrideWith(_DisconnectedSpotify.new),
          weatherProvider.overrideWith(
            (ref) async => const WeatherModel(
              location: 'Chandigarh',
              temperature: 24,
              feelsLike: 25,
              high: 27,
              low: 16,
              description: 'Partly cloudy',
              code: 2,
            ),
          ),
        ],
        child: const DashboardApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    final layoutError = tester.takeException();
    if (layoutError != null) {
      // Include the offending widget in narrow-layout failures.
      debugPrint(layoutError.toString());
    }
    expect(layoutError, isNull);
    expect(find.text('24°'), findsOneWidget);
  });
}

class _DisconnectedSpotify extends SpotifyController {
  @override
  Future<SpotifySession> build() async =>
      const SpotifySession(connected: false);
}

class _PlayingSpotify extends SpotifyController {
  @override
  Future<SpotifySession> build() async => const SpotifySession(
    connected: true,
    track: SpotifyTrack(
      title: 'Test track',
      artist: 'Test artist',
      isPlaying: true,
      duration: Duration(minutes: 3),
      progress: Duration(seconds: 20),
    ),
  );
}
