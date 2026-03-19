import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../constants/app_constants.dart';
import '../../providers/medication_provider.dart';

class PrescriptionUploadScreen extends StatefulWidget {
  final int medicationIndex;
  const PrescriptionUploadScreen({super.key, required this.medicationIndex});
  @override
  State<PrescriptionUploadScreen> createState() => _PrescriptionUploadScreenState();
}

class _PrescriptionUploadScreenState extends State<PrescriptionUploadScreen> {
  File?    _prescriptionImage;
  final _doctorCtrl = TextEditingController();
  DateTime? _prescribedDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<MedicationProvider>();
    if (widget.medicationIndex < provider.medications.length) {
      final med = provider.medications[widget.medicationIndex];
      _doctorCtrl.text = med.doctorName ?? '';
      _prescribedDate  = med.prescribedDate;
    }
  }

  @override
  void dispose() { _doctorCtrl.dispose(); super.dispose(); }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source, imageQuality: 80);
      if (picked != null) setState(() => _prescriptionImage = File(picked.path));
    } catch (e) {
      _showSnack('Could not open ${source == ImageSource.camera ? 'camera' : 'gallery'}', AppColors.error);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _prescribedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(colorScheme: const ColorScheme.light(primary: Color(0xFFE91E63), onPrimary: Colors.white)),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _prescribedDate = picked);
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    await context.read<MedicationProvider>().updatePrescription(
      widget.medicationIndex,
      prescriptionUrl: _prescriptionImage?.path,
      doctorName:      _doctorCtrl.text.trim().isNotEmpty ? _doctorCtrl.text.trim() : null,
      prescribedDate:  _prescribedDate,
    );
    setState(() => _isSaving = false);
    if (mounted) {
      _showSnack('✅ Prescription saved!', AppColors.success);
      Navigator.pop(context);
    }
  }

  void _showSnack(String msg, Color color) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color, behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFFE91E63),
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('Prescription', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontFamily: 'Nunito')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFAD1457), Color(0xFFE91E63)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Row(children: [
              Text('🏥', style: TextStyle(fontSize: 36)),
              SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text("Doctor's Prescription", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16, fontFamily: 'Nunito')),
                Text('Upload and store prescription securely', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ])),
            ]),
          ),
          const SizedBox(height: 20),

          // Prescription image
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: AppColors.cardShadow),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('📄 Prescription Image', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Nunito')),
              const SizedBox(height: 12),
              if (_prescriptionImage != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(_prescriptionImage!, width: double.infinity, height: 200, fit: BoxFit.cover),
                ).animate().fadeIn(),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () => setState(() => _prescriptionImage = null),
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                  label: const Text('Remove', style: TextStyle(color: AppColors.error)),
                ),
              ] else
                Container(
                  height: 120, width: double.infinity,
                  decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
                  child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.upload_file_rounded, size: 36, color: AppColors.textSecondary),
                    SizedBox(height: 8),
                    Text('Tap to upload prescription', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  ]),
                ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_rounded, size: 16, color: Color(0xFFE91E63)),
                  label: const Text('Camera', style: TextStyle(color: Color(0xFFE91E63), fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFE91E63)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                )),
                const SizedBox(width: 10),
                Expanded(child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded, size: 16, color: Color(0xFFE91E63)),
                  label: const Text('Gallery', style: TextStyle(color: Color(0xFFE91E63), fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFE91E63)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                )),
              ]),
            ]),
          ),
          const SizedBox(height: 16),

          // Doctor details
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: AppColors.cardShadow),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('👨‍⚕️ Doctor Details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Nunito')),
              const SizedBox(height: 12),
              TextField(
                controller: _doctorCtrl,
                decoration: InputDecoration(
                  hintText: "Doctor's name",
                  prefixIcon: const Icon(Icons.person_outline_rounded, color: Color(0xFFE91E63)),
                  filled: true, fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
                  focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: Color(0xFFE91E63), width: 2)),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(children: [
                    const Icon(Icons.calendar_today_rounded, color: Color(0xFFE91E63), size: 20),
                    const SizedBox(width: 10),
                    Text(
                      _prescribedDate != null ? '${_prescribedDate!.day}/${_prescribedDate!.month}/${_prescribedDate!.year}' : 'Select prescription date',
                      style: TextStyle(color: _prescribedDate != null ? AppColors.textPrimary : AppColors.textSecondary, fontSize: 14),
                    ),
                    const Spacer(),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                  ]),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 24),

          SizedBox(width: double.infinity, child: ElevatedButton.icon(
            onPressed: _isSaving ? null : _save,
            icon: _isSaving
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.save_rounded, color: Colors.white),
            label: Text(_isSaving ? 'Saving...' : 'Save Prescription', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE91E63),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.symmetric(vertical: 16), elevation: 0,
            ),
          )),
          const SizedBox(height: 80),
        ]),
      ),
    );
  }
}
