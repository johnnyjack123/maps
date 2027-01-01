import 'package:material_ui/material_ui.dart';

import '../routing/route_plan.dart';

extension ManeuverIcon on Maneuver {
  IconData get icon => switch (this) {
    Maneuver.start => Icons.trip_origin,
    Maneuver.destination => Icons.place,
    Maneuver.straight => Icons.straight,
    Maneuver.slightRight => Icons.turn_slight_right,
    Maneuver.right => Icons.turn_right,
    Maneuver.sharpRight => Icons.turn_sharp_right,
    Maneuver.uTurnRight => Icons.u_turn_right,
    Maneuver.uTurnLeft => Icons.u_turn_left,
    Maneuver.sharpLeft => Icons.turn_sharp_left,
    Maneuver.left => Icons.turn_left,
    Maneuver.slightLeft => Icons.turn_slight_left,
    Maneuver.rampRight => Icons.ramp_right,
    Maneuver.rampLeft => Icons.ramp_left,
    Maneuver.forkRight => Icons.fork_right,
    Maneuver.forkLeft => Icons.fork_left,
    Maneuver.merge => Icons.merge,
    Maneuver.roundabout => Icons.roundabout_right,
    Maneuver.ferry => Icons.directions_boat,
    Maneuver.stairs => Icons.stairs,
    Maneuver.elevator => Icons.elevator,
  };
}
