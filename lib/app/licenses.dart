import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';

/// Adds the licences that Flutter can't collect from the packages by itself.
void registerLicenses() => LicenseRegistry.addLicense(() async* {
  yield LicenseEntryWithLineBreaks(const [
    'Roboto',
  ], await rootBundle.loadString('assets/fonts/LICENSE.txt'));
});

/// Opens the page with the credits of all data and the licences of all code.
void showLicenses(BuildContext context) {
  final strings = AppStrings.of(context);
  showLicensePage(
    context: context,
    applicationName: strings.appTitle,
    applicationLegalese: strings.licensesData,
  );
}
