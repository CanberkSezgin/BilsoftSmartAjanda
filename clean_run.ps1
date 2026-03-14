# Flutter Project Clean & Run Script
# Bu script kilitli dosyalar sorununu çözmek ve projeyi özel parametrelerle başlatmak için tasarlanmıştır.

Write-Host "--- Flutter Projesi Temizleme ve Başlatma Aracı ---" -ForegroundColor Cyan

# 1. ADIM: Bekleyen dart ve flutter işlemlerini sonlandır
# Bu, "A program may still be using a file" hatasını önlemek için kritiktir.
Write-Host "----------------------------------------------------------------"
Write-Host "1. Kilitli Dart/Flutter işlemleri kontrol ediliyor ve durduruluyor..." -ForegroundColor Yellow
try {
    $processes = Get-Process -Name "dart", "flutter" -ErrorAction SilentlyContinue
    if ($processes) {
        $processes | Stop-Process -Force
        Write-Host "   -> Açık kalan işlemciler sonlandırıldı." -ForegroundColor Green
    } else {
        Write-Host "   -> Bekleyen kilitli işlem bulunamadı (Temiz)." -ForegroundColor Gray
    }
} catch {
    Write-Host "   -> İşlem sonlandırma uyarısı (Önemli değil)." -ForegroundColor Gray
}

# Dosya kilitlerinin Windows tarafından serbest bırakılması için kısa bir bekleme
Start-Sleep -Seconds 1

# 2. ADIM: İnatçı Klasörleri Zorla Sil
# Flutter clean bazen yetersiz kalabilir, bu yüzden manuel silme yapıyoruz.
Write-Host "----------------------------------------------------------------"
Write-Host "2. Geçici klasörler zorla temizleniyor..." -ForegroundColor Yellow

# Silinecek klasörlerin listesi
$foldersToDelete = @(
    ".dart_tool",
    "build",
    "linux/flutter/ephemeral",
    "windows/flutter/ephemeral", 
    ".pub-cache" # İsteğe bağlı, bazen gerekebilir ama şimdilik sadece proje içi
)

foreach ($folder in $foldersToDelete) {
    if (Test-Path $folder) {
        Write-Host "   Siliniyor: $folder ..." -NoNewline
        try {
            # Powershell Remove-Item bazen derin klasörlerde kilitlenebilir, cmd ile rmdir daha sert bir yöntemdir.
            # Önce powershell ile deneyelim
            Remove-Item -Path $folder -Recurse -Force -ErrorAction Stop
            Write-Host " [OK]" -ForegroundColor Green
        } catch {
            Write-Host " [Powershell Başarısız, CMD deneniyor]" -ForegroundColor Red
            # Yedek yöntem: CMD komutu ile zorla silme
            $folderWin = $folder -replace '/', '\'
            cmd.exe /c "rmdir /s /q $folderWin"
            if (!(Test-Path $folder)) {
                Write-Host "   -> CMD ile başarıyla silindi." -ForegroundColor Green
            } else {
                Write-Host "   -> HATA: $folder tamamen silinemedi. Bir program (VS Code vb.) dosyayı tutuyor olabilir." -ForegroundColor Red
            }
        }
    }
}

# 3. ADIM: Flutter Clean
Write-Host "----------------------------------------------------------------"
Write-Host "3. Standart 'flutter clean' komutu çalıştırılıyor..." -ForegroundColor Yellow
flutter clean
if ($LASTEXITCODE -eq 0) {
    Write-Host "   -> Clean işlemi başarılı." -ForegroundColor Green
} else {
    Write-Host "   -> Uyarı: Flutter clean hata verdi (ama klasörleri zaten elle sildik, devam ediliyor)." -ForegroundColor DarkYellow
}

# 4. ADIM: Pub Get
Write-Host "----------------------------------------------------------------"
Write-Host "4. 'flutter pub get' ile paketler indiriliyor..." -ForegroundColor Yellow
flutter pub get

if ($LASTEXITCODE -ne 0) {
    Write-Host "----------------------------------------------------------------"
    Write-Host "HATA: 'flutter pub get' başarısız oldu. Lütfen internet bağlantınızı veya pubspec.yaml dosyanızı kontrol edin." -ForegroundColor Red
    Write-Host "İşlem durduruldu."
    exit
}

# 5. ADIM: Projeyi Başlat
Write-Host "----------------------------------------------------------------"
Write-Host "5. Proje Chrome'da başlatılıyor..." -ForegroundColor Cyan
Write-Host "   Mod: html renderer"
Write-Host "   Flag: --disable-web-security (CORS hatalarını aşmak için)" -ForegroundColor Magenta
Write-Host "----------------------------------------------------------------"

# Çalıştırma komutu
flutter run -d chrome --web-browser-flag "--disable-web-security"
