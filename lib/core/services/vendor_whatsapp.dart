import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/app_state_scope.dart';

Uri? vendorWhatsAppUri(String? phone) {
  final number = phone?.replaceAll(RegExp(r'[\s().-]'), '') ?? '';
  if (!RegExp(r'^\+?\d+$').hasMatch(number)) return null;
  var digits = number.replaceFirst(RegExp(r'^(\+|00)'), '');
  if (!number.startsWith('+') &&
      !number.startsWith('00') &&
      RegExp(r'^0?[6-9]\d{9}$').hasMatch(digits)) {
    digits = '91${digits.substring(digits.length - 10)}';
  }
  if (!RegExp(r'^[1-9]\d{7,14}$').hasMatch(digits)) return null;
  return Uri.https('wa.me', '/$digits');
}

Future<void> openVendorWhatsApp(BuildContext context, String vendorId) async {
  var message = 'Unable to load vendor contact details. Please try again.';
  try {
    final profile = await AppStateScope.read(context).vendorProfile(vendorId);
    if (!context.mounted) return;
    if (profile != null) {
      final uri = vendorWhatsAppUri(profile.businessPhone);
      if (uri == null) {
        message = 'This vendor has no public WhatsApp number.';
      } else {
        message = 'Unable to open WhatsApp.';
        if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
      }
    }
  } catch (error) {
    debugPrint('Vendor contact failed: ${error.runtimeType}');
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
