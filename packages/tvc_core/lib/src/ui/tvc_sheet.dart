import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Modal bottom sheet: xl top radius, drag handle, 40% scrim, max 90% height, safe area.
abstract final class TvcSheet {
  static Future<T?> show<T>(BuildContext context, {String? title, required WidgetBuilder builder}) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9, maxWidth: 640),
      builder: (context) {
        final k = context.tvc;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(k.gutter, 0, k.gutter, k.gutter + MediaQuery.viewInsetsOf(context).bottom),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (title != null) ...[
                Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
                SizedBox(height: k.lg),
              ],
              builder(context),
            ]),
          ),
        );
      },
    );
  }
}
