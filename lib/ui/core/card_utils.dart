import 'package:flutter/material.dart';
import 'package:barcode_widget/barcode_widget.dart';

Barcode getBarcodeType(String? type) {
  switch (type?.toUpperCase()) {
    case 'EAN_13':
      return Barcode.ean13();
    case 'EAN_8':
      return Barcode.ean8();
    case 'CODE_128':
      return Barcode.code128();
    case 'CODE_39':
      return Barcode.code39();
    case 'UPC_A':
      return Barcode.upcA();
    case 'UPC_E':
      return Barcode.upcE();
    case 'PDF_417':
      return Barcode.pdf417();
    case 'DATA_MATRIX':
      return Barcode.dataMatrix();
    case 'AZTEC':
      return Barcode.aztec();
    case 'CODABAR':
      return Barcode.codabar();
    case 'ITF':
      return Barcode.itf();
    case 'QR_CODE':
    default:
      return Barcode.qrCode();
  }
}

bool is2DBarcode(String? type) {
  if (type == null) return true;
  switch (type.toUpperCase()) {
    case 'QR_CODE':
    case 'DATA_MATRIX':
    case 'AZTEC':
    case 'PDF_417':
      return true;
    default:
      return false;
  }
}

String formatCardDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

Color getContrastColor(int argbColor) {
  return Color(argbColor).computeLuminance() > 0.5 ? Colors.black : Colors.white;
}
