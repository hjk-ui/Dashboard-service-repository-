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
      expect(find.text('2 min away · Uber Moto'), findsOneWidget);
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
      expect(find.text('Recent ride · Driver on the way'), findsOneWidget);
      expect(find.text('Previous rides'), findsOneWidget);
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
}

class _DisconnectedSpotify extends SpotifyController {
  @override
  Future<SpotifySession> build() async =>
      const SpotifySession(connected: false);
}
