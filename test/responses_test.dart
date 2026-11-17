import 'dart:convert';

import 'package:descope/src/internal/http/responses.dart';
import 'package:descope/src/internal/others/stubs/stub_web.dart';
import 'package:descope/src/internal/routes/shared.dart';
import 'package:descope/src/session/session.dart';
import 'package:descope/src/session/storage.dart';
import 'package:flutter_test/flutter_test.dart';

const _jwt = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6Ikdvb2dseSBNY0ZsdXR0ZXIiLCJpYXQiOjE1MTYyMzkwMjIsImlzcyI6Imh0dHBzOi8vZGVzY29wZS5jb20vYmxhL1AxMjMiLCJleHAiOjE2MDMxNzY2MTQsInBlcm1pc3Npb25zIjpbImQiLCJlIl0sInJvbGVzIjpbInVzZXIiXSwidGVuYW50cyI6eyJ0ZW5hbnQiOnsicGVybWlzc2lvbnMiOlsiYSIsImIiLCJjIl0sInJvbGVzIjpbImFkbWluIl19fX0.MuAWVKcw4xLNTvgTa-1lilcTcu8bd7sNV7xS55LD55M';

Map<String, dynamic> _payload({Map<String, dynamic>? flowOutput}) => {
      'sessionJwt': _jwt,
      'refreshJwt': _jwt,
      'firstSeen': true,
      'user': {
        'userId': 'userId',
        'loginIds': ['loginId'],
        'verifiedEmail': true,
        'verifiedPhone': false,
        'createdTime': 1234567890,
        'password': false,
        'status': 'enabled',
        'roleNames': <String>[],
        'ssoAppIds': <String>[],
      },
      if (flowOutput != null) 'flowOutput': flowOutput,
    };

void main() {
  test('flow output is parsed when present', () {
    final response = JWTServerResponse.fromJson(_payload(flowOutput: {
      'key': 'value',
      'count': 3,
      'nested': {'inner': true},
    })).toAuthenticationResponse();

    expect(response.flowOutput['key'], 'value');
    expect(response.flowOutput['count'], 3);
    expect((response.flowOutput['nested'] as Map)['inner'], true);
  });

  test('flow output is empty when missing', () {
    final response = JWTServerResponse.fromJson(_payload()).toAuthenticationResponse();
    expect(response.flowOutput, isEmpty);
  });

  test('external passkey is parsed when present', () {
    final response = JWTServerResponse.fromJson({..._payload(), 'externalPasskey': true}).toAuthenticationResponse();
    expect(response.isExternalPasskey, true);
  });

  test('external passkey is false when missing', () {
    final response = JWTServerResponse.fromJson(_payload()).toAuthenticationResponse();
    expect(response.isExternalPasskey, false);
  });

  test('ML-DSA session token from the body is decoded, stored and refreshed', () async {
    final mldsa = _mldsaJwt();
    expect(mldsa.length, greaterThan(3000));

    final auth = JWTServerResponse.fromJson({..._payload(), 'sessionJwt': mldsa}).toAuthenticationResponse();
    expect(auth.sessionToken.jwt, mldsa);
    expect(auth.sessionToken.projectId, 'P123');
    expect(auth.refreshToken.jwt, _jwt);

    final session = DescopeSession.fromAuthenticationResponse(auth);
    final storage = SessionStorage(projectId: 'P123', store: SessionStorageWebStore());
    window.sessionStorage.clear();
    await storage.saveSession(session);
    final loaded = await storage.loadSession();
    expect(loaded?.sessionToken.jwt, mldsa);
    expect(loaded?.refreshToken.jwt, _jwt);

    final refreshed = _mldsaJwt(sub: 'refreshed');
    session.updateTokens(JWTServerResponse.fromJson({'sessionJwt': refreshed, 'firstSeen': false}).toRefreshResponse());
    expect(session.sessionToken.jwt, refreshed);
    expect(session.refreshToken.jwt, _jwt);
  });
}

// An ML-DSA-44 shaped token: alg header ML-DSA-44 and a 2420 byte signature
String _mldsaJwt({String sub = 'user'}) {
  String enc(Object value) => base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  final header = enc({'alg': 'ML-DSA-44', 'typ': 'JWT'});
  final payload = enc({'sub': sub, 'iss': 'https://descope.com/bla/P123', 'exp': 4102444800});
  final signature = base64Url.encode(List.filled(2420, 7)).replaceAll('=', '');
  return '$header.$payload.$signature';
}
