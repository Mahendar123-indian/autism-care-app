class PrescriptionModel {
  final String?   id;
  final String    medicationId;
  final String    childId;
  final String?   prescriptionUrl;   // local file path or cloud URL
  final String?   doctorName;
  final String?   hospitalName;
  final DateTime? prescribedDate;
  final DateTime? expiryDate;
  final String?   notes;
  final DateTime  createdAt;

  PrescriptionModel({
    this.id,
    required this.medicationId,
    required this.childId,
    this.prescriptionUrl,
    this.doctorName,
    this.hospitalName,
    this.prescribedDate,
    this.expiryDate,
    this.notes,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isExpired {
    if (expiryDate == null) return false;
    return DateTime.now().isAfter(expiryDate!);
  }

  bool get hasImage => prescriptionUrl != null && prescriptionUrl!.isNotEmpty;

  String get doctorDisplay => doctorName ?? 'Unknown Doctor';

  String get prescribedDateDisplay {
    if (prescribedDate == null) return 'Date not set';
    return '${prescribedDate!.day}/${prescribedDate!.month}/${prescribedDate!.year}';
  }

  factory PrescriptionModel.fromJson(Map<String, dynamic> json) =>
      PrescriptionModel(
        id:              json['_id']             ?? json['id'],
        medicationId:    json['medicationId']    ?? '',
        childId:         json['childId']         ?? '',
        prescriptionUrl: json['prescriptionUrl'],
        doctorName:      json['doctorName'],
        hospitalName:    json['hospitalName'],
        prescribedDate:  json['prescribedDate'] != null
            ? DateTime.tryParse(json['prescribedDate']) : null,
        expiryDate:      json['expiryDate']     != null
            ? DateTime.tryParse(json['expiryDate'])     : null,
        notes:           json['notes'],
        createdAt:       json['createdAt']       != null
            ? DateTime.tryParse(json['createdAt']) ?? DateTime.now()
            : DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
    if (id != null) '_id': id,
    'medicationId':   medicationId,
    'childId':        childId,
    if (prescriptionUrl != null) 'prescriptionUrl': prescriptionUrl,
    if (doctorName      != null) 'doctorName':      doctorName,
    if (hospitalName    != null) 'hospitalName':    hospitalName,
    if (prescribedDate  != null) 'prescribedDate':  prescribedDate!.toIso8601String(),
    if (expiryDate      != null) 'expiryDate':      expiryDate!.toIso8601String(),
    if (notes           != null) 'notes':           notes,
    'createdAt': createdAt.toIso8601String(),
  };

  PrescriptionModel copyWith({
    String?   id,
    String?   medicationId,
    String?   childId,
    String?   prescriptionUrl,
    String?   doctorName,
    String?   hospitalName,
    DateTime? prescribedDate,
    DateTime? expiryDate,
    String?   notes,
    DateTime? createdAt,
  }) =>
      PrescriptionModel(
        id:             id              ?? this.id,
        medicationId:   medicationId    ?? this.medicationId,
        childId:        childId         ?? this.childId,
        prescriptionUrl: prescriptionUrl ?? this.prescriptionUrl,
        doctorName:     doctorName      ?? this.doctorName,
        hospitalName:   hospitalName    ?? this.hospitalName,
        prescribedDate: prescribedDate  ?? this.prescribedDate,
        expiryDate:     expiryDate      ?? this.expiryDate,
        notes:          notes           ?? this.notes,
        createdAt:      createdAt       ?? this.createdAt,
      );
}