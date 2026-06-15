# F-Card Arayüz Tasarım Yol Haritası (Design Roadmap) - Apple Wallet Konsepti

Bu belge, uygulamanın Flutter geçişinde kullanılacak modern, minimalist ve üst düzey premium **Apple Wallet** tarzı arayüz tasarım (UI/UX) stratejisini özetler. Amaç, kartları ve barkodları karmaşık listeler yerine etkileşimli, şık ve dinamik bir yığın (stack) yapısında sunarak profesyonel bir kullanıcı deneyimi oluşturmaktır.

---

## 1. Tasarım Dili ve Temel Estetik İlkeler

Apple Wallet'ın sade, şık ve fiziksel kart hissi veren yapısı temel alınacaktır.

### A. Renk Teorisi ve Karanlık Mod (Dark Mode)
*   **Dinamik Marka Renkleri:** Her kart, ait olduğu markanın (örn. Starbucks için yeşil, Ikea için mavi) rengini veya gradyanını arka plan olarak kullanacaktır. Marka rengi, mağaza ikonundan otomatik olarak çıkartılacaktır (`PaletteGenerator`).
*   **OLED Siyah Desteği (True Black):** Koyu tema seçildiğinde arka plan tamamen siyah (`#000000`) olacak; kartlar ise hafif derinlikli gölgelerle bu siyah arka plan üzerinde parlayacaktır.
*   **Cam Efekti (Glassmorphism):** Menüler, arama çubuğu ve diyalog pencerelerinde buzlu cam efekti (`BackdropFilter` ve yarı saydam beyaz/siyah tonlar) kullanılacaktır.

### B. Tipografi (Typography)
*   Sistem yazı tipleri yerine premium hissettiren modern fontlar (iOS için **SF Pro**, Android için **Inter** veya **Outfit**) kullanılacaktır.
*   Kart üzerindeki metinlerin okunabilirliğini artırmak için kart renginin açıklığına göre yazı rengi dinamik olarak siyah veya beyaz seçilecektir (`needsDarkForeground`).

### C. Mikro-Animasyonlar ve Geçişler (Micro-interactions)
*   **Kart Genişleme (Hero Transition):** Ana ekrandaki kart yığınından bir karta tıklandığında, kart pürüzsüz bir animasyonla ekranın ortasına doğru büyüyecektir.
*   **3D Kart Döndürme (Flip Card):** Kartın sağ altındaki bilgi ikonuna ("i") basıldığında kart 3D eksende kendi etrafında dönerek arka yüzünü (Notlar, son kullanma tarihi, bakiye bilgisi) gösterecektir.

---

## 2. Ekran Tasarım Detayları (UI/UX Mockup Planı)

### 1. Ana Ekran: Kart Yığını (Card Stack Dashboard)
Kullanıcının kartları Apple Wallet'ta olduğu gibi üst üste yığılmış olarak listelenir.

```
+------------------------------------------+
|  [ Arama Çubuğu... ]     [ Profil/Ayarlar]  |
|                                          |
|  +------------------------------------+  |
|  | Starbucks               [Star: 142] |  | <-- Kart Başlığı Görünür
|  +------------------------------------+  |
|  | Migros                              |  | <-- Üst Üste Binen Kartlar
|  +------------------------------------+  |
|  | Ikea                                |  |
|  +------------------------------------+  |
|  | Shell Gas                           |  |
|  |                                    |  |
|  |           [Barkod / QR]            |  | <-- En üstteki kartın içeriği
|  +------------------------------------+  |
+------------------------------------------+
```

*   **Yığın Davranışı (Stacking):**
    *   Kartlar dikey olarak üst üste biner. Kartların sadece üst başlık alanları (Logo, Mağaza Adı ve Puan/Bakiye) görünür.
    *   Kullanıcı aşağı kaydırdıkça kartlar akıcı bir şekilde birbirinden ayrılır (Fan-out efekti).
    *   Favori kartlar her zaman en üstte gösterilir.
*   **Filtreleme Sekmeleri (Group Tabs):** Ekranın üstünde hap şeklindeki (capsule) filtre butonları yer alır (Örn: "Alışveriş", "Ulaşım", "Tümü"). Seçilen gruba ait kartlar yığına dahil edilir, diğerleri pürüzsüzce kaybolur.

### 2. Kart Detay Ekranı: Dijital Bilet / Geçiş Kartı (Pass View)
Bir karta dokunulduğunda açılan detay sayfasıdır. Fiziksel bir Apple Wallet geçiş kartı şablonuna sadık kalınacaktır.

*   **Ön Yüz (Front Face):**
    *   **Kart Başlığı:** Sol üstte dairesel mağaza logosu, ortada mağaza adı, sağ üstte güncel bakiye (Örn: `150 TL` veya `4,200 Puan`).
    *   **Orta Kısım:** Kart sahibinin adı, son kullanma tarihi veya geçerlilik süresi minimal bir düzenle gösterilir.
    *   **Alt Kısım (Barkod Alanı):** Barkod veya QR Kod, beyaz renkli temiz bir arka plan bloku içinde gösterilir. Bu alanın arkasında hafif bir parlama efekti (neon glow) yer alabilir.
    *   **Bilgi Butonu (i Icon):** Kartın sağ alt köşesinde yer alan minimalist bilgi butonu kartı döndürmek için kullanılır.
*   **Arka Yüz (Back Face - Flip):**
    *   Kullanıcı kartı döndürdüğünde aynı renk teması korunarak kartın arkası gösterilir.
    *   Burada kartla ilgili detaylı notlar (`notes`), geçerlilik başlangıç tarihi, kart numarası (kopyalanabilir metin formatında) ve bakiye geçmişi yer alır.
    *   Ayrıca "Düzenle", "Arşivle", "Sil" gibi yönetim butonları bu arka yüzün en altında temiz bir şekilde listelenir.

### 3. Tarama ve Ekleme Ekranı (Scan View)
Kamera vizörü Apple Wallet'ın bilet tarama ekranına benzer şekilde minimalist tasarlanacaktır.

*   **Tasarım:** Kamera görüntüsünün etrafı yarı saydam siyah (frosty glass) bir maske ile kaplanır. Sadece ortadaki barkod tarama alanı net ve parlaktır.
*   **Tarama Çizgisi:** Tarama alanının ortasında yukarı-aşağı hareket eden ince, neon yeşili veya kırmızı bir lazer çizgisi yer alır.
*   **Alt Menü (Bottom Sheet):** Kameranın hemen altında yer alan yukarı kaydırılabilir menüde "Dosyadan Seç", "Barkodsuz Ekle" ve "Manuel Kod Gir" seçenekleri şık ikonlarla sunulur.

---

## 3. Flutter Tasarım Entegrasyon Önerileri (Teknoloji & Paketler)

Flutter ile Apple Wallet estetiğini kolayca hayata geçirmek için aşağıdaki paket ve yöntemlerin kullanılması planlanmaktadır:

1.  **Kart Döndürme (Flip Card Effect):**
    *   `flip_card` paketi kullanılarak kartın ön ve arka yüzleri arasında 3D animasyonlu geçiş sağlanacaktır.
2.  **Yığınlama ve Kaydırma Animasyonları (Stacked Cards):**
    *   Özel `Stack` ve `AnimatedPositioned` widget'ları kullanılarak kartların üst üste binmesi ve dikey kaydırma (scroll) sırasında yelpaze gibi açılıp kapanması sağlanacaktır.
3.  **Renk Analizi (Dynamic Theme):**
    *   `palette_generator` paketi yardımıyla mağaza logolarından baskın renkler okunarak kartların arka plan renkleri dinamik olarak oluşturulacaktır.
4.  **Premium Görseller ve Gölgeler:**
    *   `BoxShadow` ile kartlara yumuşak, yayılmış gölgeler (blurRadius: 20, spreadRadius: -5) verilerek kartların havada süzülüyormuş gibi görünmesi sağlanacaktır.
5.  **Buzlu Cam (Glassmorphism) Efektleri:**
    *   Flutter'ın yerleşik `BackdropFilter` widget'ı ile uygulama içi panellerde gerçeğe yakın cam efektleri oluşturulacaktır.
