// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ajanda_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AjandaModel _$AjandaModelFromJson(Map<String, dynamic> json) => AjandaModel(
      id: (json['id'] as num?)?.toInt(),
      firmaId: (json['firmaId'] as num?)?.toInt(),
      baslik: json['baslik'] as String?,
      aciklama: json['aciklama'] as String?,
      baslangicTarihi: json['baslangicTarihi'] == null
          ? null
          : DateTime.parse(json['baslangicTarihi'] as String),
      bitisTarihi: json['bitisTarihi'] == null
          ? null
          : DateTime.parse(json['bitisTarihi'] as String),
      tumGun: json['tumGun'] as bool?,
      hatirlatma: json['hatirlatma'] as bool?,
      hatirlatmaDakika: (json['hatirlatmaDakika'] as num?)?.toInt(),
      renk: json['renk'] as String?,
      tekrar: json['tekrar'] as bool?,
      tekrarTipi: (json['tekrarTipi'] as num?)?.toInt(),
      aktif: json['aktif'] as bool?,
      olusturanKullaniciId: (json['olusturanKullaniciId'] as num?)?.toInt(),
      olusturmaTarihi: json['olusturmaTarihi'] == null
          ? null
          : DateTime.parse(json['olusturmaTarihi'] as String),
      isCompleted: json['isCompleted'] as bool? ?? false,
      kategori: json['kategori'] as String? ?? 'Genel',
      hatirlaticiVar: json['hatirlaticiVar'] as bool? ?? false,
      hatirlaticiZamani: json['hatirlaticiZamani'] == null
          ? null
          : DateTime.parse(json['hatirlaticiZamani'] as String),
    );

Map<String, dynamic> _$AjandaModelToJson(AjandaModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'firmaId': instance.firmaId,
      'baslik': instance.baslik,
      'aciklama': instance.aciklama,
      'baslangicTarihi': instance.baslangicTarihi?.toIso8601String(),
      'bitisTarihi': instance.bitisTarihi?.toIso8601String(),
      'tumGun': instance.tumGun,
      'hatirlatma': instance.hatirlatma,
      'hatirlatmaDakika': instance.hatirlatmaDakika,
      'renk': instance.renk,
      'tekrar': instance.tekrar,
      'tekrarTipi': instance.tekrarTipi,
      'aktif': instance.aktif,
      'olusturanKullaniciId': instance.olusturanKullaniciId,
      'olusturmaTarihi': instance.olusturmaTarihi?.toIso8601String(),
      'isCompleted': instance.isCompleted,
      'kategori': instance.kategori,
      'hatirlaticiVar': instance.hatirlaticiVar,
      'hatirlaticiZamani': instance.hatirlaticiZamani?.toIso8601String(),
    };
