import 'dart:typed_data' show Int32List, Uint8List;

import 'package:flutter/foundation.dart' show immutable;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:zxing2/qrcode.dart';

import '../models/qris_config.dart';

/// Raw picked image bytes plus filename metadata returned by the image picker.
@immutable
class PickedQrImage {
  const PickedQrImage({
    required this.bytes,
    required this.fileName,
  });

  final Uint8List bytes;
  final String fileName;
}

/// Default runtime [ImagePicker] adapter picking gallery or camera photos.
Future<PickedQrImage?> pickQrImageWithImagePicker(ImageSource source) async {
  final picker = ImagePicker();
  final picked = await picker.pickImage(
    source: source,
    maxWidth: 1280,
    maxHeight: 1280,
    imageQuality: 92,
  );
  if (picked == null) {
    return null;
  }
  final bytes = await picked.readAsBytes();
  return PickedQrImage(
    bytes: bytes,
    fileName: picked.name.trim().isNotEmpty ? picked.name.trim() : 'qris.jpg',
  );
}

/// Parsed metadata extracted from an EMVCo QRIS payload string.
@immutable
class ParsedEmvcoQris {
  const ParsedEmvcoQris({
    required this.tags,
    this.merchantName,
    this.merchantCity,
    this.nmid,
  });

  final List<EmvTlvTag> tags;
  final String? merchantName;
  final String? merchantCity;
  final String? nmid;
}

/// Single parsed EMVCo tag-length-value segment.
@immutable
class EmvTlvTag {
  const EmvTlvTag({
    required this.tag,
    required this.value,
  });

  final String tag;
  final String value;

  String encode() {
    final len = value.length.toString().padLeft(2, '0');
    return '$tag$len$value';
  }
}

/// Outcome returned when digitizing an uploaded QR picture or raw text payload.
@immutable
class QrisDigitizeResult {
  const QrisDigitizeResult({
    required this.config,
    required this.decodedFromQr,
    required this.statusMessage,
  });

  final QrisConfig config;
  final bool decodedFromQr;
  final String statusMessage;
}

/// Service converting static QRIS photos/text into clean vector Digital QRIS
/// payloads with per-order dynamic pricing and CRC-16/CCITT checksums.
class QrisService {
  const QrisService();

  /// Computes standard CRC-16/CCITT (`0x1021`, seed `0xFFFF`) uppercase hex.
  static String computeCrc16Ccitt(String input) {
    var crc = 0xFFFF;
    for (final codeUnit in input.codeUnits) {
      crc ^= (codeUnit & 0xFF) << 8;
      for (var i = 0; i < 8; i++) {
        crc = (crc & 0x8000) != 0 ? ((crc << 1) ^ 0x1021) : (crc << 1);
        crc &= 0xFFFF;
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }

  /// Builds a default EMVCo QRIS payload from merchant [nmid] and [amount].
  static String buildDefaultQrisPayload({
    required int amount,
    required String nmid,
    required String reference,
    String merchantName = 'TELU CARWASH POS',
    String city = 'BANDUNG',
  }) {
    String tlv(String tag, String value) =>
        '$tag${value.length.toString().padLeft(2, '0')}$value';

    final cleanNmid = nmid.trim();
    final cleanRef = reference.trim().isEmpty ? 'TELUCARWASH' : reference.trim();
    final truncatedRef =
        cleanRef.length > 25 ? cleanRef.substring(0, 25) : cleanRef;
    final safeAmount = amount < 0 ? 0 : amount;
    final safeMerchant = merchantName.trim().isEmpty
        ? 'TELU CARWASH POS'
        : merchantName.trim().substring(
            0,
            merchantName.trim().length > 25 ? 25 : merchantName.trim().length,
          );
    final safeCity = city.trim().isEmpty
        ? 'BANDUNG'
        : city.trim().substring(
            0,
            city.trim().length > 15 ? 15 : city.trim().length,
          );

    final merchantInfo = [
      tlv('00', 'ID.CO.QRIS.WWW'),
      tlv('01', cleanNmid),
      tlv('02', truncatedRef),
      tlv('03', 'UMI'),
    ].join();

    final additionalData = tlv('01', truncatedRef);

    final bodyWithoutCrc = [
      tlv('00', '01'),
      tlv('01', safeAmount > 0 ? '12' : '11'),
      tlv('26', merchantInfo),
      tlv('52', '7542'),
      tlv('53', '360'),
      if (safeAmount > 0) tlv('54', '$safeAmount'),
      tlv('58', 'ID'),
      tlv('59', safeMerchant),
      tlv('60', safeCity),
      tlv('62', additionalData),
      '6304',
    ].join();

    return '$bodyWithoutCrc${computeCrc16Ccitt(bodyWithoutCrc)}';
  }

  /// Parses an EMVCo QRIS TLV string if syntactically valid; returns `null` if not EMVCo.
  ParsedEmvcoQris? tryParseEmvcoQris(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length < 12) {
      return null;
    }

    final tags = _parseTlvStream(trimmed);
    if (tags == null || tags.isEmpty) {
      return null;
    }

    final hasPayloadFormat = tags.any((t) => t.tag == '00' && t.value == '01');
    final hasCoreMerchantInfo = tags.any(
      (t) => t.tag == '59' || t.tag == '58' || t.tag == '63',
    );
    if (!hasPayloadFormat || !hasCoreMerchantInfo) {
      return null;
    }

    String? merchantName;
    String? merchantCity;
    String? nmid;

    for (final entry in tags) {
      switch (entry.tag) {
        case '59':
          if (entry.value.trim().isNotEmpty) {
            merchantName = entry.value.trim();
          }
        case '60':
          if (entry.value.trim().isNotEmpty) {
            merchantCity = entry.value.trim();
          }
        case '51':
          // Indonesian National Merchant ID frequently appears inside Tag 51 subtag 02
          final subTags = _parseTlvStream(entry.value);
          if (subTags != null) {
            for (final sub in subTags) {
              if ((sub.tag == '02' || sub.tag == '01') &&
                  sub.value.trim().isNotEmpty) {
                nmid ??= sub.value.trim();
              }
            }
          }
        default:
          final tagNum = int.tryParse(entry.tag);
          if (tagNum != null && tagNum >= 26 && tagNum <= 45) {
            final subTags = _parseTlvStream(entry.value);
            if (subTags != null) {
              for (final sub in subTags) {
                if ((sub.tag == '02' || sub.tag == '01') &&
                    sub.value.trim().startsWith('ID')) {
                  nmid ??= sub.value.trim();
                }
              }
              nmid ??= subTags
                  .where((s) => s.tag == '01' && s.value.trim().isNotEmpty)
                  .map((s) => s.value.trim())
                  .firstOrNull;
            }
          }
      }
    }

    return ParsedEmvcoQris(
      tags: tags,
      merchantName: merchantName,
      merchantCity: merchantCity,
      nmid: nmid,
    );
  }

  /// Converts a static EMVCo QRIS string into a dynamic checkout payload with
  /// [amount] (`tag 54`) and freshly computed `CRC-16/CCITT` (`tag 63`).
  String buildDynamicEmvcoPayload(
    String rawStaticPayload, {
    required int amount,
  }) {
    final parsed = tryParseEmvcoQris(rawStaticPayload);
    if (parsed == null) {
      return rawStaticPayload.trim();
    }

    final safeAmount = amount < 0 ? 0 : amount;
    final filtered = parsed.tags
        .where((t) => t.tag != '63' && t.tag != '54')
        .toList(growable: true);

    // Update Tag 01 (Point of Initiation Method): '12' for dynamic amount, '11' for static
    final initiationIndex = filtered.indexWhere((t) => t.tag == '01');
    final targetInitiation = safeAmount > 0 ? '12' : '11';
    if (initiationIndex >= 0) {
      filtered[initiationIndex] = EmvTlvTag(tag: '01', value: targetInitiation);
    } else {
      filtered.insert(1, EmvTlvTag(tag: '01', value: targetInitiation));
    }

    // Insert Tag 54 (Transaction Amount) before Tag 58 when > 0
    if (safeAmount > 0) {
      final insertIdx = filtered.indexWhere((t) {
        final numVal = int.tryParse(t.tag) ?? 99;
        return numVal > 54;
      });
      final amountTag = EmvTlvTag(tag: '54', value: '$safeAmount');
      if (insertIdx >= 0) {
        filtered.insert(insertIdx, amountTag);
      } else {
        filtered.add(amountTag);
      }
    }

    final bodyWithoutCrc = '${filtered.map((t) => t.encode()).join()}6304';
    return '$bodyWithoutCrc${computeCrc16Ccitt(bodyWithoutCrc)}';
  }

  /// Resolves the live QR string to display during checkout (or `null` when
  /// [config] uses an image-only fallback).
  String? resolveCheckoutQrData(
    QrisConfig config, {
    required int amount,
    required String reference,
  }) {
    return switch (config.mode) {
      QrisSourceMode.defaultGenerated => buildDefaultQrisPayload(
        amount: amount,
        nmid: config.resolvedNmid,
        reference: reference,
        merchantName: config.resolvedMerchantName,
        city: config.merchantCity ?? 'BANDUNG',
      ),
      QrisSourceMode.emvcoDynamic =>
        config.rawPayload == null || config.rawPayload!.trim().isEmpty
            ? buildDefaultQrisPayload(
                amount: amount,
                nmid: config.resolvedNmid,
                reference: reference,
              )
            : config.embedOrderAmount
            ? buildDynamicEmvcoPayload(config.rawPayload!, amount: amount)
            : config.rawPayload!.trim(),
      QrisSourceMode.customStatic => config.rawPayload?.trim(),
      QrisSourceMode.uploadedImage => null,
    };
  }

  /// Decodes raw QR text entered or pasted by the user into a [QrisConfig].
  QrisDigitizeResult digitizeRawText(
    String rawText, {
    String? sourceFileName,
    DateTime? timestamp,
  }) {
    final cleaned = rawText.trim();
    if (cleaned.isEmpty) {
      throw ArgumentError.value(rawText, 'rawText', 'Kode QRIS tidak boleh kosong.');
    }
    final now = timestamp ?? DateTime.now();
    final parsed = tryParseEmvcoQris(cleaned);
    if (parsed != null) {
      return QrisDigitizeResult(
        config: QrisConfig(
          mode: QrisSourceMode.emvcoDynamic,
          rawPayload: cleaned,
          merchantName: parsed.merchantName ?? 'TelU Carwash POS',
          merchantCity: parsed.merchantCity,
          nmid: parsed.nmid,
          embedOrderAmount: true,
          sourceFileName: sourceFileName,
          updatedAt: now,
        ),
        decodedFromQr: true,
        statusMessage:
            'QRIS EMVCo terdeteksi (${parsed.merchantName ?? 'Merchant'}). Nominal transaksi akan disematkan otomatis.',
      );
    }

    return QrisDigitizeResult(
      config: QrisConfig(
        mode: QrisSourceMode.customStatic,
        rawPayload: cleaned,
        merchantName: 'QRIS Digital Outlet',
        embedOrderAmount: false,
        sourceFileName: sourceFileName,
        updatedAt: now,
      ),
      decodedFromQr: true,
      statusMessage:
          'Kode QR berhasil didigitalkan sebagai QR vektor statis.',
    );
  }

  /// Decodes an uploaded/captured image into a digital [QrisConfig].
  ///
  /// Uses multiple ZXing binarizer & crop passes; if the image contains a valid
  /// QR code, converts it into crisp vector QRIS (dynamic if EMVCo). Otherwise,
  /// stores a compressed digital image fallback for display during checkout.
  QrisDigitizeResult digitizeImageBytes(
    Uint8List imageBytes, {
    String? fileName,
    DateTime? timestamp,
  }) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw ArgumentError('Format gambar tidak valid atau rusak.');
    }

    final now = timestamp ?? DateTime.now();
    final decodedText = _decodeQrFromImage(decoded);
    final compressedFallback = _compressFallbackImage(decoded);
    final encodedFallback = QrisConfig.encodeFallbackImageBytes(
      compressedFallback,
    );

    if (decodedText != null && decodedText.trim().isNotEmpty) {
      final parsed = tryParseEmvcoQris(decodedText);
      if (parsed != null) {
        return QrisDigitizeResult(
          config: QrisConfig(
            mode: QrisSourceMode.emvcoDynamic,
            rawPayload: decodedText.trim(),
            merchantName: parsed.merchantName ?? 'TelU Carwash POS',
            merchantCity: parsed.merchantCity,
            nmid: parsed.nmid,
            embedOrderAmount: true,
            fallbackImageBase64: encodedFallback,
            sourceFileName: fileName,
            updatedAt: now,
          ),
          decodedFromQr: true,
          statusMessage:
              'QRIS berhasil dipindai & didigitalkan (${parsed.merchantName ?? 'Merchant'}). Nominal tagihan kini terisi otomatis!',
        );
      }

      return QrisDigitizeResult(
        config: QrisConfig(
          mode: QrisSourceMode.customStatic,
          rawPayload: decodedText.trim(),
          merchantName: 'QR Digital Outlet',
          embedOrderAmount: false,
          fallbackImageBase64: encodedFallback,
          sourceFileName: fileName,
          updatedAt: now,
        ),
        decodedFromQr: true,
        statusMessage:
            'QR berhasil dibaca dari gambar dan dirender ulang secara digital.',
      );
    }

    return QrisDigitizeResult(
      config: QrisConfig(
        mode: QrisSourceMode.uploadedImage,
        merchantName: 'TelU Carwash POS',
        embedOrderAmount: false,
        fallbackImageBase64: encodedFallback,
        sourceFileName: fileName,
        updatedAt: now,
      ),
      decodedFromQr: false,
      statusMessage:
          'Gambar QR disimpan sebagai tampilan digital. Tip: foto lebih dekat agar nominal otomatis aktif.',
    );
  }

  String? _decodeQrFromImage(img.Image original) {
    final working = _limitMaxDimension(original, maxDimension: 960);
    final attempts = <img.Image>[working];

    // Add center square crop for tall camera photos containing borders/text around sticker
    final minSide = working.width < working.height
        ? working.width
        : working.height;
    if ((working.width - working.height).abs() > minSide * 0.18) {
      final cropSide = (minSide * 0.84).round();
      final x = ((working.width - cropSide) / 2).round();
      final y = ((working.height - cropSide) / 2).round();
      attempts.add(
        img.copyCrop(working, x: x, y: y, width: cropSide, height: cropSide),
      );
    }

    final reader = QRCodeReader();
    final hints = DecodeHints()..put(DecodeHintType.tryHarder);

    for (final candidate in attempts) {
      final source = _toArgbLuminanceSource(candidate);
      final strategies = <LuminanceSource>[
        source,
        InvertedLuminanceSource(source),
      ];
      for (final src in strategies) {
        for (final binarizer in [
          HybridBinarizer(src),
          GlobalHistogramBinarizer(src),
        ]) {
          try {
            final result = reader.decode(BinaryBitmap(binarizer), hints: hints);
            if (result.text.trim().isNotEmpty) {
              return result.text;
            }
          } catch (_) {
            // Continue trying alternate binarization/crop strategies
          }
        }
      }
    }
    return null;
  }

  img.Image _limitMaxDimension(
    img.Image input, {
    required int maxDimension,
  }) {
    if (input.width <= maxDimension && input.height <= maxDimension) {
      return input;
    }
    if (input.width >= input.height) {
      return img.copyResize(input, width: maxDimension);
    }
    return img.copyResize(input, height: maxDimension);
  }

  RGBLuminanceSource _toArgbLuminanceSource(img.Image image) {
    final rgba = image.convert(format: img.Format.uint8, numChannels: 4);
    final width = rgba.width;
    final height = rgba.height;
    final pixels = Int32List(width * height);
    var i = 0;
    for (final pixel in rgba) {
      // Composite transparent regions onto white so PNG QRs never decode as black
      final alpha = pixel.aNormalized;
      final r = (pixel.r * alpha + 255.0 * (1.0 - alpha)).round().clamp(0, 255);
      final g = (pixel.g * alpha + 255.0 * (1.0 - alpha)).round().clamp(0, 255);
      final b = (pixel.b * alpha + 255.0 * (1.0 - alpha)).round().clamp(0, 255);
      pixels[i++] = (0xFF << 24) | (r << 16) | (g << 8) | b;
    }
    return RGBLuminanceSource(width, height, pixels);
  }

  Uint8List _compressFallbackImage(img.Image decoded) {
    final resized = _limitMaxDimension(decoded, maxDimension: 420);
    final rgba = resized.convert(format: img.Format.uint8, numChannels: 4);
    // Flatten transparency onto white before encoding JPEG
    final flattened = img.Image(
      width: rgba.width,
      height: rgba.height,
    );
    img.fill(flattened, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(flattened, rgba);
    return Uint8List.fromList(img.encodeJpg(flattened, quality: 82));
  }

  List<EmvTlvTag>? _parseTlvStream(String payload) {
    final tags = <EmvTlvTag>[];
    var cursor = 0;
    while (cursor < payload.length) {
      if (cursor + 4 > payload.length) {
        return null;
      }
      final tag = payload.substring(cursor, cursor + 2);
      final lenStr = payload.substring(cursor + 2, cursor + 4);
      final length = int.tryParse(lenStr);
      if (length == null || length < 0 || cursor + 4 + length > payload.length) {
        return null;
      }
      final value = payload.substring(cursor + 4, cursor + 4 + length);
      tags.add(EmvTlvTag(tag: tag, value: value));
      cursor += 4 + length;
    }
    return tags;
  }
}
