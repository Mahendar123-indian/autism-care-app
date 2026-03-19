import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class ScannerService {
  ScannerService._();
  static final ScannerService instance = ScannerService._();

  final ImagePicker _picker = ImagePicker();

  // ── Pick from camera ──────────────────────────────────────────────────────
  Future<File?> pickFromCamera() async {
    try {
      final picked = await _picker.pickImage(
        source:       ImageSource.camera,
        imageQuality: 80,
        maxWidth:     1200,
        maxHeight:    1200,
      );
      if (picked == null) return null;
      return await _saveToAppDir(File(picked.path), 'med_photo');
    } catch (e) {
      debugPrint('[ScannerService] Camera error: $e');
      return null;
    }
  }

  // ── Pick from gallery ─────────────────────────────────────────────────────
  Future<File?> pickFromGallery() async {
    try {
      final picked = await _picker.pickImage(
        source:       ImageSource.gallery,
        imageQuality: 80,
        maxWidth:     1200,
        maxHeight:    1200,
      );
      if (picked == null) return null;
      return await _saveToAppDir(File(picked.path), 'med_photo');
    } catch (e) {
      debugPrint('[ScannerService] Gallery error: $e');
      return null;
    }
  }

  // ── Pick prescription image ───────────────────────────────────────────────
  Future<File?> pickPrescriptionImage({ImageSource source = ImageSource.camera}) async {
    try {
      final picked = await _picker.pickImage(
        source:       source,
        imageQuality: 90,
        maxWidth:     2000,
        maxHeight:    2000,
      );
      if (picked == null) return null;
      return await _saveToAppDir(File(picked.path), 'prescription');
    } catch (e) {
      debugPrint('[ScannerService] Prescription pick error: $e');
      return null;
    }
  }

  // ── Save image to app documents directory ─────────────────────────────────
  Future<File> _saveToAppDir(File source, String prefix) async {
    try {
      final appDir   = await getApplicationDocumentsDirectory();
      final fileName = '${prefix}_${DateTime.now().millisecondsSinceEpoch}${path.extension(source.path)}';
      final destPath = path.join(appDir.path, 'medications', fileName);

      // Create directory if needed
      final dir = Directory(path.join(appDir.path, 'medications'));
      if (!await dir.exists()) await dir.create(recursive: true);

      return await source.copy(destPath);
    } catch (e) {
      debugPrint('[ScannerService] Save error: $e');
      return source;
    }
  }

  // ── Delete saved image ────────────────────────────────────────────────────
  Future<void> deleteImage(String imagePath) async {
    try {
      final file = File(imagePath);
      if (await file.exists()) await file.delete();
    } catch (e) {
      debugPrint('[ScannerService] Delete error: $e');
    }
  }

  // ── Get all saved medication photos ──────────────────────────────────────
  Future<List<File>> getAllSavedPhotos() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final medDir = Directory(path.join(appDir.path, 'medications'));
      if (!await medDir.exists()) return [];
      return medDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('med_photo'))
          .toList();
    } catch (e) {
      return [];
    }
  }

  // ── Check if image file exists ────────────────────────────────────────────
  Future<bool> imageExists(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) return false;
    return File(imagePath).exists();
  }

  // ── Get image file safely ─────────────────────────────────────────────────
  Future<File?> getImageFile(String? imagePath) async {
    if (imagePath == null || imagePath.isEmpty) return null;
    final file = File(imagePath);
    if (await file.exists()) return file;
    return null;
  }

  // ── Save barcode to prefs ─────────────────────────────────────────────────
  Future<void> saveScanHistory(String medicationName, String? barcode) async {
    try {
      final prefs   = await SharedPreferences.getInstance();
      final history = prefs.getStringList('scan_history') ?? [];
      final entry   = '$medicationName|${barcode ?? ''}|${DateTime.now().toIso8601String()}';
      history.insert(0, entry);
      // Keep last 20 scans
      if (history.length > 20) history.removeLast();
      await prefs.setStringList('scan_history', history);
    } catch (_) {}
  }

  // ── Get scan history ──────────────────────────────────────────────────────
  Future<List<Map<String, String>>> getScanHistory() async {
    try {
      final prefs   = await SharedPreferences.getInstance();
      final history = prefs.getStringList('scan_history') ?? [];
      return history.map((e) {
        final parts = e.split('|');
        return {
          'name':    parts.isNotEmpty ? parts[0] : '',
          'barcode': parts.length > 1 ? parts[1] : '',
          'date':    parts.length > 2 ? parts[2] : '',
        };
      }).toList();
    } catch (_) {
      return [];
    }
  }

  // ── Clear scan history ────────────────────────────────────────────────────
  Future<void> clearScanHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('scan_history');
  }

  // ── Parse medication name from common patterns ────────────────────────────
  /// Tries to extract medication name from scanned text
  String? extractMedNameFromText(String rawText) {
    if (rawText.isEmpty) return null;

    // Remove common noise words
    final noise   = ['tab', 'cap', 'syrup', 'drops', 'mg', 'ml', 'iu', 'mcg', 'each', 'strip'];
    var   cleaned = rawText.trim().toLowerCase();

    for (final n in noise) {
      cleaned = cleaned.replaceAll(RegExp('\\b$n\\b'), '').trim();
    }

    // Capitalize first letter of each word
    return cleaned
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ')
        .trim();
  }

  // ── Common medication suggestions based on partial name ──────────────────
  List<String> suggestMedications(String query) {
    const commonMeds = [
      'Vitamin D3',
      'Vitamin B6',
      'Vitamin B12',
      'Vitamin C',
      'Vitamin E',
      'Vitamin A',
      'Omega-3 Fish Oil',
      'Magnesium Glycinate',
      'Zinc Sulphate',
      'Calcium Carbonate',
      'Iron Supplement',
      'Probiotics',
      'Melatonin',
      'Folic Acid',
      'Biotin',
      'Selenium',
      'Copper',
      'Chromium',
      'Riboflavin B2',
      'Thiamine B1',
      'L-Carnitine',
      'CoQ10',
      'Glutathione',
      'NAC N-Acetyl Cysteine',
    ];

    if (query.isEmpty) return commonMeds.take(8).toList();
    final lower = query.toLowerCase();
    return commonMeds.where((m) => m.toLowerCase().contains(lower)).toList();
  }
}