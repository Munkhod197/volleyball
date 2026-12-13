import 'package:web/web.dart' as web;

String? consumeWebLoginCode() {
  final uri = Uri.base;
  const prefix = 'sign-in=';
  if (!uri.fragment.startsWith(prefix)) return null;
  final history = web.window.history;
  history.replaceState(history.state, '', uri.removeFragment().toString());
  return uri.fragment.substring(prefix.length);
}
