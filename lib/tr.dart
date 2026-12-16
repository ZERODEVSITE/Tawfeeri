import 'package:flutter/widgets.dart';

/// Picks the Arabic or English string according to the app language.
String tr(BuildContext context, String ar, String en) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
