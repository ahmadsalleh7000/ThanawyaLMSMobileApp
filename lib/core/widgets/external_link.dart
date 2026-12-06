import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/generated/app_localizations.dart';

/// Opens web content (videos on YouTube/Vimeo, signed PDFs) outside the app.
/// Only http(s) is allowed so server data can never launch other schemes, and
/// no API credentials are attached: these URLs are public or self-signed.
Future<void> openExternal(BuildContext context, String? url) async {
  final uri = Uri.tryParse(url ?? '');
  final messenger = ScaffoldMessenger.of(context);
  final message = AppLocalizations.of(context).openLinkError;
  final allowed =
      uri != null &&
      uri.hasAuthority &&
      (uri.scheme == 'https' || uri.scheme == 'http');
  var opened = false;
  if (allowed) {
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
  }
  if (!opened) messenger.showSnackBar(SnackBar(content: Text(message)));
}
