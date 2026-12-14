import 'dart:convert' show base64Decode, base64Encode;
import 'dart:typed_data' show Uint8List;

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter/foundation.dart' show immutable;

import 'carwash_order.dart';

/// How the outlet's checkout QRIS is rendered during customer payment.
enum QrisSourceMode {
  defaultGenerated('BAWAAN APLIKASI'),
  emvcoDynamic('QRIS DINAMIS'),
  customStatic('QR DIGITAL STATIS'),
  uploadedImage('GAMBAR QR');

  const QrisSourceMode(this.badgeLabel);

  final String badgeLabel;
}

/// Persisted digital QRIS configuration owned by the active carwash outlet.
@immutable
class QrisConfig {
  const QrisConfig({
    this.mode = QrisSourceMode.defaultGenerated,
    this.rawPayload,
    this.merchantName,
    this.merchantCity,
    this.nmid,
    this.embedOrderAmount = true,
    this.fallbackImageBase64,
    this.sourceFileName,
    this.updatedAt,
  });

  const QrisConfig.defaultConfig() : this();

  static const String defaultNmid = 'ID1029384756382';
  static const String defaultMerchantName = 'TelU Carwash POS';

  final QrisSourceMode mode;
  final String? rawPayload;
  final String? merchantName;
  final String? merchantCity;
  final String? nmid;
  final bool embedOrderAmount;
  final String? fallbackImageBase64;
  final String? sourceFileName;
  final DateTime? updatedAt;

  bool get hasCustomQr => mode != QrisSourceMode.defaultGenerated;

  String get resolvedMerchantName =>
      merchantName?.trim().isNotEmpty == true
      ? merchantName!.trim()
      : defaultMerchantName;

  String get resolvedNmid =>
      nmid?.trim().isNotEmpty == true ? nmid!.trim() : defaultNmid;

  /// Decodes [fallbackImageBase64] cleanly when present and valid; returns `null` otherwise.
  Uint8List? decodeFallbackImageBytes() {
    final encoded = fallbackImageBase64?.trim();
    if (encoded == null || encoded.isEmpty) {
      return null;
    }
    try {
      return base64Decode(encoded);
    } catch (_) {
      return null;
    }
  }

  static String encodeFallbackImageBytes(Uint8List bytes) => base64Encode(bytes);

  factory QrisConfig.fromFirestore(Map<String, dynamic>? data) {
    if (data == null || data.isEmpty) {
      return const QrisConfig.defaultConfig();
    }
    return QrisConfig(
      mode: enumFromName(
        QrisSourceMode.values,
        data['mode'],
        QrisSourceMode.defaultGenerated,
      ),
      rawPayload: (data['rawPayload'] as String?)?.trim(),
      merchantName: (data['merchantName'] as String?)?.trim(),
      merchantCity: (data['merchantCity'] as String?)?.trim(),
      nmid: (data['nmid'] as String?)?.trim(),
      embedOrderAmount: data['embedOrderAmount'] as bool? ?? true,
      fallbackImageBase64: (data['fallbackImageBase64'] as String?)?.trim(),
      sourceFileName: (data['sourceFileName'] as String?)?.trim(),
      updatedAt: parseFirestoreTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return <String, dynamic>{
      'mode': mode.name,
      'rawPayload': rawPayload,
      'merchantName': merchantName,
      'merchantCity': merchantCity,
      'nmid': nmid,
      'embedOrderAmount': embedOrderAmount,
      'fallbackImageBase64': fallbackImageBase64,
      'sourceFileName': sourceFileName,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  QrisConfig copyWith({
    QrisSourceMode? mode,
    String? rawPayload,
    bool clearRawPayload = false,
    String? merchantName,
    bool clearMerchantName = false,
    String? merchantCity,
    bool clearMerchantCity = false,
    String? nmid,
    bool clearNmid = false,
    bool? embedOrderAmount,
    String? fallbackImageBase64,
    bool clearFallbackImage = false,
    String? sourceFileName,
    bool clearSourceFileName = false,
    DateTime? updatedAt,
  }) {
    return QrisConfig(
      mode: mode ?? this.mode,
      rawPayload: clearRawPayload ? null : (rawPayload ?? this.rawPayload),
      merchantName: clearMerchantName
          ? null
          : (merchantName ?? this.merchantName),
      merchantCity: clearMerchantCity
          ? null
          : (merchantCity ?? this.merchantCity),
      nmid: clearNmid ? null : (nmid ?? this.nmid),
      embedOrderAmount: embedOrderAmount ?? this.embedOrderAmount,
      fallbackImageBase64: clearFallbackImage
          ? null
          : (fallbackImageBase64 ?? this.fallbackImageBase64),
      sourceFileName: clearSourceFileName
          ? null
          : (sourceFileName ?? this.sourceFileName),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is QrisConfig &&
            runtimeType == other.runtimeType &&
            mode == other.mode &&
            rawPayload == other.rawPayload &&
            merchantName == other.merchantName &&
            merchantCity == other.merchantCity &&
            nmid == other.nmid &&
            embedOrderAmount == other.embedOrderAmount &&
            fallbackImageBase64 == other.fallbackImageBase64 &&
            sourceFileName == other.sourceFileName &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    mode,
    rawPayload,
    merchantName,
    merchantCity,
    nmid,
    embedOrderAmount,
    fallbackImageBase64,
    sourceFileName,
    updatedAt,
  );
}
