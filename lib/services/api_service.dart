import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class DataDiri {
  final int? id;
  final String nama;
  final String nobp;
  final String jurusan;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  DataDiri({
    this.id,
    required this.nama,
    required this.nobp,
    required this.jurusan,
    this.createdAt,
    this.updatedAt,
  });

  factory DataDiri.fromJson(Map<String, dynamic> json) {
    return DataDiri(
      id: json['id'],
      nama: json['nama'] ?? '',
      nobp: json['nobp'] ?? '',
      jurusan: json['jurusan'] ?? '',
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : null,
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at']) 
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nama': nama,
      'nobp': nobp,
      'jurusan': jurusan,
    };
  }

  String toQrString() {
    return 'Nama: $nama\nNoBP: $nobp\nJurusan: $jurusan';
  }
}

class ApiService {
  static const String baseUrl = 'http://192.168.1.14:8000/api'; // IP address komputer Laravel
  
  // Test koneksi ke server
  static Future<bool> testConnection() async {
    try {
      print('🔍 Testing connection to: $baseUrl');
      final response = await http.get(
        Uri.parse('$baseUrl/data-diri'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ).timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          throw Exception('Connection timeout');
        },
      );
      
      print('✅ Connection test successful: ${response.statusCode}');
      return response.statusCode == 200;
    } catch (e) {
      print('❌ Connection test failed: $e');
      return false;
    }
  }
  
  // GET /api/data-diri
  static Future<List<DataDiri>> getAllDataDiri() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/data-diri'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        final List<dynamic> data = jsonResponse['data'] ?? [];
        return data.map((item) => DataDiri.fromJson(item)).toList();
      } else {
        throw Exception('Failed to load data diri: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching data diri: $e');
    }
  }

  // POST /api/data-diri
  static Future<DataDiri> createDataDiri(DataDiri dataDiri) async {
    try {
      print('🔄 Mencoba menyimpan data ke: $baseUrl/data-diri');
      print('📤 Data yang dikirim: ${json.encode(dataDiri.toJson())}');
      
      final response = await http.post(
        Uri.parse('$baseUrl/data-diri'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode(dataDiri.toJson()),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Koneksi timeout. Pastikan server Laravel berjalan dan dapat diakses.');
        },
      );

      print('📡 Status Response: ${response.statusCode}');
      print('📦 Body Response: ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        print('✅ Data berhasil disimpan ke database!');
        
        try {
          final Map<String, dynamic> jsonResponse = json.decode(response.body);
          
          // Handle different response structures
          if (jsonResponse.containsKey('data')) {
            return DataDiri.fromJson(jsonResponse['data']);
          } else {
            return DataDiri.fromJson(jsonResponse);
          }
        } catch (e) {
          print('❌ Error parsing response: $e');
          throw Exception('Error parsing server response: $e');
        }
      } else {
        print('❌ Gagal menyimpan data. Status: ${response.statusCode}');
        
        try {
          final errorBody = json.decode(response.body);
          String errorMessage = 'Gagal menyimpan data (${response.statusCode})';
          if (errorBody.containsKey('message')) {
            errorMessage += ': ${errorBody['message']}';
          }
          if (errorBody.containsKey('errors')) {
            errorMessage += '\nDetail error: ${errorBody['errors']}';
          }
          throw Exception(errorMessage);
        } catch (e) {
          throw Exception('Server error (${response.statusCode}): ${response.body}');
        }
      }
    } on SocketException {
      print('❌ Tidak dapat terhubung ke server');
      throw Exception('Tidak dapat terhubung ke server. Pastikan:\n- Server Laravel berjalan\n- IP address benar (192.168.1.14)\n- Port 8000 tidak diblokir firewall');
    } on FormatException catch (e) {
      print('❌ Format response tidak valid: $e');
      throw Exception('Format response server tidak valid');
    } catch (e) {
      print('❌ Exception saat menyimpan: $e');
      if (e.toString().contains('timeout') || e.toString().contains('Timeout')) {
        throw Exception('Koneksi timeout. Periksa koneksi internet dan server.');
      }
      throw Exception('Error menyimpan data: $e');
    }
  }

  // GET /api/data-diri/{id}
  static Future<DataDiri> getDataDiri(int id) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/data-diri/$id'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        return DataDiri.fromJson(jsonResponse['data']);
      } else {
        throw Exception('Failed to load data diri: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching data diri: $e');
    }
  }

  // PUT /api/data-diri/{id}
  static Future<DataDiri> updateDataDiri(int id, DataDiri dataDiri) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/data-diri/$id'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(dataDiri.toJson()),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        return DataDiri.fromJson(jsonResponse['data']);
      } else {
        throw Exception('Failed to update data diri: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error updating data diri: $e');
    }
  }

  // DELETE /api/data-diri/{id}
  static Future<bool> deleteDataDiri(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/data-diri/$id'),
        headers: {'Content-Type': 'application/json'},
      );

      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      throw Exception('Error deleting data diri: $e');
    }
  }
}
