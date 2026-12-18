# Roomie kurulumu • Windows ve Android Studio

## 1. Projeyi aç

1. ZIP dosyasını çıkar. İçindeki roomie klasöründe pubspec.yaml, lib, android ve ios aynı seviyede olmalı.
2. GitHub deposunu bilgisayara klonladıysan, roomie klasörünün **içindekileri** deponun ana dizinine kopyala. .git klasörünü koru. Var olan README veya .gitignore dosyalarını önce karşılaştır. Yeni Flutter projesi oluşturman gerekmiyor.
3. VS Code → File → Open Folder ile pubspec.yaml bulunan klasörü aç.
4. Android Studio → Device Manager ile Android 7.0 (API 24) veya üstü bir emülatör başlat. Android SDK 36 ve JDK 17 veya uyumlu daha yeni bir JDK kurulu olmalı. Gerçek Android telefonda USB hata ayıklamayı açıp bilgisayarı onaylayabilirsin.
5. VS Code → Terminal → New Terminal bölümünde sırayla çalıştır.

    flutter doctor -v
    flutter devices
    flutter pub get
    flutter analyze
    flutter test
    flutter run

Birden çok cihaz listelenirse Android cihazını seç. Windows veya Chrome hedefini seçme. İlk derlemede paketler ve Gradle indirilebilir. Windows bağlantı izinleriyle ilgili symlink hatası alırsan Ayarlar → Geliştiriciler için → Geliştirici Modu seçeneğini kontrol et.

## 2. İlk deneme

**On device → Try a sample household → Skip tour** ile başla. Gerçek bir Firebase projesi gerekmez.

- Evi yatay sürükle ve eve dokun. Tasks ekranındaki bir oda etiketine dokun, aşağı kaydır ve Weekly room assignee alanından Maya’yı seç.
- Shopping ekranında süt ekle. Ürünün yanındaki daireye dokunarak alacak kişiyi değiştir.
- Calendar bölümünde bir gün seçip + ile ziyaret oluştur. Çöp kutusuyla kaldır.
- Together içinde konu aç, oy değiştir, yorum ekle ve Resolve ile kapat.
- Expenses içinde tutar gir, üyeleri seç ve ödenen payları işaretle.
- Quiet hours içinde Edit ile sınırı değiştir. Gerçek telefonda mikrofon izni ver. 10 saniyelik kontrolü önce sessiz ortamda, ardından konuşurken dene. Daha negatif sınır daha hassastır. dBFS kalibre edilmiş ortam desibeli değildir. Monitor quiet hours yalnızca ekran görünürken çalışır. Telefon kilitliyken veya uygulama arka plandayken uyarı vermez.

Örnek evi silmek istersen Profile → Reset local demo kullan. Bu işlem yerel verileri siler. Firebase’e geçmeden önce saklamak istediklerini not al.

## 3. İki telefon için Firebase

Bu bölüm isteğe bağlıdır. Sadece Roomie için ayrılmış, boş bir Firebase projesi kullan. Aşağıdaki deploy komutu seçilen projenin Firestore kurallarını değiştirir. Başka projelerin kurallarını üzerine yazma.

1. https://console.firebase.google.com/ adresinde yeni bir proje oluştur. Authentication → Sign-in method altında Anonymous girişini etkinleştir.
2. Firestore Database bölümünden varsayılan veritabanını production mode ile oluştur. Yakın bir Avrupa bölgesi seçebilirsin. Açık test kuralları kullanma.
3. Node.js ve npm kuruluysa PowerShell terminalinde aşağıdaki komutları çalıştır.

    npm install -g firebase-tools
    firebase login
    dart pub global activate flutterfire_cli
    $env:Path += ";$env:LOCALAPPDATA\Pub\Cache\bin"
    flutterfire configure --platforms=android

4. Oluşturduğun Roomie projesini seç. Paket adı nl.ceyda.roomie. lib/firebase_options.dart dosyasının değiştirilmesini onayla. Paketteki başlangıç dosyası yerel mod içindir. Google servis hesabı anahtarı ekleme.
5. firebase.json içinde firestore.rules yolunun korunduğunu doğrula. Aşağıdaki komutta PROJE_ID yerine kendi Firebase project ID değerini yaz.

    firebase deploy --only firestore:rules --project PROJE_ID
    flutter pub get
    flutter run

6. Birinci telefonda Firebase → Create a household ile ev oluştur. Profile → Invite özel kodu panoya kopyalar. İkinci cihazda aynı Firebase projesine bağlı uygulamayı aç. Firebase → I have an invite code ile katıl. İki farklı kullanıcı için iki ayrı cihaz veya emülatör kullan.
7. İlk cihazdan görev ata ve diğerinde göründüğünü kontrol et. İki cihazdan aynı konuya oy ver. Bir kişinin oy değiştirmesi toplam oy sayısını artırmamalı.

E-posta adresleri yalnızca cihazda davet taslağı olarak tutulur. Uygulama kendiliğinden e-posta göndermez. Özel kodu yalnızca güvendiğin kişilerle paylaş. Kodu alan herkes eve katılabilir. Anonim hesabı uygulama verilerini silerek kaybedebilirsin.

## 4. iPhone

Windows üzerinde iPhone derlemesi yapılamaz. macOS, Xcode, uygun iOS geliştirme araçları ve imzalama hesabı gerekir. Mac üzerinde flutter doctor -v çalıştır. Firebase kullanıyorsan flutterfire configure --platforms=android,ios ile aynı projeye iOS’u ekle. Xcode’da ios/Runner.xcworkspace dosyasını aç, Runner → Signing & Capabilities bölümünde Team belirle. Gerekirse benzersiz bundle ID seç ve Firebase kaydını eşleştir. Telefonu bağlayıp flutter run çalıştır.

## 5. GitHub

İlk commit öncesi git status ile dosyaları gözden geçir. .dart_tool, build, local.properties, servis hesabı anahtarları veya imzalama anahtarları ekleme. Kodları birlikte inceleyebilmek için ekranlar lib/screens, 3D modeller lib/widgets/scene.dart, veri işlemleri lib/services ve testler test klasöründe.
