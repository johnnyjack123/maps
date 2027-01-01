import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre/maplibre.dart';
import 'package:maps/l10n/app_strings_de.dart';
import 'package:maps/location/location_controller.dart';
import 'package:maps/navigation/announcer.dart';
import 'package:maps/navigation/navigation.dart';
import 'package:maps/navigation/route_tracker.dart';
import 'package:maps/routing/route_plan.dart';
import 'package:maps/services/json_client.dart';

import 'fake_services.dart';
import 'route_walk.dart';

void main() {
  group('RouteTracker', () {
    test('passes every maneuver in order, in spite of noise', () {
      final route = recordedRoute();
      final tracker = RouteTracker(route, mode: TravelMode.car);
      final seen = <int>{};
      var left = double.infinity;
      for (final location in drive(route.path, speed: 12, noise: 9)) {
        final progress = tracker.locate(location);
        expect(progress, isNotNull, reason: 'at ${location.position}');
        expect(progress!.metersLeft, lessThanOrEqualTo(left));
        // One second of driving, the noise and the edge of a corner.
        if (left.isFinite) expect(left - progress.metersLeft, lessThan(60));
        left = progress.metersLeft;
        seen.add(progress.stepIndex);
      }
      expect(left, lessThan(1));
      // Steps shorter than the way of a second may go by unseen.
      final long = [
        for (final (i, step) in route.steps.indexed)
          if (step.meters > 30) i,
      ];
      expect(seen, containsAll(long));
    });

    test('counts the remaining time down to zero', () {
      final route = recordedRoute();
      final tracker = RouteTracker(route, mode: TravelMode.car);
      final locations = drive(route.path, speed: 15).toList();
      final start = tracker.locate(locations.first)!;
      expect(
        start.timeLeft.inSeconds,
        closeTo(route.duration.inSeconds, route.steps.length),
      );
      expect(start.metersLeft, closeTo(route.meters, route.meters * 0.01));
      final half = locations
          .take(locations.length ~/ 2)
          .map(tracker.locate)
          .toList()
          .last!;
      expect(half.timeLeft, lessThan(start.timeLeft));
      final end = locations.map(tracker.locate).toList().last!;
      expect(end.timeLeft, Duration.zero);
    });

    test('does not skip a dead end that leads back on the same street', () {
      final route = routeAlong([
        (0, 0),
        (200, 0),
        (200, 150),
        (200, 0),
        (500, 0),
      ]);
      final tracker = RouteTracker(route, mode: TravelMode.car);
      final steps = [
        for (final location in drive(route.path, speed: 8, noise: 6))
          tracker.locate(location)!.stepIndex,
      ];
      expect(steps, orderedEquals([...steps]..sort()));
      expect(steps.toSet(), {0, 1, 2, 3, 4});
    });

    test('notices another street and the wrong direction', () {
      final route = routeAlong([(0, 0), (1000, 0)]);
      final tracker = RouteTracker(route, mode: TravelMode.car);
      final aside = shift(route.path.first, east: 300, north: 90);
      expect(tracker.locate(DeviceLocation(position: aside)), isNull);

      final back = drive(route.path.reversed.toList(), speed: 10).take(20);
      expect(back.map(tracker.locate).toList().last, isNull);
    });

    test('the map turns gradually through a corner', () {
      final route = routeAlong([(0, 0), (100, 0), (100, 100)]);
      final tracker = RouteTracker(route, mode: TravelMode.foot);
      final headings = [
        for (final location in drive(route.path, speed: 3))
          tracker.locate(location)!.heading,
      ];
      expect(headings.first, closeTo(90, 1));
      expect(headings.last, closeTo(0, 1));
      for (var i = 1; i < headings.length; i++) {
        expect(angleBetween(headings[i - 1], headings[i]).abs(), lessThan(45));
      }
    });
  });

  group('Announcer', () {
    List<String> listen(RouteOption route, TravelMode mode, double speed) {
      final tracker = RouteTracker(route, mode: mode);
      final announcer = Announcer(route, mode: mode, strings: AppStringsDe());
      return [
        for (final location in drive(route.path, speed: speed))
          ?announcer.next(tracker.locate(location)!, speed: speed),
      ];
    }

    test('says every maneuver early and right before it', () {
      final route = routeAlong([(0, 0), (2000, 0), (2000, 2000)]);
      expect(listen(route, TravelMode.car, 14), [
        'Ecke 0',
        'In 400 Metern: Ecke 1',
        'Ecke 1',
        'Weiter nach 1',
        'In 400 Metern: Ecke 2',
      ]);
      expect(listen(route, TravelMode.foot, 1.4), [
        'Ecke 0',
        'In 40 Metern: Ecke 1',
        'Ecke 1',
        'Weiter nach 1',
        'In 40 Metern: Ecke 2',
      ]);
      expect(
        listen(route, TravelMode.car, 36),
        contains('In einem Kilometer: Ecke 1'),
      );
    });

    test('does not say the same turn twice in a row', () {
      final route = routeAlong([(0, 0), (60, 0), (60, 50), (120, 50)]);
      expect(listen(route, TravelMode.car, 8), [
        'Ecke 0',
        'Ecke 1',
        'Ecke 2',
        'In 60 Metern: Ecke 3',
      ]);
    });
  });

  group('Navigation', () {
    late StreamController<DeviceLocation> locations;
    late FakeDevice device;
    late List<Geographic> requests;
    late FutureOr<RouteOption> Function() answer;
    var hasArrived = false;
    final route = routeAlong([(0, 0), (400, 0), (400, 400)]);
    final aside = shift(route.path.first, east: 100, north: 200);

    Navigation navigate() {
      locations = StreamController(sync: true);
      device = FakeDevice();
      requests = [];
      hasArrived = false;
      final navigation = Navigation(
        route: route,
        mode: TravelMode.car,
        locations: locations.stream,
        reroute: (from, {heading}) async {
          requests.add(from);
          return answer();
        },
        device: device,
        strings: AppStringsDe(),
        language: 'de-DE',
        onArrived: () => hasArrived = true,
      );
      addTearDown(navigation.dispose);
      return navigation;
    }

    void stay(Geographic position, {int times = 1, double accuracy = 8}) {
      for (var i = 0; i < times; i++) {
        locations.add(DeviceLocation(position: position, accuracy: accuracy));
      }
    }

    testWidgets('guides to the destination', (tester) async {
      final navigation = navigate();
      await tester.pump();
      expect(navigation.status, NavigationStatus.waiting);
      expect(device.isScreenKeptOn, isTrue);
      for (final location in drive(route.path, speed: 10)) {
        locations.add(location);
      }
      expect(navigation.status, NavigationStatus.arrived);
      expect(hasArrived, isTrue);
      expect(device.isScreenKeptOn, isFalse);
      expect(device.spoken.last, 'Du hast dein Ziel erreicht.');
      expect(requests, isEmpty);
    });

    testWidgets('leaving the route asks once for a new one', (tester) async {
      final detour = routeAlong([(100, 200), (400, 200), (400, 400)]);
      answer = () => detour;
      final navigation = navigate();
      await tester.pump();
      stay(route.path.first);
      stay(aside, times: 3);
      expect(navigation.status, NavigationStatus.onRoute);
      stay(aside, times: 10);
      expect(navigation.status, NavigationStatus.offRoute);
      await tester.pump();
      expect(requests, [aside]);
      expect(navigation.route, detour);
      expect(navigation.status, NavigationStatus.onRoute);
    });

    testWidgets('failures make the requests rarer', (tester) async {
      answer = () => throw const ServiceException(ServiceFailure.busy);
      final navigation = navigate();
      await tester.pump();
      for (var second = 0; second < 600; second++) {
        stay(aside);
        await tester.pump(const Duration(seconds: 1));
      }
      expect(navigation.failure, ServiceFailure.busy);
      // After 0, 15, 45, 105, 225, 345, 465 and 585 seconds.
      expect(requests, hasLength(8));

      stay(route.path.first);
      expect(navigation.status, NavigationStatus.onRoute);
      expect(navigation.failure, isNull);
    });

    testWidgets('a start beside the route gets a new route at once', (
      tester,
    ) async {
      answer = () => route;
      navigate();
      await tester.pump();
      stay(aside);
      expect(requests, [aside]);
      // The answer doesn't help, but the server still gets its break.
      for (var second = 0; second < 14; second++) {
        stay(aside);
        await tester.pump(const Duration(seconds: 1));
      }
      expect(requests, hasLength(1));
    });

    testWidgets('waits while positions are missing or vague', (tester) async {
      final navigation = navigate();
      await tester.pump();
      stay(aside, accuracy: 2000, times: 9);
      expect(navigation.status, NavigationStatus.waiting);
      expect(requests, isEmpty);
      stay(route.path.first);
      expect(navigation.status, NavigationStatus.onRoute);
      await tester.pump(const Duration(seconds: 13));
      expect(navigation.status, NavigationStatus.waiting);
    });

    testWidgets('says nothing while muted', (tester) async {
      final navigation = navigate()..toggleMuted();
      await tester.pump();
      drive(route.path, speed: 10).forEach(locations.add);
      expect(navigation.status, NavigationStatus.arrived);
      expect(device.spoken, isEmpty);
    });
  });
}
