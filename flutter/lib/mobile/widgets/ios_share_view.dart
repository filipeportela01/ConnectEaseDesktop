import 'package:flutter/material.dart';

const kIosShareStarted = 'started';
const kIosShareWarningKey = Key('ios-share-warning');

const _warnings = {
  'simulator': 'ios-share-simulator',
  'notifications-denied': 'ios-share-notifications-denied',
};

class IosShareView extends StatefulWidget {
  const IosShareView({Key? key, required this.tr, required this.onStart})
      : super(key: key);

  final String Function(String key) tr;
  final Future<String> Function() onStart;

  @override
  State<IosShareView> createState() => _IosShareViewState();
}

class _IosShareViewState extends State<IosShareView> {
  String? _warning;

  Future<void> _start() async {
    String result;
    try {
      result = await widget.onStart();
    } catch (e) {
      debugPrint('Failed to open the broadcast picker: $e');
      result = '';
    }
    if (!mounted) return;
    setState(() {
      _warning = result == kIosShareStarted
          ? null
          : _warnings[result] ?? 'ios-share-unavailable';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.mobile_screen_share,
              size: 64, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(widget.tr('ios-share-desc'),
              textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
          const SizedBox(height: 24),
          Text(widget.tr('ios-share-steps')),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _start,
            icon: const Icon(Icons.screen_share),
            label: Text(widget.tr('ios-share-start')),
          ),
          if (_warning != null)
            Padding(
              key: kIosShareWarningKey,
              padding: const EdgeInsets.only(top: 16),
              child: Text(widget.tr(_warning!),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.error)),
            ),
          const SizedBox(height: 24),
          Text(widget.tr('ios-share-stop'), style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
