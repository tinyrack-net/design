import 'dart:math' as math;

import 'package:flutter/gestures.dart'
    show DragStartBehavior, PointerDeviceKind;
import 'package:flutter/physics.dart' show SpringDescription, SpringSimulation;
import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../internal/optical.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../internal/layer.dart';
import '../button/button.dart';
import '../pane_header/pane_header.dart';
import '../scroll_area/scroll_area.dart';

part 'app_shell_actions.dart';
part 'app_shell_controller.dart';
part 'app_shell_header.dart';
part 'app_shell_motion.dart';
part 'app_shell_main.dart';
part 'app_shell_root.dart';
part 'app_shell_scope.dart';
part 'app_shell_sidebar.dart';
