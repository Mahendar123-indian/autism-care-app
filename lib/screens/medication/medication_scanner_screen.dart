import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../constants/app_constants.dart';
import '../../models/medication_model.dart';
import '../../providers/medication_provider.dart';

class MedicationScannerScreen extends StatefulWidget {
  const MedicationScannerScreen({super.key});
  @override
  State<MedicationScannerScreen> createState() => _MedicationScannerScreenState();
}

class _MedicationScannerScreenState extends State<MedicationScannerScreen> {
  final _nameCtrl = TextEditingController();
  File?    _image;
  bool     _isScanning     = false;
  bool     _isIdentifying  = false;
  Map<String, dynamic>? _identified;

  @override
  void dispose() { _nameCtrl.dispose(); super.dispose(); }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source, imageQuality: 80);
      if (picked != null) {
        setState(() { _image = File(picked.path); _identified = null; });
      }
    } catch (e) {
      _showError('Camera not available on this device');
    }
  }

  Future<void> _identifyByName() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() { _isIdentifying = true; _identified = null; });
    final result = await context.read<MedicationProvider>().identifyMedication(_nameCtrl.text.trim());
    setState(() { _identified = result; _isIdentifying = false; });
  }

  void _showError(String msg) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));

  Future<void> _addIdentifiedMed() async {
    if (_identified == null || _identified!['isRecognized'] == false) return;
    final d = _identified!;
    final commonDosages = d['commonDosages'] as List? ?? [];
    final dosage = commonDosages.isNotEmpty ? commonDosages.first.toString() : '1 unit';
    final typeStr = d['type'] as String? ?? 'tablet';
    final med = MedicationModel(
      name:               d['name']    ?? _nameCtrl.text,
      dosage:             dosage,
      frequency:          'daily',
      times:              ['08:00'],
      type:               typeStr,
      emoji:              d['emoji']   ?? '💊',
      isActive:           true,
      notes:              d['usedFor'] ?? '',
      isAISuggested:      true,
      aiReason:           d['autismBenefit'],
      category:           d['category'],
      foodSources:        List<String>.from(d['foodSources'] ?? []),
      naturalAlternative: d['naturalAlternative'],
      sideEffects:        d['sideEffects'],
      photoUrl:           _image?.path,
      startDate:          DateTime.now(),
      takenAt:            [],
    );
    await context.read<MedicationProvider>().addMedication(med);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('✅ ${med.name} added to your medications!'),
        backgroundColor: AppColors.success, behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF673AB7),
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('Medication Scanner', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF4A148C), Color(0xFF7B1FA2)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Row(children: [
              Text('📸', style: TextStyle(fontSize: 36)),
              SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Scan & Identify', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16, fontFamily: 'Nunito')),
                Text('Take a photo or type medication name to auto-identify', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ])),
            ]),
          ),
          const SizedBox(height: 20),

          // Camera section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: AppColors.cardShadow),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('📷 Photo (Optional)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Nunito')),
              const SizedBox(height: 12),
              if (_image != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(_image!, width: double.infinity, height: 180, fit: BoxFit.cover),
                ),
                const SizedBox(height: 10),
              ] else
                Container(
                  height: 120, width: double.infinity,
                  decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid)),
                  child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.add_a_photo_outlined, size: 36, color: AppColors.textSecondary),
                    SizedBox(height: 8),
                    Text('Add photo of medication', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  ]),
                ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_rounded, size: 18, color: Color(0xFF673AB7)),
                  label: const Text('Camera', style: TextStyle(color: Color(0xFF673AB7), fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF673AB7)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                )),
                const SizedBox(width: 10),
                Expanded(child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded, size: 18, color: Color(0xFF673AB7)),
                  label: const Text('Gallery', style: TextStyle(color: Color(0xFF673AB7), fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF673AB7)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                )),
              ]),
            ]),
          ),
          const SizedBox(height: 16),

          // Name input + AI identify
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: AppColors.cardShadow),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('🔍 Identify by Name', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Nunito')),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  hintText: 'Type medication name (e.g. Vitamin D3)',
                  prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF673AB7)),
                  filled: true, fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
                  focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: Color(0xFF673AB7), width: 2)),
                ),
                onSubmitted: (_) => _identifyByName(),
              ),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: ElevatedButton.icon(
                onPressed: _isIdentifying ? null : _identifyByName,
                icon: _isIdentifying
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
                label: Text(_isIdentifying ? 'Identifying...' : 'AI Identify Medication',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF673AB7),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              )),
            ]),
          ),

          // Identified result
          if (_identified != null) ...[
            const SizedBox(height: 16),
            _buildIdentifiedResult(_identified!).animate().fadeIn().slideY(begin: 0.1),
          ],
          const SizedBox(height: 80),
        ]),
      ),
    );
  }

  Widget _buildIdentifiedResult(Map<String, dynamic> d) {
    final recognized = d['isRecognized'] as bool? ?? false;
    if (!recognized) return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.error.withOpacity(0.05), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.error.withOpacity(0.3))),
      child: const Row(children: [
        Text('❌', style: TextStyle(fontSize: 22)),
        SizedBox(width: 10),
        Expanded(child: Text('Medication not recognized. Try a different name or check spelling.', style: TextStyle(color: AppColors.error))),
      ]),
    );

    final commonDosages = d['commonDosages'] as List? ?? [];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF673AB7).withOpacity(0.2)), boxShadow: AppColors.cardShadow),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(d['emoji'] ?? '💊', style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.textPrimary, fontFamily: 'Nunito')),
            if (d['genericName'] != null) Text(d['genericName'], style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            if (d['category'] != null)
              Container(margin: const EdgeInsets.only(top: 4), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0xFF673AB7).withOpacity(0.08), borderRadius: BorderRadius.circular(6)),
                  child: Text((d['category'] as String).toUpperCase(), style: const TextStyle(fontSize: 10, color: Color(0xFF673AB7), fontWeight: FontWeight.w700))),
          ])),
        ]),
        const Divider(height: 20),
        if (d['usedFor'] != null) _resultRow('🎯 Used For', d['usedFor']),
        if (d['autismBenefit'] != null) _resultRow('🧠 Autism Benefit', d['autismBenefit']),
        if (d['foodSources'] != null) _resultRow('🥗 Food Sources', (d['foodSources'] as List).join(', ')),
        if (d['naturalAlternative'] != null) _resultRow('🌿 Natural Alt', d['naturalAlternative']),
        if (d['sideEffects'] != null) _resultRow('⚠️ Side Effects', d['sideEffects']),
        if (d['storageInstructions'] != null) _resultRow('🏠 Storage', d['storageInstructions']),
        if (commonDosages.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text('Common Dosages:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: commonDosages.map((dosage) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xFF673AB7).withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
            child: Text(dosage.toString(), style: const TextStyle(fontSize: 12, color: Color(0xFF673AB7), fontWeight: FontWeight.w600)),
          )).toList()),
        ],
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, child: ElevatedButton.icon(
          onPressed: _addIdentifiedMed,
          icon: const Icon(Icons.add_rounded, color: Colors.white),
          label: const Text('Add to My Medications', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF673AB7),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.symmetric(vertical: 14)),
        )),
      ]),
    );
  }

  Widget _resultRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 120, child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
      Expanded(child: Text(value, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))),
    ]),
  );
}
