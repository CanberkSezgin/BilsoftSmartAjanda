import 'package:flutter/material.dart';
import '../data/models/ajanda_model.dart';

class AjandaCard extends StatelessWidget {
  final AjandaModel ajanda;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onComplete;

  const AjandaCard({
    super.key,
    required this.ajanda,
    this.onTap,
    this.onDelete,
    this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    // Gece modu kontrolü
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    
    // Renk ayarlaması - gece modunda renkleri karart
    final baseColor = _parseColor(ajanda.renk);
    final color = isDarkMode ? _darkenColor(baseColor, 0.3) : baseColor;
    
    final startTime = ajanda.baslangicTarihi;
    final isAllDay = ajanda.tumGun ?? false;
    final isCompleted = ajanda.isCompleted;

    return Dismissible(
      key: Key('ajanda_${ajanda.id}'),
      // Sola kaydır = Sil
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.green,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white, size: 28),
            SizedBox(width: 8),
            Text('Tamamla', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      // Sağa kaydır = Tamamla  
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('Sil', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            SizedBox(width: 8),
            Icon(Icons.delete, color: Colors.white, size: 28),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          // Sağa kaydır = Tamamla
          onComplete?.call();
          return false; // Kartı silme, sadece tamamla
        } else if (direction == DismissDirection.endToStart) {
          // Sola kaydır = Sil
          return true; // Kartı sil
        }
        return false;
      },
      onDismissed: (direction) {
        if (direction == DismissDirection.endToStart) {
          onDelete?.call();
        }
      },
      child: Opacity(
        opacity: isCompleted ? 0.5 : 1.0,
        child: Card(
          elevation: isCompleted ? 1 : 4,
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: IntrinsicHeight(
              child: Stack(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Left colored strip
                      Container(
                        width: 6,
                        decoration: BoxDecoration(
                          color: isCompleted ? Colors.grey : color,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(12),
                            bottomLeft: Radius.circular(12),
                          ),
                        ),
                      ),
                      
                      // Time section
                      Container(
                        width: 60,
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isAllDay)
                              Text(
                                'Tüm\nGün',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: isCompleted ? Colors.grey : Colors.grey,
                                ),
                              )
                            else if (startTime != null) ...[
                              Text(
                                _formatTime(startTime),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  decoration: isCompleted ? TextDecoration.lineThrough : null,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatDate(startTime),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ] else
                              const Text(
                                '--:--',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                          ],
                        ),
                      ),

                      // Vertical divider
                      Container(
                        width: 1,
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        color: Colors.grey[300],
                      ),

                      // Content section
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Title
                              Text(
                                ajanda.baslik ?? 'Başlıksız',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  decoration: isCompleted ? TextDecoration.lineThrough : null,
                                  color: isCompleted ? Colors.grey : null,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (ajanda.aciklama != null && ajanda.aciklama!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  ajanda.aciklama!,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[600],
                                    decoration: isCompleted ? TextDecoration.lineThrough : null,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              // Reminder indicator
                              if (ajanda.hatirlatma == true && !isCompleted) ...[
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.notifications_active,
                                      size: 14,
                                      color: Colors.orange[700],
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _formatReminder(ajanda.hatirlatmaDakika),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.orange[700],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      // Arrow indicator or completed icon
                      Container(
                        padding: const EdgeInsets.only(right: 8),
                        child: Icon(
                          isCompleted ? Icons.check_circle : Icons.chevron_right,
                          color: isCompleted ? Colors.green : Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime date) {
    final months = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
    return '${date.day} ${months[date.month - 1]}';
  }

  String _formatReminder(int? minutes) {
    if (minutes == null) return 'Hatırlatma';
    if (minutes < 60) return '$minutes dk önce';
    if (minutes < 1440) return '${minutes ~/ 60} saat önce';
    return '${minutes ~/ 1440} gün önce';
  }

  Color _parseColor(String? hexString) {
    if (hexString == null || hexString.isEmpty) {
      return Colors.blue;
    }
    try {
      var hex = hexString.replaceAll("#", "");
      if (hex.length == 6) {
        hex = "FF$hex";
      }
      return Color(int.parse(hex, radix: 16));
    } catch (e) {
      return Colors.blue;
    }
  }

  // Rengi karartma fonksiyonu (gece modu için)
  Color _darkenColor(Color color, double amount) {
    assert(amount >= 0 && amount <= 1);
    final hsl = HSLColor.fromColor(color);
    final darkened = hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0));
    return darkened.toColor();
  }
}
