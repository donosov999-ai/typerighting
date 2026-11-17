import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/data/desktop_update.dart';

Future<({String publicKey, Future<String> Function(Uint8List data) sign})>
_makeMinisignFixture() async {
  final algorithm = Ed25519();
  final keyPair = await algorithm.newKeyPair();
  final publicKey = await keyPair.extractPublicKey();
  final keyId = Uint8List.fromList(List.generate(8, (i) => i + 1));

  final rawPublic = Uint8List.fromList([
    0x45,
    0x64,
    ...keyId,
    ...publicKey.bytes,
  ]);
  final publicKeyEncoded = base64Encode(
    utf8.encode(
      'untrusted comment: minisign public key: TEST\n${base64Encode(rawPublic)}\n',
    ),
  );

  Future<String> sign(Uint8List data) async {
    const trustedComment = 'test comment';
    final message = Uint8List.fromList([
      ...data,
      ...utf8.encode(trustedComment),
      0x0a,
    ]);
    final signature = await algorithm.sign(message, keyPair: keyPair);
    final rawSignature = Uint8List.fromList([
      0x45,
      0x64,
      ...keyId,
      ...signature.bytes,
    ]);
    return 'untrusted comment: signature from test\n'
        'trusted comment: $trustedComment\n'
        '${base64Encode(rawSignature)}\n';
  }

  return (publicKey: publicKeyEncoded, sign: sign);
}

void main() {
  test('verifyMinisign accepts a valid signature and rejects tampering', () async {
    final fixture = await _makeMinisignFixture();
    final data = Uint8List.fromList(utf8.encode('TypeFree update artifact'));
    final signature = await fixture.sign(data);

    expect(
      await verifyMinisign(fixture.publicKey, signature, data),
      isTrue,
    );

    final tampered = Uint8List.fromList([...data, 0x20]);
    expect(
      await verifyMinisign(fixture.publicKey, signature, tampered),
      isFalse,
    );
  });

  test('verifyMinisign rejects a signature for a different key', () async {
    final fixtureA = await _makeMinisignFixture();
    final fixtureB = await _makeMinisignFixture();
    final data = Uint8List.fromList(utf8.encode('artifact'));
    final signature = await fixtureA.sign(data);

    expect(
      await verifyMinisign(fixtureB.publicKey, signature, data),
      isFalse,
    );
  });

  test('verifyMinisign rejects malformed public key and signature', () async {
    final data = Uint8List.fromList(utf8.encode('artifact'));
    expect(await verifyMinisign('not-base64', 'not-base64', data), isFalse);
  });

  test('embedded updatePublicKey parses as Ed25519', () {
    final bytes = minisignPublicKeyBytes(updatePublicKey);
    expect(bytes.length, 32);
  });
}
