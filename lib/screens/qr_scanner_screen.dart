import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/api_service.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  MobileScannerController cameraController = MobileScannerController();
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            color: Colors.white,
            icon: ValueListenableBuilder(
              valueListenable: cameraController.torchState,
              builder: (context, state, child) {
                switch (state) {
                  case TorchState.off:
                    return const Icon(Icons.flash_off, color: Colors.grey);
                  case TorchState.on:
                    return const Icon(Icons.flash_on, color: Colors.yellow);
                }
              },
            ),
            iconSize: 32.0,
            onPressed: () => cameraController.toggleTorch(),
          ),
          IconButton(
            color: Colors.white,
            icon: ValueListenableBuilder(
              valueListenable: cameraController.cameraFacingState,
              builder: (context, state, child) {
                switch (state) {
                  case CameraFacing.front:
                    return const Icon(Icons.camera_front);
                  case CameraFacing.back:
                    return const Icon(Icons.camera_rear);
                }
              },
            ),
            iconSize: 32.0,
            onPressed: () => cameraController.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: cameraController,
            onDetect: _onDetect,
          ),
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Processing QR Code...',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Arahkan kamera ke QR Code untuk memindai data mahasiswa',
                style: TextStyle(color: Colors.white, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      if (barcode.rawValue != null) {
        setState(() {
          _isProcessing = true;
        });

        try {
          await _processQrData(barcode.rawValue!);
        } catch (e) {
          print('❌ Error di _onDetect: $e');
          if (mounted) {
            _showErrorDialog('Error memproses QR code: $e');
          }
        } finally {
          if (mounted) {
            setState(() {
              _isProcessing = false;
            });
          }
        }
        break;
      }
    }
  }

  Future<void> _processQrData(String qrData) async {
    try {
      print('🔍 QR Code yang dipindai: $qrData');
      
      // Test koneksi server terlebih dahulu
      print('🌐 Testing server connection...');
      final isConnected = await ApiService.testConnection();
      if (!isConnected) {
        throw Exception('Tidak dapat terhubung ke server Laravel.\nPastikan:\n- Server Laravel berjalan di 192.168.1.14:8000\n- HP dan komputer terhubung ke WiFi yang sama\n- Firewall tidak memblokir koneksi');
      }
      print('✅ Server connection OK');
      
      // Parse QR data (expected format: "Nama: xxx\nNoBP: xxx\nJurusan: xxx")
      final lines = qrData.split('\n');
      
      if (lines.length < 3) {
        throw Exception('Format QR Code tidak valid. Pastikan QR Code berisi data Nama, NoBP, dan Jurusan.');
      }

      String nama = '';
      String nobp = '';
      String jurusan = '';

      for (String line in lines) {
        final cleanLine = line.trim();
        if (cleanLine.toLowerCase().startsWith('nama:')) {
          nama = cleanLine.substring(5).trim();
        } else if (cleanLine.toLowerCase().startsWith('nobp:')) {
          nobp = cleanLine.substring(5).trim();
        } else if (cleanLine.toLowerCase().startsWith('jurusan:')) {
          jurusan = cleanLine.substring(8).trim();
        }
      }

      print('📋 Data yang diparsing:');
      print('   Nama: "$nama"');
      print('   NoBP: "$nobp"');
      print('   Jurusan: "$jurusan"');

      if (nama.isEmpty || nobp.isEmpty || jurusan.isEmpty) {
        throw Exception('Data tidak lengkap. Pastikan QR Code berisi Nama, NoBP, dan Jurusan.');
      }

      // Create DataDiri object
      final dataDiri = DataDiri(
        nama: nama,
        nobp: nobp,
        jurusan: jurusan,
      );

      print('💾 Mencoba menyimpan data ke database...');
      
      // Save to database with timeout
      final savedData = await ApiService.createDataDiri(dataDiri).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Timeout: Tidak dapat terhubung ke server dalam 10 detik');
        },
      );

      print('✅ Data berhasil disimpan!');
      
      // Show success dialog
      if (mounted) {
        _showSuccessDialog(savedData);
      }

    } catch (e) {
      print('❌ Error memproses QR: $e');
      if (mounted) {
        _showErrorDialog('Gagal memproses QR Code: $e');
      }
    }
  }

  void _showSuccessDialog(DataDiri data) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 8),
              Text('Berhasil!'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Data berhasil disimpan ke database:'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Nama: ${data.nama}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('NoBP: ${data.nobp}'),
                    Text('Jurusan: ${data.jurusan}'),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog
                Navigator.of(context).pop(); // Go back to main screen
              },
              child: const Text('Kembali'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog
                // Continue scanning
              },
              child: const Text('Scan Lagi'),
            ),
          ],
        );
      },
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 8),
              Text('Error'),
            ],
          ),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }
}
