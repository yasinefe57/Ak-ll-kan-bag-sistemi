import 'dart:convert';
import 'dart:typed_data';

import '../models/hemovigilance_models.dart';

/// Değiştirilemez Hemovijilans Zinciri bloğu.
class HemovigilanceBlock {
  const HemovigilanceBlock({
    required this.index,
    required this.stageTitle,
    required this.timestamp,
    required this.payload,
    required this.previousHash,
    required this.hash,
  });

  final int index;
  final String stageTitle;
  final DateTime timestamp;
  final String payload;
  final String previousHash;
  final String hash;
}

class LedgerVerificationResult {
  const LedgerVerificationResult({
    required this.isValid,
    required this.verifiedBlockCount,
    required this.message,
  });

  final bool isValid;
  final int verifiedBlockCount;
  final String message;
}

/// Harici paket gerektirmeyen saf Dart FIPS 180-4 SHA-256 motoru ve
/// Hemovijilans blok zinciri doğrulayıcısı.
class HemovigilanceLedgerService {
  HemovigilanceLedgerService._();

  static final String genesisHash = '0' * 64;

  static const List<int> _k = [
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
    0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
    0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
    0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
    0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
    0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  static int _rotr(int x, int n) =>
      ((x & 0xffffffff) >> n) | ((x << (32 - n)) & 0xffffffff);

  /// Verilen metnin 64 karakterlik hex SHA-256 özetini hesaplar.
  static String sha256Hex(String input) {
    final bytes = utf8.encode(input);
    final bitLen = bytes.length * 8;
    final paddedLen = ((bytes.length + 9 + 63) ~/ 64) * 64;
    final padded = Uint8List(paddedLen)
      ..setAll(0, bytes)
      ..[bytes.length] = 0x80;

    final bd = ByteData.sublistView(padded);
    bd.setUint64(paddedLen - 8, bitLen, Endian.big);

    var h0 = 0x6a09e667;
    var h1 = 0xbb67ae85;
    var h2 = 0x3c6ef372;
    var h3 = 0xa54ff53a;
    var h4 = 0x510e527f;
    var h5 = 0x9b05688c;
    var h6 = 0x1f83d9ab;
    var h7 = 0x5be0cd19;

    final w = List<int>.filled(64, 0);
    for (var offset = 0; offset < paddedLen; offset += 64) {
      for (var i = 0; i < 16; i++) {
        w[i] = bd.getUint32(offset + i * 4, Endian.big);
      }
      for (var i = 16; i < 64; i++) {
        final s0 = _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ ((w[i - 15] & 0xffffffff) >> 3);
        final s1 = _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ ((w[i - 2] & 0xffffffff) >> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
      }

      var a = h0;
      var b = h1;
      var c = h2;
      var d = h3;
      var e = h4;
      var f = h5;
      var g = h6;
      var h = h7;

      for (var i = 0; i < 64; i++) {
        final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final ch = (e & f) ^ ((~e) & g);
        final temp1 = (h + s1 + ch + _k[i] + w[i]) & 0xffffffff;
        final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xffffffff;

        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
      }

      h0 = (h0 + a) & 0xffffffff;
      h1 = (h1 + b) & 0xffffffff;
      h2 = (h2 + c) & 0xffffffff;
      h3 = (h3 + d) & 0xffffffff;
      h4 = (h4 + e) & 0xffffffff;
      h5 = (h5 + f) & 0xffffffff;
      h6 = (h6 + g) & 0xffffffff;
      h7 = (h7 + h) & 0xffffffff;
    }

    return [h0, h1, h2, h3, h4, h5, h6, h7]
        .map((v) => v.toRadixString(16).padLeft(8, '0'))
        .join();
  }

  static String computeBlockHash({
    required int index,
    required String stageTitle,
    required DateTime timestamp,
    required String payload,
    required String previousHash,
  }) {
    return sha256Hex(
      '$index|$stageTitle|${timestamp.toIso8601String()}|$payload|$previousHash',
    );
  }

  /// Bağış kaydından 5 aşamalı değiştirilemez SHA-256 hemovijilans zinciri üretir.
  static List<HemovigilanceBlock> buildChain(BloodJourneyRecord record) {
    final stageLabels = [
      'Bağış Alındı',
      'NAT/ELISA Tarama',
      'Stok / Soğuk Zincir',
      'Cross-Match Onayı',
      'Transfüzyon Tamamlandı',
    ];
    final blocks = <HemovigilanceBlock>[];
    var prevHash = genesisHash;

    for (var i = 0; i < stageLabels.length; i++) {
      final ts = i < record.stages.length && record.stages[i].completedAt != null
          ? record.stages[i].completedAt!
          : record.donatedAt.add(Duration(hours: (i + 1) * 6));
      final payload =
          '${record.unitBarcode}|${record.bloodGroup}|+${record.coldChainTempC.toStringAsFixed(1)}C|${stageLabels[i]}';
      final hash = computeBlockHash(
        index: i,
        stageTitle: stageLabels[i],
        timestamp: ts,
        payload: payload,
        previousHash: prevHash,
      );
      blocks.add(
        HemovigilanceBlock(
          index: i,
          stageTitle: stageLabels[i],
          timestamp: ts,
          payload: payload,
          previousHash: prevHash,
          hash: hash,
        ),
      );
      prevHash = hash;
    }

    return blocks;
  }

  /// Tüm zincirin bütünlüğünü doğrular (kurcalanma tespiti).
  static LedgerVerificationResult verifyChain(List<HemovigilanceBlock> blocks) {
    if (blocks.isEmpty) {
      return const LedgerVerificationResult(
        isValid: false,
        verifiedBlockCount: 0,
        message: 'Zincirde doğrulanacak blok bulunamadı.',
      );
    }

    var expectedPrev = genesisHash;
    for (var i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      if (b.previousHash != expectedPrev) {
        return LedgerVerificationResult(
          isValid: false,
          verifiedBlockCount: i,
          message: 'Blok #${b.index} önceki özet (previousHash) zinciri kırılmış!',
        );
      }
      final recomputed = computeBlockHash(
        index: b.index,
        stageTitle: b.stageTitle,
        timestamp: b.timestamp,
        payload: b.payload,
        previousHash: b.previousHash,
      );
      if (recomputed != b.hash) {
        return LedgerVerificationResult(
          isValid: false,
          verifiedBlockCount: i,
          message: 'Blok #${b.index} (${b.stageTitle}) SHA-256 özeti uyuşmuyor!',
        );
      }
      expectedPrev = b.hash;
    }

    return LedgerVerificationResult(
      isValid: true,
      verifiedBlockCount: blocks.length,
      message:
          '${blocks.length} aşamalı SHA-256 hemovijilans zinciri doğrulandı (Değiştirilmemiş).',
    );
  }
}
