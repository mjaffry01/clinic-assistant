import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show md5;
import 'package:cryptography/cryptography.dart' show SecretKeyData;
// The app's encryption package has AES in this file. Its public version cannot be called while a PDF is written.
// ignore: implementation_imports
import 'package:cryptography/src/dart/aes_impl.dart' show aesEncryptBlock, aesExpandKeyForEncrypting;
import 'package:pdf/pdf.dart';
// ignore: implementation_imports
import 'package:pdf/src/pdf/format/dict.dart';
// ignore: implementation_imports
import 'package:pdf/src/pdf/format/num.dart';
// ignore: implementation_imports
import 'package:pdf/src/pdf/format/object_base.dart';
// ignore: implementation_imports
import 'package:pdf/src/pdf/format/string.dart';

const _pad = [
  0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41, 0x64, 0x00, 0x4E, 0x56, 0xFF, 0xFA, 0x01, 0x08, //
  0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68, 0x3E, 0x80, 0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A,
];

/// Asks for a password when the PDF is opened. This is the PDF standard's own AES-128 lock
/// (ISO 32000-1, 7.6, revision 4), which phone and computer PDF readers know.
class PdfLock extends PdfEncryption {
  late final Uint8List _key;

  PdfLock(super.pdfDocument, String password) {
    final user = _padded(password.codeUnits), random = Random.secure();
    // Nobody needs the second, "owner" password, so it is random and forgotten.
    var ownerKey = md5.convert([for (var i = 0; i < 32; i++) random.nextInt(256)]).bytes;
    for (var i = 0; i < 50; i++) {
      ownerKey = md5.convert(ownerKey).bytes;
    }
    final owner = _rounds(ownerKey, user), id = pdfDocument.documentID;
    var key = md5.convert([...user, ...owner, 0xFC, 0xFF, 0xFF, 0xFF, ...id]).bytes;
    for (var i = 0; i < 50; i++) {
      key = md5.convert(key).bytes;
    }
    _key = Uint8List.fromList(key);
    final check = [..._rounds(_key, md5.convert([..._pad, ...id]).bytes), ...List.filled(16, 0)];
    PdfString plain(List<int> x) =>
        PdfString(Uint8List.fromList(x), format: PdfStringFormat.binary, encrypted: false);
    params.values.addAll({
      '/Filter': const PdfName('/Standard'),
      '/V': const PdfNum(4),
      '/R': const PdfNum(4),
      '/Length': const PdfNum(128),
      '/P': const PdfNum(-4),
      '/O': plain(owner),
      '/U': plain(check),
      '/CF': PdfDict.values({
        '/StdCF': PdfDict.values({
          '/CFM': const PdfName('/AESV2'),
          '/AuthEvent': const PdfName('/DocOpen'),
          '/Length': const PdfNum(16),
        }),
      }),
      '/StmF': const PdfName('/StdCF'),
      '/StrF': const PdfName('/StdCF'),
    });
  }

  static List<int> _padded(List<int> x) => [...x, ..._pad].sublist(0, 32);

  static List<int> _rounds(List<int> key, List<int> data) {
    for (var i = 0; i < 20; i++) {
      data = _rc4([for (final k in key) k ^ i], data);
    }
    return data;
  }

  static List<int> _rc4(List<int> key, List<int> data) {
    final s = List.generate(256, (i) => i);
    void swap(int a, int b) {
      final x = s[a];
      s[a] = s[b];
      s[b] = x;
    }

    for (var i = 0, j = 0; i < 256; i++) {
      j = (j + s[i] + key[i % key.length]) & 255;
      swap(i, j);
    }
    var i = 0, j = 0;
    return [
      for (final x in data)
        () {
          i = (i + 1) & 255;
          j = (j + s[i]) & 255;
          swap(i, j);
          return x ^ s[(s[i] + s[j]) & 255];
        }(),
    ];
  }

  @override
  Uint8List encrypt(Uint8List input, PdfObjectBase object) {
    final n = object.objser, g = object.objgen, random = Random.secure();
    final key = aesExpandKeyForEncrypting(SecretKeyData(
        md5.convert([..._key, n & 255, n >> 8 & 255, n >> 16 & 255, g & 255, g >> 8 & 255, 0x73, 0x41, 0x6C, 0x54]).bytes));
    final fill = 16 - input.length % 16, out = Uint8List(16 + input.length + fill);
    for (var i = 0; i < 16; i++) {
      out[i] = random.nextInt(256);
    }
    out
      ..setAll(16, input)
      ..fillRange(16 + input.length, out.length, fill);
    final words = Uint32List.view(out.buffer);
    for (var i = 4; i < words.length; i += 4) {
      for (var k = 0; k < 4; k++) {
        words[i + k] ^= words[i + k - 4];
      }
      aesEncryptBlock(words, i, words, i, key);
    }
    return out;
  }
}
