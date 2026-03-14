import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:fl_chart/fl_chart.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../data/models/ajanda_model.dart';
import '../data/services/api_service.dart';
import '../widgets/ajanda_card.dart';
import 'login_screen.dart';
import '../chat_sheet.dart';
import '../main.dart'; // flutterLocalNotificationsPlugin + temaRengi erişimi için
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:confetti/confetti.dart';

class AjandaScreen extends StatefulWidget {
  final String kullaniciAdi;
  
  const AjandaScreen({super.key, required this.kullaniciAdi});

  @override
  State<AjandaScreen> createState() => _AjandaScreenState();
}

// Mod Tanımlama
enum TakvimModu { gunluk, haftalik, aylik, normal }

class _AjandaScreenState extends State<AjandaScreen> with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  List<AjandaModel> _ajandaList = [];
  late _AjandaDataSource _dataSource;
  late TabController _tabController;
  
  // Yatay Takvim için değişkenler
  DateTime _seciliTarih = DateTime.now();
  TakvimModu _seciliMod = TakvimModu.normal; // Varsayılan mod
  late List<DateTime> _tarihListesi;
  final ScrollController _takvimScrollController = ScrollController();
  
  // Arama için
  final TextEditingController _aramaController = TextEditingController();
  String _aramaMetni = '';
  
  // Gece Modu
  bool _isDarkMode = false;
  
  // Kategoriler
  List<String> _kategoriler = ['Tümü'];
  String _seciliKategori = 'Tümü';
  
  int _nextId = 100;

  // Pomodoro Sayacı
  Timer? _pomodoroTimer;
  int _pomodoroSaniye = 25 * 60; // 25 dakika
  bool _pomodoroCalisiyor = false;

  // Ses Oynatıcı (Pomodoro ortam sesleri)
  final AudioPlayer _pomodoroPlayer = AudioPlayer();

  // 🎮 Oyunlaştırma (Gamification)
  int xp = 0;
  String rutbe = 'Stajyer';
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _confettiController = ConfettiController(duration: const Duration(seconds: 1));
    
    _takvimListesiOlustur();
    
    _fetchData();
  }

  void _takvimListesiOlustur() {
    final bugun = DateTime.now();
    _tarihListesi = [];

    switch (_seciliMod) {
      case TakvimModu.gunluk:
        _tarihListesi.add(bugun);
        break;
      
      case TakvimModu.haftalik:
        // Pazartesi'yi bul (weekday 1..7, Pazartesi=1)
        final pazartesi = bugun.subtract(Duration(days: bugun.weekday - 1));
        for (int i = 0; i < 7; i++) {
          _tarihListesi.add(pazartesi.add(Duration(days: i)));
        }
        break;
      
      case TakvimModu.aylik:
        final ayinIlkGunu = DateTime(bugun.year, bugun.month, 1);
        final sonrakiAyinIlkGunu = DateTime(bugun.year, bugun.month + 1, 1);
        final gunSayisi = sonrakiAyinIlkGunu.difference(ayinIlkGunu).inDays;
        
        for (int i = 0; i < gunSayisi; i++) {
          _tarihListesi.add(ayinIlkGunu.add(Duration(days: i)));
        }
        break;
      
      case TakvimModu.normal:
      default:
        // 30 gün geri, 30 gün ileri (Toplam 61 gün)
        for (int i = 0; i < 61; i++) {
          _tarihListesi.add(DateTime(bugun.year, bugun.month, bugun.day - 30 + i));
        }
        break;
    }
  }

  @override
  void dispose() {
    _pomodoroTimer?.cancel(); // Memory leak önleme
    _tabController.dispose();
    _takvimScrollController.dispose();
    _aramaController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    try {
      final now = DateTime.now();
      final filterData = {
        "baslangicTarih": DateTime(now.year - 1, 1, 1).toIso8601String(),
        "bitisTarih": DateTime(now.year + 1, 12, 31).toIso8601String(),
      };

      final response = await ApiService().getAjanda(filterData);
      
      setState(() {
        _ajandaList = response;
        _sortAjandaList();
        _dataSource = _AjandaDataSource(_ajandaList);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Hata: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Veriler yüklenirken hata oluştu: $e')),
        );
        setState(() {
          _isLoading = false;
          _dataSource = _AjandaDataSource([]);
        });
      }
    }
  }

  void _sortAjandaList() {
    _ajandaList.sort((a, b) {
      final aDate = a.baslangicTarihi ?? DateTime(1900);
      final bDate = b.baslangicTarihi ?? DateTime(1900);
      return aDate.compareTo(bDate);
    });
  }

  // Veri kaynağını güncelle (her iki sekme için)
  void _updateDataSource() {
    _sortAjandaList();
    _dataSource = _AjandaDataSource(_ajandaList);
  }

  // Seçili tarihe göre filtrelenmiş liste
  List<AjandaModel> _filtrelenmisListe() {
    return _ajandaList.where((etkinlik) {
      // Tarih filtresi
      if (etkinlik.baslangicTarihi == null) return false;
      final etkinlikTarihi = DateTime(
        etkinlik.baslangicTarihi!.year,
        etkinlik.baslangicTarihi!.month,
        etkinlik.baslangicTarihi!.day,
      );
      final seciliGun = DateTime(_seciliTarih.year, _seciliTarih.month, _seciliTarih.day);
      if (etkinlikTarihi != seciliGun) return false;
      
      // Kategori filtresi
      if (_seciliKategori != 'Tümü') {
        if (etkinlik.kategori != _seciliKategori) return false;
      }
      
      // Arama filtresi
      if (_aramaMetni.isNotEmpty) {
        final baslik = etkinlik.baslik?.toLowerCase() ?? '';
        if (!baslik.contains(_aramaMetni.toLowerCase())) return false;
      }
      
      return true;
    }).toList();
  }

  // Takvim Moduna göre SfCalendar görünümünü döndür
  CalendarView _getCalendarView() {
    switch (_seciliMod) {
      case TakvimModu.gunluk:
        return CalendarView.day;
      case TakvimModu.haftalik:
        return CalendarView.week;
      case TakvimModu.aylik:
      case TakvimModu.normal:
      default:
        return CalendarView.month;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Tarih formatı
    final simdi = DateTime.now();
    final gunAdi = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
    final ayAdi = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
    final tarihStr = '${simdi.day} ${ayAdi[simdi.month - 1]}, ${gunAdi[simdi.weekday - 1]}';
    
    return Theme(
      data: _isDarkMode 
          ? ThemeData.dark().copyWith(
              primaryColor: Colors.blue,
              colorScheme: const ColorScheme.dark(primary: Colors.blue),
            )
          : ThemeData.light().copyWith(
              primaryColor: Colors.blue,
              colorScheme: const ColorScheme.light(primary: Colors.blue),
            ),
      child: Scaffold(
        backgroundColor: _isDarkMode ? const Color(0xFF121212) : const Color(0xFFF5F7FA),
        appBar: AppBar(
          toolbarHeight: 90,
          title: Row(
            children: [
              Container(
                width: 5,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.deepPurple,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Merhaba, ${widget.kullaniciAdi}',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Times New Roman',
                        color: _isDarkMode ? Colors.white : Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$rutbe • $xp XP',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _isDarkMode ? Colors.grey[400] : Colors.grey,
                      ),
                    ),
                    Text(
                      tarihStr,
                      style: TextStyle(
                        fontSize: 13,
                        color: _isDarkMode ? Colors.grey[500] : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          elevation: 0,
          backgroundColor: _isDarkMode ? const Color(0xFF1E1E1E) : Colors.transparent,
          iconTheme: IconThemeData(color: _isDarkMode ? Colors.white : Colors.black87),
          actions: [
            // Görünüm Modu Seçici (AppBar'a taşındı)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: _isDarkMode ? Colors.grey[800] : Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.withOpacity(0.3)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<TakvimModu>(
                    value: _seciliMod,
                    icon: Icon(Icons.arrow_drop_down, color: _isDarkMode ? Colors.white : Colors.blue),
                    isDense: true,
                    dropdownColor: _isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                    items: const [
                      DropdownMenuItem(value: TakvimModu.gunluk, child: Text("Günlük")),
                      DropdownMenuItem(value: TakvimModu.haftalik, child: Text("Haftalık")),
                      DropdownMenuItem(value: TakvimModu.aylik, child: Text("Aylık")),
                      DropdownMenuItem(value: TakvimModu.normal, child: Text("Normal")),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _seciliMod = val;
                          _takvimListesiOlustur();
                          
                          // Liste modu için scroll mantığı
                          if (_seciliMod == TakvimModu.normal) {
                             int targetIndex = _tarihListesi.indexWhere((d) => _ayniGunMu(d, DateTime.now()));
                             if (targetIndex != -1) _scrollToIndex(targetIndex);
                          } else {
                            int targetIndex = _tarihListesi.indexWhere((d) => _ayniGunMu(d, DateTime.now()));
                            if (targetIndex != -1) {
                               _scrollToIndex(targetIndex);
                            } else {
                               _takvimScrollController.jumpTo(0);
                            }
                          }
                        });
                      }
                    },
                    style: TextStyle(
                      color: _isDarkMode ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
            // Gece Modu Butonu
            IconButton(
              icon: Icon(_isDarkMode ? Icons.light_mode : Icons.dark_mode),
              tooltip: _isDarkMode ? 'Açık Mod' : 'Karanlık Mod',
              onPressed: () {
                setState(() => _isDarkMode = !_isDarkMode);
              },
            ),
            // Yenile Butonu
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Yenile',
              onPressed: () {
                setState(() => _isLoading = true);
                _fetchData();
              },
            ),
            // Ayarlar (Tema) Butonu
            IconButton(
              icon: const Icon(Icons.palette),
              tooltip: 'Tema Rengi',
              onPressed: () => _showThemeSettings(context),
            ),
            // Profil Menüsü
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'cikis') {
                    // Token'i temizle
                    ApiService().setToken('');
                    // Giriş ekranına yönlendir
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (context) => const LoginScreen()),
                    );
                  }
                },
                offset: const Offset(0, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                itemBuilder: (context) => [
                  PopupMenuItem<String>(
                    value: 'cikis',
                    child: Row(
                      children: [
                        Icon(Icons.logout, color: Colors.red[700]),
                        const SizedBox(width: 12),
                        const Text(
                          'Çıkış Yap',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _isDarkMode ? Colors.white54 : Colors.blue,
                      width: 2,
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.indigo[300]!,
                        Colors.indigo[400]!,
                      ],
                    ),
                  ),
                  child: const CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.transparent,
                    child: Icon(
                      Icons.person,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(icon: Icon(Icons.calendar_month), text: 'Takvim'),
              Tab(icon: Icon(Icons.list_alt), text: 'Liste'),
            ],
          ),
        ),
        body: Stack(
          children: [
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      // Tab 1: Syncfusion Calendar
                      SfCalendar(
                        view: _getCalendarView(), // Mod'a göre görünüm
                        initialSelectedDate: DateTime.now(), // "No selected date" yazısını kaldırmak için
                        dataSource: _dataSource,
                        backgroundColor: _isDarkMode ? const Color(0xFF121212) : Colors.white,
                        monthViewSettings: MonthViewSettings(
                          appointmentDisplayMode: MonthAppointmentDisplayMode.appointment,
                          showAgenda: true,
                          agendaStyle: AgendaStyle(
                            backgroundColor: _isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                            dayTextStyle: TextStyle(color: _isDarkMode ? Colors.white : Colors.black),
                            dateTextStyle: TextStyle(color: _isDarkMode ? Colors.white : Colors.black),
                          ),
                          monthCellStyle: MonthCellStyle(
                            textStyle: TextStyle(color: _isDarkMode ? Colors.white : Colors.black),
                            backgroundColor: _isDarkMode ? const Color(0xFF121212) : Colors.white,
                          ),
                        ),
                        headerStyle: CalendarHeaderStyle(
                          textStyle: TextStyle(color: _isDarkMode ? Colors.white : Colors.black, fontSize: 18),
                          backgroundColor: _isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
                        ),
                        viewHeaderStyle: ViewHeaderStyle(
                          dayTextStyle: TextStyle(color: _isDarkMode ? Colors.white70 : Colors.black87),
                        ),
                        firstDayOfWeek: 1,
                        timeSlotViewSettings: const TimeSlotViewSettings(
                          startHour: 8,
                          endHour: 20,
                        ),
                      ),
                      // Tab 2: Yatay Takvim + Arama + Liste
                      _buildYatayTakvimSayfasi(),
                    ],
                  ),
            // 🎊 Konfeti Efekti (Seviye atlama)
            Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confettiController,
                blastDirectionality: BlastDirectionality.explosive,
                shouldLoop: false,
                colors: const [
                  Colors.green, Colors.blue, Colors.pink,
                  Colors.orange, Colors.purple, Colors.red,
                ],
                numberOfParticles: 30,
                gravity: 0.2,
              ),
            ),
          ],
        ),
        floatingActionButton: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // AI Asistan Butonu
            FloatingActionButton.small(
              heroTag: 'aiChat',
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => ChatSheet(gorevler: _ajandaList),
                );
              },
              backgroundColor: _isDarkMode
                  ? Theme.of(context).primaryColor.withOpacity(0.8)
                  : Theme.of(context).primaryColor,
              child: const Icon(Icons.smart_toy, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 10),
            // Pomodoro Butonu
            FloatingActionButton.small(
              heroTag: 'pomodoro',
              onPressed: _showPomodoroDialog,
              backgroundColor: _isDarkMode ? Colors.teal[700] : Colors.teal,
              child: const Icon(Icons.timer, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 10),
            // Etkinlik Ekleme Butonu
            FloatingActionButton(
              heroTag: 'addEvent',
              onPressed: () => _showAjandaForm(),
              backgroundColor: _isDarkMode
                  ? Theme.of(context).primaryColor.withOpacity(0.8)
                  : Theme.of(context).primaryColor,
              child: const Icon(Icons.add, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SAYFA İSKELETİ: Column (Ay Başlığı + Takvim + Arama + Dashboard + Liste)
  // ============================================================
  Widget _buildYatayTakvimSayfasi() {
    return Column(
      children: [
        // BÖLÜM 0 + 1: Takvim Paneli (Şık Container İçinde)
        Container(
          decoration: BoxDecoration(
            color: _isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(30),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildAyBasligi(),
              _buildYatayTakvim(),
            ],
          ),
        ),
        
        
        // BÖLÜM 2: Arama Çubuğu
        _buildAramaCubugu(),
        
        // BÖLÜM 3: Performans Özeti (Dashboard)
        _buildDashboard(),
        
        // BÖLÜM 4: Ajanda Listesi (Expanded - Kalan alan)
        Expanded(
          child: _buildFiltrelenmisListe(),
        ),
      ],
    );
  }

  // ============================================================
  // BÖLÜM 3: PERFORMANS ÖZETİ (DASHBOARD)
  // ============================================================
  Widget _buildDashboard() {
    final gunlukListe = _filtrelenmisListe();
    final toplam = gunlukListe.length;
    final biten = gunlukListe.where((e) => e.isCompleted).length;
    final bekleyen = toplam - biten;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          // Kutu 1: Toplam (Mavi)
          Expanded(
            child: _buildStatCard(
              ikon: Icons.list_alt,
              sayi: toplam,
              baslik: 'Toplam',
              renk: Colors.blue,
            ),
          ),
          const SizedBox(width: 8),
          // Kutu 2: Tamamlanan (Yeşil)
          Expanded(
            child: _buildStatCard(
              ikon: Icons.check_circle,
              sayi: biten,
              baslik: 'Tamam',
              renk: Colors.green,
            ),
          ),
          const SizedBox(width: 8),
          // Kutu 3: Bekleyen (Turuncu)
          Expanded(
            child: _buildStatCard(
              ikon: Icons.hourglass_empty,
              sayi: bekleyen,
              baslik: 'Kalan',
              renk: Colors.orange,
            ),
          ),
          const SizedBox(width: 8),
          // Kutu 4: Pasta Grafik İkonu
          GestureDetector(
            onTap: _showIstatistikDialog,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.purple,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(Icons.pie_chart, color: Colors.white, size: 28),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData ikon,
    required int sayi,
    required String baslik,
    required Color renk,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: renk,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: renk.withOpacity(0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(ikon, color: Colors.white, size: 18),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$sayi',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                baslik,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BÖLÜM 0: AY VE YIL BAŞLIĞI
  // ============================================================
  Widget _buildAyBasligi() {
    final aylar = [
      'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
    ];
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withOpacity(0.05),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Sol: Bugüne Git butonu
          TextButton.icon(
            onPressed: () {
              setState(() {
                _seciliTarih = DateTime.now();
              });
              // Takvimi bugüne kaydır
              _scrollToIndex(30); // Bugün 30. index
            },
            icon: const Icon(Icons.today, size: 18),
            label: const Text('Bugün'),
          ),
          // Orta: Seçili Ay ve Yıl
          Text(
            '${aylar[_seciliTarih.month - 1]} ${_seciliTarih.year}',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          // Sağ: Boşluk için
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  void _scrollToIndex(int index) {
    if (_takvimScrollController.hasClients) {
      final offset = (index * 65.0) - (MediaQuery.of(context).size.width / 2) + 32.5;
      _takvimScrollController.animateTo(
        offset.clamp(0.0, _takvimScrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  // ============================================================
  // BÖLÜM 1: YATAY TAKVİM ŞERİDİ (OK BUTONLARI İLE)
  // ============================================================
  Widget _buildYatayTakvim() {
    return SizedBox(
      height: 100,
      child: Row(
        children: [
          // Sol Ok Butonu
          IconButton(
            onPressed: () {
              _takvimScrollController.animateTo(
                (_takvimScrollController.offset - 200).clamp(0.0, _takvimScrollController.position.maxScrollExtent),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
            },
            icon: const Icon(Icons.chevron_left, size: 32),
            splashRadius: 24,
          ),
          // Takvim Listesi
          Expanded(
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.mouse,
                  PointerDeviceKind.trackpad,
                },
              ),
              child: ListView.builder(
                controller: _takvimScrollController,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        itemCount: _tarihListesi.length,
        itemBuilder: (context, index) {
          final tarih = _tarihListesi[index];
          final seciliMi = _ayniGunMu(tarih, _seciliTarih);
          final bugunMu = _ayniGunMu(tarih, DateTime.now());
          
          // O günde etkinlik var mı?
          final etkinlikVarMi = _ajandaList.any((e) => 
            e.baslangicTarihi != null && _ayniGunMu(e.baslangicTarihi!, tarih)
          );

          return GestureDetector(
            onTap: () {
              setState(() => _seciliTarih = tarih);
            },
            child: Container(
              width: 65,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: seciliMi 
                    ? Theme.of(context).primaryColor 
                    : (bugunMu ? Colors.blue.withOpacity(0.1) : Colors.grey[100]),
                borderRadius: BorderRadius.circular(20),
                border: bugunMu && !seciliMi 
                    ? Border.all(color: Theme.of(context).primaryColor, width: 2)
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Gün Adı (Üstte)
                  Text(
                    _gunAdiKisa(tarih.weekday),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: seciliMi ? Colors.white70 : Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Gün Sayısı (Altta - Büyük)
                  Text(
                    '${tarih.day}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: seciliMi ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Etkinlik göstergesi (TURUNCU nokta)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: etkinlikVarMi 
                          ? (seciliMi ? Colors.white : Colors.orange)
                          : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
              ),
            ),
          ),
          // Sağ Ok Butonu
          IconButton(
            onPressed: () {
              _takvimScrollController.animateTo(
                (_takvimScrollController.offset + 200).clamp(0.0, _takvimScrollController.position.maxScrollExtent),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
            },
            icon: const Icon(Icons.chevron_right, size: 32),
            splashRadius: 24,
          ),
        ],
      ),
    );
  }

  String _gunAdiKisa(int weekday) {
    const gunler = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    return gunler[weekday - 1];
  }

  bool _ayniGunMu(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  // ============================================================
  // BÖLÜM 2: ARAMA ÇUBUĞU
  // ============================================================
  Widget _buildAramaCubugu() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        controller: _aramaController,
        onChanged: (deger) {
          setState(() => _aramaMetni = deger);
        },
        decoration: InputDecoration(
          hintText: 'Etkinlik ara...',
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_aramaMetni.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: () {
                    _aramaController.clear();
                    setState(() => _aramaMetni = '');
                  },
                ),
              // Filtre İkonu
              IconButton(
                icon: Icon(
                  Icons.filter_list,
                  color: _seciliKategori == 'Tümü' ? Colors.grey : Colors.blue,
                ),
                tooltip: 'Kategoriler',
                onPressed: _kategoriMenusuAc,
              ),
            ],
          ),
          filled: true,
          fillColor: Colors.grey[100],
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // KATEGORİ MENÜSÜ (BOTTOM SHEET)
  // ============================================================
  void _kategoriMenusuAc() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Başlık ve Ekle Butonu
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Kategoriler',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle, color: Colors.blue, size: 30),
                    onPressed: () {
                      Navigator.pop(context); // Menüyü kapat
                      _kategoriEkleDialog(); // Dialog'u aç
                    },
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 10),
              
              // Kategori Listesi
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: _kategoriler.map((kategori) {
                      final isSelected = _seciliKategori == kategori;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.blue[50] : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          title: Text(
                            kategori,
                            style: TextStyle(
                              color: isSelected ? Colors.blue : (_isDarkMode ? Colors.white : Colors.black87),
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                          trailing: kategori != 'Tümü'
                              ? IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  onPressed: () {
                                    setModalState(() {
                                      _kategoriler.remove(kategori);
                                      if (_seciliKategori == kategori) {
                                        _seciliKategori = 'Tümü';
                                      }
                                    });
                                    // Ana state'i de güncelle
                                    setState(() {});
                                  },
                                )
                              : (isSelected ? const Icon(Icons.check, color: Colors.blue) : null),
                          onTap: () {
                            setState(() {
                              _seciliKategori = kategori;
                            });
                            Navigator.pop(context);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Kategori Ekleme Dialog'u
  void _kategoriEkleDialog() {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Yeni Kategori Ekle'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Kategori adı...',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () {
              final yeniKategori = controller.text.trim();
              if (yeniKategori.isNotEmpty && !_kategoriler.contains(yeniKategori)) {
                setState(() {
                  _kategoriler.add(yeniKategori);
                });
              }
              Navigator.pop(context);
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BÖLÜM 3: FİLTRELENMİŞ LİSTE
  // ============================================================
  Widget _buildFiltrelenmisListe() {
    final liste = _filtrelenmisListe();
    
    if (liste.isEmpty) {
      // Boş durum - sadece ikon
      return Center(
        child: Icon(
          Icons.local_cafe_outlined,
          size: 100,
          color: Colors.grey[300],
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemCount: liste.length,
      itemBuilder: (context, index) {
        final item = liste[index];
        return AjandaCard(
          ajanda: item,
          onTap: () => _showAjandaForm(ajanda: item), // Tıkla = Düzenle
          onDelete: () {
            // Sola kaydır = Sil
            // Bildirimi iptal et
            if (item.id != null) {
              _cancelNotification(item.id!);
            }
            
            setState(() {
              _ajandaList.removeWhere((e) => e.id == item.id);
              _updateDataSource();
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('🗑️ "${item.baslik}" silindi'),
                backgroundColor: Colors.red,
                action: SnackBarAction(
                  label: 'Geri Al',
                  textColor: Colors.white,
                  onPressed: () {
                    setState(() {
                      _ajandaList.add(item);
                      _updateDataSource();
                      // Geri alındıysa ve hatırlatıcı varsa tekrar kur
                      if (item.hatirlaticiVar && item.hatirlaticiZamani != null && item.id != null) {
                         _scheduleNotification(item.id!, item.baslik ?? '', item.hatirlaticiZamani!);
                      }
                    });
                  },
                ),
              ),
            );
          },
          onComplete: () {
            // Sağa kaydır = Tamamla
            final eskiRutbe = rutbe;
            setState(() {
              final idx = _ajandaList.indexWhere((e) => e.id == item.id);
              if (idx != -1) {
                final yeniDurum = !_ajandaList[idx].isCompleted;
                _ajandaList[idx].isCompleted = yeniDurum;
                _updateDataSource();

                // 🎮 XP kazanma mantığı
                if (yeniDurum) {
                  xp += 20;
                } else {
                  xp = (xp - 20).clamp(0, 999999);
                }

                // Rütbe hesapla
                if (xp >= 300) {
                  rutbe = 'Senior Mühendis';
                } else if (xp >= 100) {
                  rutbe = 'Junior Dev';
                } else {
                  rutbe = 'Stajyer';
                }
              }
            });

            // 🎊 Seviye atlandıysa konfeti patlat
            if (rutbe != eskiRutbe && xp > (xp - 20)) {
              _confettiController.play();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('🎉 Tebrikler! Yeni Rütbe: $rutbe'),
                  backgroundColor: Colors.deepPurple,
                  duration: const Duration(seconds: 3),
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    item.isCompleted 
                        ? '↩️ "${item.baslik}" geri alındı'
                        : '✅ "${item.baslik}" tamamlandı (+20 XP)'
                  ),
                  backgroundColor: item.isCompleted ? Colors.orange : Colors.green,
                ),
              );
            }
          },
        );
      },
    );
  }

  // ============================================================
  // FORM: EKLE / DÜZENLE
  // ============================================================
  void _showAjandaForm({AjandaModel? ajanda}) {
    final bool isEditMode = ajanda != null;
    
    // Kullanılabilir kategorileri belirle (Tümü hariç)
    final availableCategories = _kategoriler.where((k) => k != 'Tümü').toList();
    
    // Varsayılan kategori ayarı
    String selectedCategory = ajanda?.kategori ?? 'Genel';
    
    // Eğer kategori listede yoksa...
    if (!availableCategories.contains(selectedCategory)) {
      if (availableCategories.isNotEmpty) {
        // Liste doluysa ilkini seç
        selectedCategory = availableCategories.first;
      } else {
        // Liste boşsa (sadece Tümü varsa) varsayılan olarak Genel kalsın ama dropdown göstermeyeceğiz
        selectedCategory = 'Genel';
      }
    }
    final titleController = TextEditingController(text: ajanda?.baslik ?? '');
    final descriptionController = TextEditingController(text: ajanda?.aciklama ?? '');
    
    // Liste sekmesindeyse seçili tarihi kullan, değilse bugünü
    DateTime selectedDate = ajanda?.baslangicTarihi ?? 
        (_tabController.index == 1 ? _seciliTarih : DateTime.now());
    TimeOfDay selectedTime = ajanda?.baslangicTarihi != null 
        ? TimeOfDay(hour: ajanda!.baslangicTarihi!.hour, minute: ajanda.baslangicTarihi!.minute)
        : TimeOfDay.now();

    // Hatırlatıcı değişkenleri
    bool hasReminder = ajanda?.hatirlaticiVar ?? false;
    DateTime? reminderTime = ajanda?.hatirlaticiZamani;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  isEditMode ? 'Etkinliği Düzenle' : 'Yeni Etkinlik Ekle',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                
                TextField(
                  controller: titleController,
                  decoration: InputDecoration(
                    labelText: 'Başlık',
                    hintText: 'Örn: Müşteri Toplantısı',
                    prefixIcon: const Icon(Icons.title),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Açıklama (Opsiyonel)',
                    hintText: 'Etkinlik detayları...',
                    prefixIcon: const Icon(Icons.description),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Kategori Seçimi
                // Kategori Seçimi (Eğer kategori varsa göster, yoksa uyarı ver)
                if (availableCategories.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: selectedCategory,
                    decoration: InputDecoration(
                      labelText: 'Kategori',
                      prefixIcon: const Icon(Icons.category),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: availableCategories.map((kategori) {
                      return DropdownMenuItem(
                        value: kategori,
                        child: Text(kategori),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setModalState(() => selectedCategory = value);
                      }
                    },
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.orange[200]!),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.warning_amber_rounded, color: Colors.orange),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Kategori bulunamadı. Lütfen ana ekrandan (+) ile kategori ekleyin.',
                            style: TextStyle(color: Colors.orange),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                
                // Hatırlatıcı Bölümü
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[400]!),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Hatırlatıcı Kur 🔔', style: TextStyle(fontWeight: FontWeight.bold)),
                        value: hasReminder,
                        onChanged: (val) {
                          setModalState(() {
                            hasReminder = val;
                            if (val && reminderTime == null) {
                              // Varsayılan olarak etkinlik zamanından 15 dk öncesini ayarla
                              final eventDateTime = DateTime(
                                selectedDate.year,
                                selectedDate.month,
                                selectedDate.day,
                                selectedTime.hour,
                                selectedTime.minute,
                              );
                              reminderTime = eventDateTime.subtract(const Duration(minutes: 15));
                            }
                          });
                        },
                      ),
                      if (hasReminder && reminderTime != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: InkWell(
                            onTap: () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate: reminderTime!,
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(const Duration(days: 365)),
                              );
                              if (pickedDate != null) {
                                final pickedTime = await showTimePicker(
                                  context: context,
                                  initialTime: TimeOfDay.fromDateTime(reminderTime!),
                                );
                                if (pickedTime != null) {
                                  setModalState(() {
                                    reminderTime = DateTime(
                                      pickedDate.year,
                                      pickedDate.month,
                                      pickedDate.day,
                                      pickedTime.hour,
                                      pickedTime.minute,
                                    );
                                  });
                                }
                              }
                            },
                            child: Row(
                              children: [
                                const Icon(Icons.alarm, color: Colors.blue),
                                const SizedBox(width: 8),
                                Text(
                                  _formatDateTime(reminderTime),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.blue,
                                  ),
                                ),
                                const Spacer(),
                                const Icon(Icons.edit, size: 16, color: Colors.grey),
                              ],
                            ),
                          ),
                        ),
                      if (hasReminder) const SizedBox(height: 8),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _saveEvent(
                      isEditMode: isEditMode,
                      existingAjanda: ajanda,
                      title: titleController.text,
                      description: descriptionController.text,
                      selectedDate: selectedDate,
                      selectedTime: selectedTime,
                      category: selectedCategory,
                      hasReminder: hasReminder,
                      reminderTime: reminderTime,
                    ),
                    icon: Icon(isEditMode ? Icons.check : Icons.save),
                    label: Text(isEditMode ? 'Güncelle' : 'Kaydet'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: isEditMode ? Colors.orange : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveEvent({
    required bool isEditMode,
    AjandaModel? existingAjanda,
    required String title,
    required String description,
    required DateTime selectedDate,
    required TimeOfDay selectedTime,
    required String category,
    required bool hasReminder,
    DateTime? reminderTime,
  }) async {
    if (title.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen bir başlık girin')),
      );
      return;
    }

    final eventDateTime = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );

    if (isEditMode && existingAjanda != null) {
      final index = _ajandaList.indexWhere((item) => item.id == existingAjanda.id);
      if (index != -1) {
        setState(() {
          _ajandaList[index] = AjandaModel(
            id: existingAjanda.id,
            firmaId: existingAjanda.firmaId,
            baslik: title.trim(),
            aciklama: description.trim().isEmpty ? null : description.trim(),
            baslangicTarihi: eventDateTime,
            bitisTarihi: eventDateTime.add(const Duration(hours: 1)),
            tumGun: existingAjanda.tumGun,
            hatirlatma: hasReminder,
            hatirlatmaDakika: existingAjanda.hatirlatmaDakika,
            renk: existingAjanda.renk,
            tekrar: existingAjanda.tekrar,
            tekrarTipi: existingAjanda.tekrarTipi,
            aktif: existingAjanda.aktif,
            olusturanKullaniciId: existingAjanda.olusturanKullaniciId,
            olusturmaTarihi: existingAjanda.olusturmaTarihi,
            kategori: category,
            hatirlaticiVar: hasReminder,
            hatirlaticiZamani: reminderTime,
          );
          _updateDataSource(); // Her iki sekme için güncelle
        });
        
        // Bildirim Ayarla
        if (hasReminder && reminderTime != null) {
          await _scheduleNotification(existingAjanda.id!, title, reminderTime);
        } else {
          await _cancelNotification(existingAjanda.id!);
        }

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✏️ "$title" güncellendi! ${hasReminder ? "🔔" : ""}'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } else {
      final newId = _nextId++;
      final newEvent = AjandaModel(
        id: newId,
        firmaId: 1,
        baslik: title.trim(),
        aciklama: description.trim().isEmpty ? null : description.trim(),
        baslangicTarihi: eventDateTime,
        bitisTarihi: eventDateTime.add(const Duration(hours: 1)),
        tumGun: false,
        hatirlatma: hasReminder,
        hatirlatmaDakika: 30,
        renk: _getRandomColor(),
        aktif: true,
        olusturanKullaniciId: 1,
        olusturmaTarihi: DateTime.now(),
        kategori: category,
        hatirlaticiVar: hasReminder,
        hatirlaticiZamani: reminderTime,
      );

      setState(() {
        _ajandaList.add(newEvent);
        _updateDataSource(); // Her iki sekme için güncelle
      });

      // Bildirim Ayarla
      if (hasReminder && reminderTime != null) {
        _scheduleNotification(newId, title, reminderTime);
      }

      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ "$title" eklendi! ${hasReminder ? "🔔" : ""}'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  String _getRandomColor() {
    final colors = [
      '#4CAF50', '#2196F3', '#FF5722', '#9C27B0', 
      '#FFC107', '#00BCD4', '#E91E63', '#3F51B5'
    ];
    return colors[DateTime.now().millisecond % colors.length];
  }

  // ============================================================
  // ETKİNLİK DETAY BOTTOM SHEET
  // ============================================================
  void _showEventDetails(AjandaModel ajanda) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                ajanda.baslik ?? 'Başlıksız',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.access_time, size: 20, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text(
                    ajanda.tumGun == true 
                        ? 'Tüm Gün'
                        : '${_formatDateTime(ajanda.baslangicTarihi)} - ${_formatDateTime(ajanda.bitisTarihi)}',
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
              if (ajanda.aciklama != null && ajanda.aciklama!.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                Text(
                  ajanda.aciklama!,
                  style: TextStyle(fontSize: 15, color: Colors.grey[700]),
                ),
              ],
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showAjandaForm(ajanda: ajanda);
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text('Düzenle'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final removedTitle = ajanda.baslik;
                        setState(() {
                          _ajandaList.removeWhere((item) => item.id == ajanda.id);
                          _updateDataSource(); // Her iki sekme için güncelle
                        });
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('✅ "$removedTitle" tamamlandı!'),
                            backgroundColor: Colors.green,
                            action: SnackBarAction(
                              label: 'Geri Al',
                              textColor: Colors.white,
                              onPressed: () {
                                setState(() {
                                  _ajandaList.add(ajanda);
                                  _updateDataSource();
                                });
                              },
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.check),
                      label: const Text('Tamamla'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return '--:--';
    return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  // ============================================================
  // BÖLÜM 4: BİLDİRİM YÖNETİMİ
  // ============================================================
  Future<void> _scheduleNotification(int id, String title, DateTime scheduledTime) async {
    // Geçmiş zamana bildirim kurulamaz
    if (scheduledTime.isBefore(DateTime.now())) return;

    await flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      'Hatırlatıcı: $title',
      'Etkinlik zamanı geldi!',
      tz.TZDateTime.from(scheduledTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'ajanda_hatirlatici',
          'Ajanda Hatırlatıcıları',
          channelDescription: 'Ajanda etkinlikleri için hatırlatmalar',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dateAndTime,
    );
  }

  Future<void> _cancelNotification(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id);
  }

  // ============================================================
  // POMODORO SAYACI
  // ============================================================
  void _showPomodoroDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final dakika = _pomodoroSaniye ~/ 60;
          final saniye = _pomodoroSaniye % 60;
          final yuzde = 1.0 - (_pomodoroSaniye / (25 * 60));

          // Ses seviyesi değişkeni (StatefulBuilder içinde güncellenir)
          double sesSeviyesi = _pomodoroPlayer.volume;

          return AlertDialog(
            backgroundColor: _isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                const Icon(Icons.timer, color: Colors.teal),
                const SizedBox(width: 8),
                Text(
                  'Pomodoro Sayacı',
                  style: TextStyle(
                    color: _isDarkMode ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 16),
                CircularPercentIndicator(
                  radius: 100.0,
                  lineWidth: 12.0,
                  percent: yuzde.clamp(0.0, 1.0),
                  center: Text(
                    '${dakika.toString().padLeft(2, '0')}:${saniye.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: _isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                  progressColor: Colors.teal,
                  backgroundColor: _isDarkMode ? Colors.grey[700]! : Colors.grey[300]!,
                  circularStrokeCap: CircularStrokeCap.round,
                  animation: false,
                ),
                const SizedBox(height: 24),
                // Başlat / Durdur / Sıfırla Butonları
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        if (_pomodoroCalisiyor) {
                          _pomodoroTimer?.cancel();
                          setState(() => _pomodoroCalisiyor = false);
                          setDialogState(() {});
                        } else {
                          setState(() => _pomodoroCalisiyor = true);
                          _pomodoroTimer = Timer.periodic(
                            const Duration(seconds: 1),
                            (timer) {
                              if (_pomodoroSaniye > 0) {
                                setState(() => _pomodoroSaniye--);
                                setDialogState(() {});
                              } else {
                                timer.cancel();
                                setState(() => _pomodoroCalisiyor = false);
                                setDialogState(() {});
                                _pomodoroSureDolduBildirimi();
                              }
                            },
                          );
                          setDialogState(() {});
                        }
                      },
                      icon: Icon(_pomodoroCalisiyor ? Icons.pause : Icons.play_arrow),
                      label: Text(_pomodoroCalisiyor ? 'Durdur' : 'Başlat'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _pomodoroCalisiyor ? Colors.orange : Colors.teal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () {
                        _pomodoroTimer?.cancel();
                        setState(() {
                          _pomodoroSaniye = 25 * 60;
                          _pomodoroCalisiyor = false;
                        });
                        setDialogState(() {});
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Sıfırla'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.grey,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // ============================================
                // 🎵 Ortam Sesleri Butonları
                // ============================================
                Text(
                  '🎵 Ortam Sesi',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _isDarkMode ? Colors.white70 : Colors.black54,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // 🌧️ Yağmur
                    _buildSesButonu(
                      emoji: '🌧️',
                      label: 'Yağmur',
                      url: 'https://actions.google.com/sounds/v1/weather/rain_heavy_loud.ogg',
                      setDialogState: setDialogState,
                    ),
                    const SizedBox(width: 12),
                    // 🔥 Ateş
                    _buildSesButonu(
                      emoji: '🔥',
                      label: 'Ateş',
                      url: 'https://actions.google.com/sounds/v1/ambiences/fire.ogg',
                      setDialogState: setDialogState,
                    ),
                    const SizedBox(width: 12),
                    // 🐦 Kuş / Doğa
                    _buildSesButonu(
                      emoji: '🐦',
                      label: 'Doğa',
                      url: 'https://actions.google.com/sounds/v1/animals/june_songbirds.ogg',
                      setDialogState: setDialogState,
                    ),
                    const SizedBox(width: 12),
                    // 🔇 Sesi Kapat
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            _pomodoroPlayer.stop();
                            setDialogState(() {});
                          },
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: _isDarkMode ? Colors.grey[800] : Colors.grey[200],
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.grey.withOpacity(0.3),
                              ),
                            ),
                            child: const Center(
                              child: Text('🔇', style: TextStyle(fontSize: 22)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Kapat',
                          style: TextStyle(
                            fontSize: 11,
                            color: _isDarkMode ? Colors.white54 : Colors.black45,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // ============================================
                // 🎚️ Ses Seviyesi Slider
                // ============================================
                Row(
                  children: [
                    Icon(
                      Icons.volume_up,
                      color: _isDarkMode ? Colors.white70 : Colors.black54,
                      size: 22,
                    ),
                    Expanded(
                      child: Slider(
                        value: sesSeviyesi,
                        min: 0,
                        max: 1,
                        activeColor: Colors.teal,
                        inactiveColor: _isDarkMode ? Colors.grey[700] : Colors.grey[300],
                        onChanged: (yeniDeger) {
                          setDialogState(() {
                            sesSeviyesi = yeniDeger;
                          });
                          _pomodoroPlayer.setVolume(yeniDeger);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  _pomodoroPlayer.stop();
                  Navigator.pop(dialogContext);
                },
                child: const Text('Kapat'),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Ortam sesi butonu oluşturucu
  Widget _buildSesButonu({
    required String emoji,
    required String label,
    required String url,
    required void Function(void Function()) setDialogState,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            await _pomodoroPlayer.stop();
            await _pomodoroPlayer.play(UrlSource(url));
            setDialogState(() {});
          },
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _isDarkMode ? Colors.grey[800] : Colors.grey[200],
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.teal.withOpacity(0.4),
              ),
            ),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 22)),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: _isDarkMode ? Colors.white54 : Colors.black45,
          ),
        ),
      ],
    );
  }

  Future<void> _pomodoroSureDolduBildirimi() async {
    await flutterLocalNotificationsPlugin.show(
      99999, // Özel bir ID
      '🍅 Pomodoro Tamamlandı!',
      'Tebrikler! 25 dakikalık odaklanma süresi doldu. Mola zamanı!',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'pomodoro_kanal',
          'Pomodoro Bildirimleri',
          channelDescription: 'Pomodoro sayacı bildirimleri',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
    );
  }

  // ============================================================
  // İSTATİSTİK GRAFİĞİ (PIE CHART)
  // ============================================================
  void _showIstatistikDialog() {
    // Kategorilere göre grupla
    final Map<String, int> kategoriSayilari = {};
    for (final etkinlik in _ajandaList) {
      final kat = etkinlik.kategori ?? 'Belirtilmemiş';
      kategoriSayilari[kat] = (kategoriSayilari[kat] ?? 0) + 1;
    }

    // Renkler
    final renkler = [
      Colors.blue, Colors.green, Colors.orange, Colors.red,
      Colors.purple, Colors.teal, Colors.pink, Colors.indigo,
      Colors.amber, Colors.cyan,
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: _isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.85,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Başlık
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    const Icon(Icons.pie_chart, color: Colors.purple, size: 28),
                    const SizedBox(width: 8),
                    Text(
                      'İstatistikler',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: _isDarkMode ? Colors.white : Colors.black87,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Toplam ${_ajandaList.length} etkinlik',
                  style: TextStyle(
                    color: _isDarkMode ? Colors.grey[400] : Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
                const Divider(height: 32),

                // Grafik veya Boş Mesaj
                if (_ajandaList.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Column(
                        children: [
                          Icon(Icons.bar_chart, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            'Henüz veri yok',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey[500],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  // Pasta Grafik
                  SizedBox(
                    height: 200,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: 40,
                        sections: kategoriSayilari.entries.toList().asMap().entries.map((entry) {
                          final index = entry.key;
                          final kategori = entry.value;
                          final renk = renkler[index % renkler.length];
                          final yuzde = (kategori.value / _ajandaList.length * 100);
                          return PieChartSectionData(
                            color: renk,
                            value: kategori.value.toDouble(),
                            title: '${yuzde.toStringAsFixed(0)}%',
                            radius: 60,
                            titleStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Lejant
                  Text(
                    'Kategoriler',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...kategoriSayilari.entries.toList().asMap().entries.map((entry) {
                    final index = entry.key;
                    final kategori = entry.value;
                    final renk = renkler[index % renkler.length];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: renk,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              kategori.key,
                              style: TextStyle(
                                fontSize: 14,
                                color: _isDarkMode ? Colors.white : Colors.black87,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: renk.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${kategori.value}',
                              style: TextStyle(
                                color: renk,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
  // ============================================================
  // TEMA AYARLARI PANELİ
  // ============================================================
  void _showThemeSettings(BuildContext context) {
    final renkler = <Map<String, dynamic>>[
      {'ad': 'Mavi', 'renk': Colors.blue},
      {'ad': 'Mor', 'renk': Colors.deepPurple},
      {'ad': 'Turuncu', 'renk': Colors.orange},
      {'ad': 'Yeşil', 'renk': Colors.green},
      {'ad': 'Kırmızı', 'renk': Colors.red},
      {'ad': 'Pembe', 'renk': Colors.pink},
      {'ad': 'Cyan', 'renk': Colors.teal},
      {'ad': 'İndigo', 'renk': Colors.indigo},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: _isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Sürükleme tutamağı
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(
              children: [
                const Icon(Icons.palette, size: 28),
                const SizedBox(width: 10),
                Text(
                  'Tema Rengini Seç ',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _isDarkMode ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Seçtiğiniz renk tüm uygulamaya uygulanacak ve kaydedilecek.',
              style: TextStyle(
                color: _isDarkMode ? Colors.white60 : Colors.grey[600],
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              alignment: WrapAlignment.center,
              children: renkler.map((item) {
                final Color renk = item['renk'] as Color;
                final String ad = item['ad'] as String;
                final secili = temaRengi.value == renk;
                return GestureDetector(
                  onTap: () async {
                    temaRengi.value = renk;
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setInt('temaRengi', renk.value);
                    if (context.mounted) Navigator.pop(context);
                    setState(() {});
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: renk,
                          shape: BoxShape.circle,
                          border: secili
                              ? Border.all(color: Colors.white, width: 3)
                              : null,
                          boxShadow: [
                            BoxShadow(
                              color: renk.withOpacity(secili ? 0.6 : 0.3),
                              blurRadius: secili ? 12 : 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: secili
                            ? const Icon(Icons.check, color: Colors.white, size: 28)
                            : null,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ad,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: secili ? FontWeight.bold : FontWeight.normal,
                          color: _isDarkMode ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _AjandaDataSource extends CalendarDataSource {
  _AjandaDataSource(List<AjandaModel> source) {
    appointments = source;
  }

  @override
  DateTime getStartTime(int index) => _getAjandaData(index).baslangicTarihi ?? DateTime.now();

  @override
  DateTime getEndTime(int index) => 
      _getAjandaData(index).bitisTarihi ?? 
      _getAjandaData(index).baslangicTarihi?.add(const Duration(hours: 1)) ?? 
      DateTime.now().add(const Duration(hours: 1));

  @override
  String getSubject(int index) {
    final ajanda = _getAjandaData(index);
    final baslik = ajanda.baslik ?? 'Başlıksız';
    // Tamamlanan etkinlikler için işaret ekle
    if (ajanda.isCompleted) {
      return '✓ $baslik';
    }
    return baslik;
  }

  @override
  Color getColor(int index) {
    final ajanda = _getAjandaData(index);
    // Tamamlanan etkinlikler gri renkte
    if (ajanda.isCompleted) {
      return Colors.grey;
    }
    return _parseColor(ajanda.renk);
  }

  @override
  bool isAllDay(int index) => _getAjandaData(index).tumGun ?? false;

  AjandaModel _getAjandaData(int index) => appointments![index] as AjandaModel;

  Color _parseColor(String? hexString) {
    if (hexString == null || hexString.isEmpty) return Colors.blue;
    try {
      var hex = hexString.replaceAll("#", "");
      if (hex.length == 6) hex = "FF$hex";
      return Color(int.parse(hex, radix: 16));
    } catch (e) {
      return Colors.blue;
    }
  }
}
