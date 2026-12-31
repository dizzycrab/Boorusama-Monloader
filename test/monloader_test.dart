import 'package:boorusama/core/monloader/monloader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepts custom post URLs and rejects invalid links', () {
    expect(Monloader.postLink('https://custom.example/posts/42?view=full')?.host,
        'custom.example');
    for (final url in ['', 'file:///tmp/x', 'https://user:pass@example.org']) {
      expect(Monloader.postLink(url), isNull);
    }
  });

  test('constructs queue endpoint from a server URL', () {
    expect(Monloader.endpoint('http://192.168.1.108:8456/')?.toString(),
        'http://192.168.1.108:8456/api/v1/queue');
    expect(Monloader.endpoint('https://example.org/monloader')?.toString(),
        'https://example.org/monloader/api/v1/queue');
  });

  test('rejects credentials, query strings and unsupported schemes', () {
    for (final url in ['file:///tmp/x', 'https://user:pass@example.org',
      'https://example.org?token=x', 'https://example.org#fragment', '']) {
      expect(Monloader.endpoint(url), isNull);
    }
  });
}
