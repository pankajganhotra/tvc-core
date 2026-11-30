import 'package:material_ui/material_ui.dart';

/// Type-DELETE-to-confirm dialog. Resolves to true when confirmed.
/// [what] completes "This deletes your …" e.g. "profile, food log and weights".
Future<bool> confirmDeleteAccount(
  BuildContext context, {
  required String appName,
  required String what,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => DeleteAccountDialog(appName: appName, what: what),
  );
  return ok == true;
}

/// Owns its controller so the closing animation never builds a disposed one.
class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({
    super.key,
    required this.appName,
    required this.what,
  });

  final String appName;
  final String what;

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Delete account?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'This deletes your ${widget.what}, and your ${widget.appName} account. '
          'It cannot be undone. Type DELETE to confirm.',
        ),
        TextField(
          key: const Key('confirmDelete'),
          controller: _c,
          onChanged: (_) => setState(() {}),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _c.text == 'DELETE'
            ? () => Navigator.pop(context, true)
            : null,
        child: const Text('Delete'),
      ),
    ],
  );
}
