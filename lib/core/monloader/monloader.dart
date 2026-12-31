import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:kurumi/kurumi.dart' show Kurumi;

/// Local settings and a single-post queue request for Monloader.
class Monloader {
  static const _storage = FlutterSecureStorage();
  static const _urlKey = 'monloader_url';
  static const _tokenKey = 'monloader_token';

  static Uri? endpoint(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty ||
        !{'http', 'https'}.contains(uri.scheme) || uri.userInfo.isNotEmpty ||
        uri.hasQuery || uri.hasFragment) return null;
    final base = uri.path.replaceFirst(RegExp(r'/+$'), '');
    return uri.replace(path: '$base/api/v1/queue');
  }

  static Future<bool> configure(BuildContext context) async {
    final overlay = Navigator.of(context, rootNavigator: true).overlay?.context;
    if (overlay != null) context = overlay;
    try {
      return await _configure(context);
    } catch (_) {
      if (context.mounted) Kurumi.showErrorToast(context, 'Could not save or load Monloader settings');
      return false;
    }
  }

  static Future<bool> _configure(BuildContext context) async {
    final url = TextEditingController(text: await _storage.read(key: _urlKey) ?? '');
    final token = TextEditingController(text: await _storage.read(key: _tokenKey) ?? '');
    if (!context.mounted) { url.dispose(); token.dispose(); return false; }
    String? error;
    var obscure = true;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Monloader settings'),
          content: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: url, keyboardType: TextInputType.url,
                autocorrect: false, decoration: const InputDecoration(
                  labelText: 'Server URL', hintText: 'http://192.168.1.108:8456')),
              TextField(controller: token, obscureText: obscure, autocorrect: false,
                enableSuggestions: false, decoration: InputDecoration(
                  labelText: 'API token', suffixIcon: IconButton(
                    onPressed: () => setState(() => obscure = !obscure),
                    icon: Icon(obscure ? Icons.visibility : Icons.visibility_off)))),
              const Text('Use HTTPS when available. HTTP sends the token unencrypted.'),
              if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
            ],
          )),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            TextButton(onPressed: () {
              if (endpoint(url.text) == null || token.text.trim().isEmpty) {
                setState(() => error = 'Enter a valid server URL and token.');
                return;
              }
              Navigator.pop(dialogContext, true);
            }, child: const Text('Save')),
          ],
        ),
      ),
    );
    if (saved == true) {
      await _storage.write(key: _urlKey, value: url.text.trim());
      await _storage.write(key: _tokenKey, value: token.text.trim());
      if (context.mounted) Kurumi.showSuccessToast(context, 'Monloader settings saved');
    }
    url.dispose();
    token.dispose();
    return saved == true;
  }

  static Uri? postLink(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null || !{'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty || uri.userInfo.isNotEmpty) return null;
    return uri;
  }

  // Custom engines may not provide a post page URL.
  static Future<String?> _requestPostLink(BuildContext context) async {
    final controller = TextEditingController();
    String? error;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Post URL for Monloader'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: InputDecoration(labelText: 'Post page URL', errorText: error),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel')),
            TextButton(onPressed: () {
              final link = postLink(controller.text);
              if (link == null) {
                setState(() => error = 'Enter a valid HTTP or HTTPS URL.');
                return;
              }
              Navigator.pop(dialogContext, link.toString());
            }, child: const Text('Continue')),
          ],
        ),
      ),
    );
    controller.dispose();
    return result;
  }

  static Future<void> send(BuildContext context, String postUrl) async {
    final overlay = Navigator.of(context, rootNavigator: true).overlay?.context;
    if (overlay != null) context = overlay;
    if (postLink(postUrl) == null) {
      final supplied = await _requestPostLink(context);
      if (supplied == null || !context.mounted) return;
      postUrl = supplied;
    }
    try {
      var url = await _storage.read(key: _urlKey);
      var token = await _storage.read(key: _tokenKey);
      if (!context.mounted) return;
      if (url == null || token == null || endpoint(url) == null) {
        if (!await configure(context)) return;
        url = await _storage.read(key: _urlKey);
        token = await _storage.read(key: _tokenKey);
      }
      final target = endpoint(url ?? '');
      if (target == null || token == null) return;
      final request = http.Request('POST', target)
        ..followRedirects = false
        ..headers.addAll({'Authorization': 'Bearer $token', 'Content-Type': 'application/json'})
        ..body = jsonEncode({'url': postUrl});
      final client = http.Client();
      try {
        final response = await client.send(request).timeout(const Duration(seconds: 30));
        if (!context.mounted) return;
        if (response.statusCode >= 200 && response.statusCode < 300) {
          Kurumi.showSuccessToast(context, 'Sent to Monloader');
        } else {
          Kurumi.showErrorToast(context, 'Monloader returned HTTP ${response.statusCode}');
        }
      } finally {
        client.close();
      }
    } catch (_) {
      if (context.mounted) {
        Kurumi.showErrorToast(context, 'Could not reach Monloader. Check the URL and token.');
      }
    }
  }

}
