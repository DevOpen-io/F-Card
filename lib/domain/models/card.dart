class LoyaltyCard {
  final int? id;
  final String store;
  final String note;
  final DateTime? validFrom;
  final DateTime? expiry;
  final String balance;
  final String? balanceType;
  final int headerColor; // ARGB integer
  final String cardId; // Main barcode/card number
  final String? barcodeId; // Secondary barcode/card id
  final String? barcodeType; // e.g. QR_CODE, EAN_13
  final bool starStatus; // Favorite status
  final DateTime? lastUsed;
  final int zoomLevel; // Default brightness/zoom percentage (e.g. 100)
  final bool archiveStatus;
  final String? frontImagePath; // Path to custom front photo
  final String? backImagePath;  // Path to custom back photo

  const LoyaltyCard({
    this.id,
    required this.store,
    required this.note,
    this.validFrom,
    this.expiry,
    this.balance = '0',
    this.balanceType,
    this.headerColor = 0xFF4A90E2, // Default blue color
    required this.cardId,
    this.barcodeId,
    this.barcodeType = 'QR_CODE',
    this.starStatus = false,
    this.lastUsed,
    this.zoomLevel = 100,
    this.archiveStatus = false,
    this.frontImagePath,
    this.backImagePath,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'store': store,
      'note': note,
      'valid_from': validFrom?.millisecondsSinceEpoch,
      'expiry': expiry?.millisecondsSinceEpoch,
      'balance': balance,
      'balance_type': balanceType,
      'header_color': headerColor,
      'card_id': cardId,
      'barcode_id': barcodeId,
      'barcode_type': barcodeType,
      'star_status': starStatus ? 1 : 0,
      'last_used': lastUsed?.millisecondsSinceEpoch,
      'zoom_level': zoomLevel,
      'archive_status': archiveStatus ? 1 : 0,
      'front_image_path': frontImagePath,
      'back_image_path': backImagePath,
    };
  }

  factory LoyaltyCard.fromMap(Map<String, dynamic> map) {
    return LoyaltyCard(
      id: map['id'] as int?,
      store: map['store'] as String? ?? '',
      note: map['note'] as String? ?? '',
      validFrom: map['valid_from'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['valid_from'] as int)
          : null,
      expiry: map['expiry'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['expiry'] as int)
          : null,
      balance: map['balance'] as String? ?? '0',
      balanceType: map['balance_type'] as String?,
      headerColor: map['header_color'] as int? ?? 0xFF4A90E2,
      cardId: map['card_id'] as String? ?? '',
      barcodeId: map['barcode_id'] as String?,
      barcodeType: map['barcode_type'] as String? ?? 'QR_CODE',
      starStatus: (map['star_status'] as int? ?? 0) == 1,
      lastUsed: map['last_used'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['last_used'] as int)
          : null,
      zoomLevel: map['zoom_level'] as int? ?? 100,
      archiveStatus: (map['archive_status'] as int? ?? 0) == 1,
      frontImagePath: map['front_image_path'] as String?,
      backImagePath: map['back_image_path'] as String?,
    );
  }

  LoyaltyCard copyWith({
    int? id,
    String? store,
    String? note,
    DateTime? validFrom,
    DateTime? expiry,
    String? balance,
    String? balanceType,
    int? headerColor,
    String? cardId,
    String? barcodeId,
    String? barcodeType,
    bool? starStatus,
    DateTime? lastUsed,
    int? zoomLevel,
    bool? archiveStatus,
    String? frontImagePath,
    String? backImagePath,
  }) {
    return LoyaltyCard(
      id: id ?? this.id,
      store: store ?? this.store,
      note: note ?? this.note,
      validFrom: validFrom ?? this.validFrom,
      expiry: expiry ?? this.expiry,
      balance: balance ?? this.balance,
      balanceType: balanceType ?? this.balanceType,
      headerColor: headerColor ?? this.headerColor,
      cardId: cardId ?? this.cardId,
      barcodeId: barcodeId ?? this.barcodeId,
      barcodeType: barcodeType ?? this.barcodeType,
      starStatus: starStatus ?? this.starStatus,
      lastUsed: lastUsed ?? this.lastUsed,
      zoomLevel: zoomLevel ?? this.zoomLevel,
      archiveStatus: archiveStatus ?? this.archiveStatus,
      frontImagePath: frontImagePath ?? this.frontImagePath,
      backImagePath: backImagePath ?? this.backImagePath,
    );
  }
}
