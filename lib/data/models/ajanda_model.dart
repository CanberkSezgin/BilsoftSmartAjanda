import 'package:json_annotation/json_annotation.dart';

part 'ajanda_model.g.dart';

@JsonSerializable()
class AjandaModel {
  int? id;
  int? firmaId;
  String? baslik;
  String? aciklama;
  DateTime? baslangicTarihi;
  DateTime? bitisTarihi;
  bool? tumGun;
  bool? hatirlatma;
  int? hatirlatmaDakika;
  String? renk;
  bool? tekrar;
  int? tekrarTipi;
  bool? aktif;
  int? olusturanKullaniciId;
  DateTime? olusturmaTarihi;
  bool isCompleted; // Tamamlandı mı?
  String kategori; // Kategori
  bool hatirlaticiVar; // Hatırlatıcı var mı?
  DateTime? hatirlaticiZamani; // Hatırlatıcı zamanı

  AjandaModel({
    this.id,
    this.firmaId,
    this.baslik,
    this.aciklama,
    this.baslangicTarihi,
    this.bitisTarihi,
    this.tumGun,
    this.hatirlatma,
    this.hatirlatmaDakika,
    this.renk,
    this.tekrar,
    this.tekrarTipi,
    this.aktif,
    this.olusturanKullaniciId,
    this.olusturmaTarihi,
    this.isCompleted = false,
    this.kategori = 'Genel',
    this.hatirlaticiVar = false,
    this.hatirlaticiZamani,
  });

  factory AjandaModel.fromJson(Map<String, dynamic> json) => _$AjandaModelFromJson(json);
  Map<String, dynamic> toJson() => _$AjandaModelToJson(this);
}
