import 'package:dio/dio.dart';
import '../models/ajanda_model.dart';
import '../models/login_response.dart';

// ============================================================
// MOCK MODE FLAG - Set to false to use real API
// ============================================================
const bool _useMockMode = true;

class ApiService {
  static final ApiService _instance = ApiService._internal();
  late final Dio _dio;

  // Singleton accessor
  factory ApiService() {
    return _instance;
  }

  /// Initialize the service
  Future<void> init() async {
    // Initialization code (e.g. loading tokens) can go here
  }

  // Private constructor
  ApiService._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: 'https://apiv4.bilsoft.com', // V4 API URL
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
        },
      ),
    );

    // Add interceptors useful for logging or token injection
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          return handler.next(options);
        },
        onError: (DioException e, handler) {
          return handler.next(e);
        },
      ),
    );
  }

  /// Sets the authentication token for subsequent requests
  void setToken(String token) {
    _dio.options.headers['Authorization'] = 'Bearer $token';
  }

  /// Authenticate user
  Future<LoginResponse?> login(Map<String, dynamic> loginData) async {
    // ============================================================
    // MOCK MODE: Return fake success response
    // ============================================================
    if (_useMockMode) {
      print("🔶 MOCK MODE: Login bypassed, returning fake token");
      await Future.delayed(const Duration(milliseconds: 500)); // Simulate network delay
      return LoginResponse(
        success: true,
        message: "Mock giriş başarılı!",
        token: "fake_mock_token_12345",
        expiration: DateTime.now().add(const Duration(hours: 24)),
      );
    }

    // ============================================================
    // REAL API CALL (commented out in mock mode)
    // ============================================================
    try {
      final requestBody = {
        ...loginData,
        "apiKullaniciAdi": "BLS-ab4215d9ad0a",
        "apiKullaniciSifre": "0cc38a28-f44d-4d66-a22b-0bda19fa2fa4",
        "veritabaniAd": "49864531453",
        "donemYil": 2026,
        "subeAd": "0",
        "macAdresi": "test_mac",
      };

      final response = await _dio.post(
        '/api/Auth/GirisYap',
        data: requestBody,
      );

      if (response.statusCode == 200) {
        return LoginResponse.fromJson(response.data);
      }
    } catch (e) {
      if (e is DioException && e.response != null) {
        print("SUNUCU HATA DETAYI: ${e.response?.data}");
        throw Exception("Sunucu Hatası: ${e.response?.data}");
      }
      print('Login error: $e');
      rethrow;
    }
    return null;
  }

  /// Fetch Ajanda entries
  Future<List<AjandaModel>> getAjanda(Map<String, dynamic> filterData) async {
    // ============================================================
    // MOCK MODE: Return hardcoded sample data
    // ============================================================
    if (_useMockMode) {
      print("🔶 MOCK MODE: Returning sample ajanda data");
      await Future.delayed(const Duration(milliseconds: 300)); // Simulate network delay
      
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = today.add(const Duration(days: 1));
      final yesterday = today.subtract(const Duration(days: 1));
      final lastWeek = today.subtract(const Duration(days: 7));
      
      return [
        // Today - Morning meeting
        AjandaModel(
          id: 1,
          firmaId: 1,
          baslik: "Bütçe Toplantısı",
          aciklama: "2026 yılı Q1 bütçe değerlendirmesi ve revizyon toplantısı",
          baslangicTarihi: today.add(const Duration(hours: 9)),
          bitisTarihi: today.add(const Duration(hours: 10, minutes: 30)),
          tumGun: false,
          hatirlatma: true,
          hatirlatmaDakika: 30,
          renk: "#4CAF50", // Green
          tekrar: false,
          aktif: true,
          olusturanKullaniciId: 1,
          olusturmaTarihi: yesterday,
        ),
        // Today - Afternoon client visit
        AjandaModel(
          id: 2,
          firmaId: 1,
          baslik: "Müşteri Ziyareti (Ahmet Bey)",
          aciklama: "ABC Holding - Yeni proje teklifi sunumu",
          baslangicTarihi: today.add(const Duration(hours: 14)),
          bitisTarihi: today.add(const Duration(hours: 16)),
          tumGun: false,
          hatirlatma: true,
          hatirlatmaDakika: 60,
          renk: "#2196F3", // Blue
          tekrar: false,
          aktif: true,
          olusturanKullaniciId: 1,
          olusturmaTarihi: yesterday,
        ),
        // Tomorrow - Project deadline
        AjandaModel(
          id: 3,
          firmaId: 1,
          baslik: "Flutter Proje Teslimi",
          aciklama: "Bilsoft Ajanda mobil uygulama son teslim tarihi",
          baslangicTarihi: tomorrow.add(const Duration(hours: 17)),
          bitisTarihi: tomorrow.add(const Duration(hours: 18)),
          tumGun: false,
          hatirlatma: true,
          hatirlatmaDakika: 120,
          renk: "#FF5722", // Deep Orange
          tekrar: false,
          aktif: true,
          olusturanKullaniciId: 1,
          olusturmaTarihi: today,
        ),
        // Yesterday - Completed meeting
        AjandaModel(
          id: 4,
          firmaId: 1,
          baslik: "Yazılım Ekibi Standup",
          aciklama: "Günlük durum güncellemesi",
          baslangicTarihi: yesterday.add(const Duration(hours: 10)),
          bitisTarihi: yesterday.add(const Duration(hours: 10, minutes: 15)),
          tumGun: false,
          hatirlatma: false,
          renk: "#9C27B0", // Purple
          tekrar: true,
          tekrarTipi: 1, // Daily
          aktif: true,
          olusturanKullaniciId: 1,
          olusturmaTarihi: lastWeek,
        ),
        // Last week - Completed
        AjandaModel(
          id: 5,
          firmaId: 1,
          baslik: "Yıllık Performans Değerlendirmesi",
          aciklama: "İK ile yıllık performans görüşmesi",
          baslangicTarihi: lastWeek.add(const Duration(hours: 11)),
          bitisTarihi: lastWeek.add(const Duration(hours: 12)),
          tumGun: false,
          hatirlatma: true,
          hatirlatmaDakika: 1440, // 1 day
          renk: "#FFC107", // Amber
          tekrar: false,
          aktif: true,
          olusturanKullaniciId: 1,
          olusturmaTarihi: lastWeek.subtract(const Duration(days: 3)),
        ),
        // All-day event next week
        AjandaModel(
          id: 6,
          firmaId: 1,
          baslik: "Şirket Pikniği 🌳",
          aciklama: "Yıllık şirket pikniği - Belgrad Ormanı",
          baslangicTarihi: today.add(const Duration(days: 5)),
          bitisTarihi: today.add(const Duration(days: 5)),
          tumGun: true,
          hatirlatma: true,
          hatirlatmaDakika: 1440,
          renk: "#8BC34A", // Light Green
          tekrar: false,
          aktif: true,
          olusturanKullaniciId: 1,
          olusturmaTarihi: today,
        ),
      ];
    }

    // ============================================================
    // REAL API CALL
    // ============================================================
    try {
      final response = await _dio.post(
        '/api/Ajanda/getall',
        data: filterData,
      );

      if (response.statusCode == 200) {
        if (response.data is List) {
          return (response.data as List)
              .map((e) => AjandaModel.fromJson(e))
              .toList();
        } else if (response.data['data'] is List) {
          return (response.data['data'] as List)
              .map((e) => AjandaModel.fromJson(e))
              .toList();
        } else if (response.data['veri'] is List) {
          return (response.data['veri'] as List)
              .map((e) => AjandaModel.fromJson(e))
              .toList();
        }
      }
    } catch (e) {
      print('GetAjanda error: $e');
      rethrow;
    }
    return [];
  }
}
