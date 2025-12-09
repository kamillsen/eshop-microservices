# Hızlı Bakış: Ne Öğreneceğim?

Bu döküman, öğrenme planının kısa bir özetidir. Detaylar için `OGRENME_PLANI.md` dosyasına bakın.

---

## 🎯 Büyük Resim

```
Sepet (Basket) mikroservisini merkeze alıyoruz çünkü:
├── Redis burada kullanılıyor (cache için)
└── RabbitMQ buradan tetikleniyor (checkout'ta)
```

Yani tek bir mikroservisi derinlemesine inceleyerek iki önemli teknolojiyi öğrenmiş olacaksın.

---

## 📚 Sıralı Öğrenme Yolu

### Bölüm 1: Temel Yapıyı Anla (1-2 gün)

**Ne öğreneceksin:**
- ShoppingCart modeli nasıl tasarlanmış
- Repository Pattern nedir (`IBasketRepository` → `BasketRepository`)
- Basket API'nin temel endpoint'leri

**Neden önemli:** Redis ve RabbitMQ'yu anlamak için önce temel sepet işlemlerini bilmen lazım.

**İncelenecek dosyalar:**
1. `src/Services/Basket/Basket.API/Models/ShoppingCart.cs`
2. `src/Services/Basket/Basket.API/Data/IBasketRepository.cs`
3. `src/Services/Basket/Basket.API/Data/BasketRepository.cs`

---

### Bölüm 2: Redis Öğren (3-5 gün)

**Ne öğreneceksin:**
- Redis nedir, neden kullanılır
- Cache-aside pattern (önce cache'e bak, yoksa DB'ye git)
- Decorator pattern (`CachedBasketRepository` nasıl çalışıyor)
- Redis CLI komutları (`KEYS`, `GET`, `SET`, `DEL`)

**Pratik yapacağın şey:**
1. Sepete ürün ekle
2. Redis'te veriyi gör
3. Cache'i sil, tekrar bak → DB'den geldiğini gözlemle

**Ana dosya:**
- `src/Services/Basket/Basket.API/Data/CachedBasketRepository.cs`

---

### Bölüm 3: RabbitMQ Öğren (5-7 gün)

**Ne öğreneceksin:**
- Message Broker nedir (asenkron iletişim)
- Publisher/Consumer pattern
- MassTransit kütüphanesi
- Event-Driven Architecture

**Mesaj akışı:**
```
Checkout yap → BasketCheckoutEvent → RabbitMQ → Ordering servisi → Sipariş oluşur
```

**Pratik yapacağın şey:**
1. Ordering servisini durdur
2. Checkout yap
3. RabbitMQ'da mesajın beklediğini gör
4. Ordering'i başlat
5. Mesajın işlendiğini gözlemle

**Ana dosyalar:**
- `src/BuildingBlocks/BuildingBlocks.Messaging/Events/BasketCheckoutEvent.cs`
- `src/Services/Basket/Basket.API/Basket/CheckoutBasket/CheckoutBasketHandler.cs`

---

### Bölüm 4: Hepsini Birleştir (2-3 gün)

**Ne öğreneceksin:**
- Tüm sistemin uçtan uca nasıl çalıştığı
- Hata senaryoları (Redis çökerse? RabbitMQ çökerse?)
- Kendi projende nasıl kullanırsın

**Sonuç:**
- "Redis'i anladım, projemde kullanabilirim"
- "RabbitMQ'yu anladım, projemde kullanabilirim"

---

## 🔑 Ne Kazanacaksın?

| Teknoloji | Öğreneceğin | Kullanım Alanı |
|-----------|-------------|----------------|
| **Redis** | Distributed caching | Hızlı veri erişimi |
| **RabbitMQ** | Asenkron mesajlaşma | Servisler arası iletişim |
| **Decorator Pattern** | Kod tasarımı | Cache katmanı ekleme |
| **MassTransit** | .NET kütüphanesi | RabbitMQ kolaylaştırma |

---

## 🚀 Hemen Başla

### İlk Adım
`01-basket-temelleri.md` dosyasını aç ve şu dosyaları incele:

```bash
# Bu dosyaları sırayla aç ve oku:
src/Services/Basket/Basket.API/Models/ShoppingCart.cs
src/Services/Basket/Basket.API/Data/IBasketRepository.cs
src/Services/Basket/Basket.API/Data/BasketRepository.cs
```

### API'yi Test Et
```bash
# Sepeti getir
curl http://localhost:6001/basket/swn
```

---

## 📁 Döküman Yapısı

```
doc/ogrenme/
├── 00-HIZLI-BAKIS.md        ← Şu an buradasın
├── 01-basket-temelleri.md   ← Bölüm 1 notların
├── 02-redis-cache.md        ← Bölüm 2 notların
├── 03-rabbitmq-messaging.md ← Bölüm 3 notların
├── 04-butunlestirme.md      ← Bölüm 4 notların
└── OGRENME_PLANI.md         ← Detaylı plan
```

---

## ⏱️ Toplam Süre

| Bölüm | Süre |
|-------|------|
| Bölüm 1: Temel | 1-2 gün |
| Bölüm 2: Redis | 3-5 gün |
| Bölüm 3: RabbitMQ | 5-7 gün |
| Bölüm 4: Bütünleştirme | 2-3 gün |
| **Toplam** | **~2-3 hafta** |

---

*Hazır olduğunda `01-basket-temelleri.md` ile başla!*

