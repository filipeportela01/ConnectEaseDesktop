import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../common.dart';
import '../widgets/ios_share_view.dart';
import 'home_page.dart';

const _channel = MethodChannel('connectease/broadcast');

class IosSharePage extends StatelessWidget implements PageShape {
  IosSharePage({Key? key}) : super(key: key);

  @override
  final title = translate('ios-share-title');

  @override
  final icon = const Icon(Icons.mobile_screen_share);

  @override
  final appBarActions = const <Widget>[];

  @override
  Widget build(BuildContext context) => IosShareView(
        tr: translate,
        onStart: () async =>
            await _channel.invokeMethod<String>('start') ?? '',
      );
}
