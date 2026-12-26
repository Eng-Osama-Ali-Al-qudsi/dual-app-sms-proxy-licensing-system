import 'package:flutter/material.dart';

import '../../app/localization/app_localizations.dart';

/// Convenience getters on [BuildContext] for theme, colors, and localization.
extension AppBuildContextX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  ThemeData get theme => Theme.of(this);
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  bool get isRtl => Directionality.of(this) == TextDirection.rtl;
}
