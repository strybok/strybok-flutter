import 'dart:convert';

import 'package:http/http.dart' as http;

/// The longest pause the `Retry-After` of a `409 IDEMPOTENCY_KEY_IN_USE` can ask for.
const Duration maxKeyInUsePause = Duration(seconds: 5);

/// For a `409 IDEMPOTENCY_KEY_IN_USE` (an earlier attempt of `createLink` with the same
/// `Idempotency-Key` still runs, decision 0037), the least pause before the next attempt: its
/// `Retry-After`, at most [maxKeyInUsePause], or zero without a usable one. `null` for any
/// other answer.
Duration? keyInUsePause(http.Response response) {
  if (response.statusCode != 409) return null;
  try {
    if (jsonDecode(response.body) case {'error': {'code': 'IDEMPOTENCY_KEY_IN_USE'}}) {
      final seconds = int.tryParse(response.headers['retry-after']?.trim() ?? '');
      if (seconds == null || seconds <= 0) return Duration.zero;
      final pause = Duration(seconds: seconds);
      return pause < maxKeyInUsePause ? pause : maxKeyInUsePause;
    }
  } on FormatException {
    // Not JSON, so not that answer.
  }
  return null;
}
