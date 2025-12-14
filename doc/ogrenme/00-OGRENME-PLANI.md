# Öğrenme Planı - Redis ve RabbitMQ

> Bu doküman, e-ticaret mikroservis projesini kullanarak **Redis** ve **RabbitMQ** teknolojilerini öğrenmek için hazırlanmış yol haritasıdır.

---

## 📁 Döküman Yapısı

```
doc/ogrenme/
├── 00-OGRENME-PLANI.md           ← Şu an buradasın (yol haritası)
├── 01-BASKET-API-TEMELLERI.md    ← Basket API yapısı ve temelleri
├── 02-REDIS-CACHE-DECORATOR.md   ← Redis caching ve Decorator Pattern
├── 03-CQRS-MEDIATR.md            ← CQRS Pattern ve MediatR kütüphanesi
├── 04-MINIMAL-API-CARTER.md      ← Minimal API ve Carter kütüphanesi
├── 05-GET-BASKET-TAM-AKIS.md     ← GetBasket endpoint tam akış
├── 06-MAPSTER-EXTENSION-METHOD.md← Mapster Adapt extension method
├── 07-RABBITMQ-MESSAGING.md      ← RabbitMQ mesajlaşma
└── 08-BUTUNLESTIRME.md           ← Tüm sistemin bütünleşik çalışması
```

---

## 🎯 Büyük Resim

```
Sepet (Basket) mikroservisini merkeze alıyoruz çünkü:
├── Redis burada kullanılıyor (cache için)
└── RabbitMQ buradan tetikleniyor (checkout'ta)
```

Tek bir mikroservisi derinlemesine inceleyerek iki önemli teknolojiyi öğrenmiş olacaksın.

---

## 📚 Öğrenme Yolu

### Bölüm 1: Temel Yapıyı Anla (1-2 gün)

**Döküman:** `01-BASKET-API-TEMELLERI.md`

**Ne öğreneceksin:**
- ShoppingCart modeli nasıl tasarlanmış
- Repository Pattern nedir (`IBasketRepository` → `BasketRepository`)
- Basket API'nin temel endpoint'leri
- Klasör yapısı ve dosya organizasyonu

**İncelenecek dosyalar:**
```
src/Services/Basket/Basket.API/Models/ShoppingCart.cs
src/Services/Basket/Basket.API/Data/IBasketRepository.cs
src/Services/Basket/Basket.API/Data/BasketRepository.cs
```

---

### Bölüm 2: Redis ve Decorator Pattern (3-5 gün)

**Döküman:** `02-REDIS-CACHE-DECORATOR.md`

**Ne öğreneceksin:**
- Redis nedir, neden kullanılır
- Cache-aside pattern (önce cache'e bak, yoksa DB'ye git)
- Decorator pattern (`CachedBasketRepository` nasıl çalışıyor)
- Redis CLI komutları (`KEYS`, `GET`, `SET`, `DEL`)
- IDistributedCache interface'i ve metodları

**Ana dosya:**
```
src/Services/Basket/Basket.API/Data/CachedBasketRepository.cs
```

**Pratik:**
1. Sepete ürün ekle
2. Redis'te veriyi gör
3. Cache'i sil, tekrar bak → DB'den geldiğini gözlemle

---

### Bölüm 3: CQRS ve MediatR (3-5 gün)

**Döküman:** `03-CQRS-MEDIATR.md`

**Ne öğreneceksin:**
- CQRS Pattern nedir (Command/Query ayrımı)
- MediatR kütüphanesi nasıl çalışıyor
- IRequest, IRequestHandler, ISender interface'leri
- Pipeline Behaviors (ValidationBehavior, LoggingBehavior)
- Handler'ların nasıl bulunduğu

**Ana dosyalar:**
```
src/Services/Basket/Basket.API/Basket/GetBasket/GetBasketHandler.cs
src/BuildingBlocks/BuildingBlocks/Behaviors/ValidationBehavior.cs
src/BuildingBlocks/BuildingBlocks/Behaviors/LoggingBehavior.cs
```

---

### Bölüm 4: Minimal API ve Carter (1-2 gün)

**Döküman:** `04-MINIMAL-API-CARTER.md`

**Ne öğreneceksin:**
- Minimal API nedir, neden kullanılır
- Carter kütüphanesi nasıl çalışıyor
- app.MapGet(), app.MapPost() metodları
- Handler parametreleri ve Swagger dokümantasyonu

**Ana dosya:**
```
src/Services/Basket/Basket.API/Basket/GetBasket/GetBasketEndpoints.cs
```

---

### Bölüm 5: Tam Akış Analizi (1-2 gün)

**Döküman:** `05-GET-BASKET-TAM-AKIS.md`

**Ne öğreneceksin:**
- HTTP request'ten response'a kadar tüm akış
- Pipeline behavior'ların çalışma sırası
- Cache kontrolü ve DB erişimi
- Logging ve validation otomasyonu

---

### Bölüm 6: Extension Methods (1 gün)

**Döküman:** `06-MAPSTER-EXTENSION-METHOD.md`

**Ne öğreneceksin:**
- Extension method nedir
- Mapster kütüphanesi ve Adapt metodu
- Global using direktifleri

---

### Bölüm 7: RabbitMQ Öğren (5-7 gün)

**Döküman:** `07-RABBITMQ-MESSAGING.md`

**Ne öğreneceksin:**
- Message Broker nedir (asenkron iletişim)
- Publisher/Consumer pattern
- MassTransit kütüphanesi
- Event-Driven Architecture

**Mesaj akışı:**
```
Checkout yap → BasketCheckoutEvent → RabbitMQ → Ordering servisi → Sipariş oluşur
```

**Pratik:**
1. Ordering servisini durdur
2. Checkout yap
3. RabbitMQ'da mesajın beklediğini gör
4. Ordering'i başlat
5. Mesajın işlendiğini gözlemle

**Ana dosyalar:**
```
src/BuildingBlocks/BuildingBlocks.Messaging/Events/BasketCheckoutEvent.cs
src/Services/Basket/Basket.API/Basket/CheckoutBasket/CheckoutBasketHandler.cs
```

---

### Bölüm 8: Hepsini Birleştir (2-3 gün)

**Döküman:** `08-BUTUNLESTIRME.md`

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
| **CQRS Pattern** | Mimari pattern | Command/Query ayrımı |
| **MediatR** | .NET kütüphanesi | Handler pattern |
| **MassTransit** | .NET kütüphanesi | RabbitMQ kolaylaştırma |
| **Minimal API** | ASP.NET Core | Endpoint tanımlama |
| **Carter** | .NET kütüphanesi | Modüler endpoint organizasyonu |

---

## ⏱️ Toplam Süre

| Bölüm | Süre |
|-------|------|
| Bölüm 1: Temel | 1-2 gün |
| Bölüm 2: Redis | 3-5 gün |
| Bölüm 3: CQRS/MediatR | 3-5 gün |
| Bölüm 4: Minimal API | 1-2 gün |
| Bölüm 5: Tam Akış | 1-2 gün |
| Bölüm 6: Extension Methods | 1 gün |
| Bölüm 7: RabbitMQ | 5-7 gün |
| Bölüm 8: Bütünleştirme | 2-3 gün |
| **Toplam** | **~3-4 hafta** |

---

## 🚀 Hemen Başla

### İlk Adım
`01-BASKET-API-TEMELLERI.md` dosyasını aç ve şu dosyaları incele:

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

## 📝 Pratik Komutlar

### Redis Komutları
```bash
# Container'a bağlan
docker exec -it distributedcache redis-cli

# Temel komutlar
KEYS *                    # Tüm key'leri listele
GET key                   # Değer getir
SET key value             # Değer ata
DEL key                   # Key sil
FLUSHALL                  # Tüm cache'i temizle
```

### RabbitMQ Dashboard
- **URL**: http://localhost:15672
- **Kullanıcı**: guest
- **Şifre**: guest

### Docker Compose Log Komutları
```bash
# Belirli servisin logları
docker compose logs -f basket.api
docker compose logs -f ordering.api

# Son 100 satır
docker compose logs --tail=100 basket.api
```

---

*Hazır olduğunda `01-BASKET-API-TEMELLERI.md` ile başla!*


