import 'package:flutter/material.dart';
import 'package:settings_ui/settings_ui.dart';

/// The link has its own tile: as the `value` of the version tile, iOS lays it
/// out beside the title without wrapping, which squeezes the version.
List<SettingsTile> aboutVersionTiles({
  required String version,
  required String sourceLabel,
  required VoidCallback onOpenSource,
}) =>
    [
      SettingsTile(title: Text(version), leading: Icon(Icons.info)),
      SettingsTile(
          onPressed: (context) => onOpenSource(),
          title: Text(sourceLabel,
              style: TextStyle(
                decoration: TextDecoration.underline,
              )),
          leading: Icon(Icons.code)),
    ];
