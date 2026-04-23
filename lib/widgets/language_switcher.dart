import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

class LanguageSwitcher extends StatelessWidget {
  const LanguageSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    final currentLocale = context.locale;
    final isTurkish = currentLocale.languageCode == 'tr';

    return TextButton.icon(
      icon: const Icon(Icons.language, size: 20),
      label: Text(
        isTurkish ? 'TR' : 'EN',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.primary,
      ),
      onPressed: () {
        if (isTurkish) {
          context.setLocale(const Locale('en'));
        } else {
          context.setLocale(const Locale('tr'));
        }
      },
    );
  }
}
