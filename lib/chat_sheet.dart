import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'ai_service.dart';
import 'data/models/ajanda_model.dart';

class ChatMesaj {
  final String icerik;
  final bool kullaniciMi;
  bool yukleniyor;

  ChatMesaj({
    required this.icerik,
    required this.kullaniciMi,
    this.yukleniyor = false,
  });
}

class ChatSheet extends StatefulWidget {
  final List<AjandaModel> gorevler;

  const ChatSheet({super.key, required this.gorevler});

  @override
  State<ChatSheet> createState() => _ChatSheetState();
}

class _ChatSheetState extends State<ChatSheet> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AiService _aiService = AiService();
  final List<ChatMesaj> _mesajlar = [];
  bool _gonderiliyor = false;

  // Speech-to-Text
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _speechEnabled = false;

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  void _initSpeech() async {
    _speechEnabled = await _speech.initialize(
      onError: (error) {
        setState(() => _isListening = false);
      },
      onStatus: (status) {
        if (status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
    );
    setState(() {});
  }

  void _listen() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
    } else if (_speechEnabled) {
      setState(() => _isListening = true);
      await _speech.listen(
        onResult: (result) {
          setState(() {
            _controller.text = result.recognizedWords;
            _controller.selection = TextSelection.fromPosition(
              TextPosition(offset: _controller.text.length),
            );
          });
        },
        localeId: 'tr_TR',
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _speech.stop();
    super.dispose();
  }

  void _scrollEnAlt() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // Görev listesini okunabilir metne çevir
  String _ajandaMetniOlustur() {
    if (widget.gorevler.isEmpty) return 'Ajandada henüz görev yok.';

    final buffer = StringBuffer();
    for (final gorev in widget.gorevler) {
      final tarih = gorev.baslangicTarihi != null
          ? '${gorev.baslangicTarihi!.day.toString().padLeft(2, '0')}.${gorev.baslangicTarihi!.month.toString().padLeft(2, '0')}.${gorev.baslangicTarihi!.year} ${gorev.baslangicTarihi!.hour.toString().padLeft(2, '0')}:${gorev.baslangicTarihi!.minute.toString().padLeft(2, '0')}'
          : 'Tarih yok';
      final durum = gorev.isCompleted ? 'Yapıldı' : 'Yapılmadı';
      final kategori = gorev.kategori ?? '';
      buffer.writeln('- [$tarih] ${gorev.baslik ?? 'Başlıksız'} (Kategori: $kategori, Durum: $durum)');
    }
    return buffer.toString();
  }

  // Akıllı prompt oluştur (kullanıcı bunu görmez)
  String _akillipromptOlustur(String kullaniciMesaji) {
    final ajandaMetni = _ajandaMetniOlustur();
    return '''
Sistem Bilgisi: Sen 'Canberk'in kişisel ajanda asistanısın. Türkçe cevap ver. Yardımsever, kısa ve net ol.
İşte kullanıcının güncel ajanda listesi:
$ajandaMetni

Kullanıcının Sorusu: $kullaniciMesaji''';
  }

  Future<void> _mesajGonder() async {
    final mesaj = _controller.text.trim();
    if (mesaj.isEmpty || _gonderiliyor) return;

    _controller.clear();

    setState(() {
      // Ekranda sadece kullanıcının kısa mesajını göster
      _mesajlar.add(ChatMesaj(icerik: mesaj, kullaniciMi: true));
      _mesajlar.add(ChatMesaj(
        icerik: 'Yazıyor...',
        kullaniciMi: false,
        yukleniyor: true,
      ));
      _gonderiliyor = true;
    });
    _scrollEnAlt();

    // API'ye gizlice ajanda bağlamıyla zenginleştirilmiş promptu gönder
    final akilliprompt = _akillipromptOlustur(mesaj);
    final cevap = await _aiService.mesajGonder(akilliprompt);

    setState(() {
      // "Yazıyor..." mesajını cevapla değiştir
      final yukleniyorIndex =
          _mesajlar.lastIndexWhere((m) => m.yukleniyor);
      if (yukleniyorIndex != -1) {
        _mesajlar[yukleniyorIndex] = ChatMesaj(
          icerik: cevap,
          kullaniciMi: false,
        );
      }
      _gonderiliyor = false;
    });
    _scrollEnAlt();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Üst Çubuk
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.deepPurple,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(
              children: [
                const Icon(Icons.smart_toy, color: Colors.white, size: 24),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'AI Asistan',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Mesaj Listesi
          Expanded(
            child: _mesajlar.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chat_bubble_outline,
                            size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'Merhaba! Size nasıl yardımcı olabilirim?',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _mesajlar.length,
                    itemBuilder: (context, index) {
                      final mesaj = _mesajlar[index];
                      return _buildMesajBalonu(mesaj);
                    },
                  ),
          ),

          // Yazma Alanı
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: _controller,
                        decoration: const InputDecoration(
                          hintText: 'Bir mesaj yazın...',
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _mesajGonder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  // Mikrofon Butonu
                  Container(
                    decoration: BoxDecoration(
                      color: _isListening ? Colors.red : Colors.grey[300],
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(
                        _isListening ? Icons.mic : Icons.mic_none,
                        color: _isListening ? Colors.white : Colors.grey[700],
                        size: 20,
                      ),
                      onPressed: _listen,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.deepPurple,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: _gonderiliyor
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send, color: Colors.white,
                              size: 20),
                      onPressed: _gonderiliyor ? null : _mesajGonder,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMesajBalonu(ChatMesaj mesaj) {
    final kullaniciMi = mesaj.kullaniciMi;
    return Align(
      alignment: kullaniciMi ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: kullaniciMi ? Colors.blue[600] : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(kullaniciMi ? 18 : 4),
            bottomRight: Radius.circular(kullaniciMi ? 4 : 18),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: mesaj.yukleniyor
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Yazıyor...',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              )
            : SelectableText(
                mesaj.icerik,
                style: TextStyle(
                  color: kullaniciMi ? Colors.white : Colors.black87,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
      ),
    );
  }
}
