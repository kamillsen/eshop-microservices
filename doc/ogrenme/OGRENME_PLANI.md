# Redis ve RabbitMQ Öğrenme Planı

Bu doküman, e-ticaret mikroservis projesini kullanarak **Redis** ve **RabbitMQ** teknolojilerini öğrenmeniz için hazırlanmış adım adım bir yol haritasıdır.

---

## İçindekiler

1. [Öğrenme Yaklaşımı](#öğrenme-yaklaşımı)
2. [Bölüm 1: Basket API Temelleri](#bölüm-1-basket-api-temelleri-1-2-gün)
3. [Bölüm 2: Redis ile Caching](#bölüm-2-redis-ile-caching-3-5-gün)
4. [Bölüm 3: RabbitMQ ile Mesajlaşma](#bölüm-3-rabbitmq-ile-mesajlaşma-5-7-gün)
5. [Bölüm 4: Bütünleştirme](#bölüm-4-bütünleştirme-2-3-gün)
6. [Pratik Komutlar](#pratik-komutlar)

---

## Öğrenme Yaklaşımı

### Parçadan Bütüne

```
Küçük Parça → Anlama → Deneme → Dokümantasyon → Sonraki Parça
```

Her bölümde şu döngüyü takip edin:

1. **Oku**: İlgili kod dosyalarını satır satır oku
2. **Anla**: Her satırın ne yaptığını anlamaya çalış
3. **Dene**: Postman/curl ile API'yi test et
4. **Gözlemle**: Redis CLI, RabbitMQ Dashboard ile sonuçları gör
5. **Dokümante Et**: Öğrendiklerini kendi notlarına yaz

---

## Bölüm 1: Basket API Temelleri (1-2 Gün)

### Hedef
Sepet mikroservisinin temel yapısını anlamak (henüz cache olmadan).

### İncelenecek Dosyalar

| Sıra | Dosya | Açıklama |
|------|-------|----------|
| 1 | `src/Services/Basket/Basket.API/Models/ShoppingCart.cs` | Sepet veri modeli |
| 2 | `src/Services/Basket/Basket.API/Models/ShoppingCartItem.cs` | Sepet ürün modeli |
| 3 | `src/Services/Basket/Basket.API/Data/IBasketRepository.cs` | Repository interface |
| 4 | `src/Services/Basket/Basket.API/Data/BasketRepository.cs` | Temel repository (PostgreSQL) |

### Öğrenme Adımları

#### Adım 1.1: Model Yapısını İncele
```
ShoppingCart
├── UserName (string) → Sepet sahibi
└── Items (List<ShoppingCartItem>)
    ├── Quantity
    ├── Color
    ├── Price
    ├── ProductId
    └── ProductName
```

#### Adım 1.2: Repository Pattern'ı Anla
- `IBasketRepository` → Sözleşme (ne yapılacak)
- `BasketRepository` → Uygulama (nasıl yapılacak)

#### Adım 1.3: API'yi Test Et
```bash
# Sepet getir
curl http://localhost:6001/basket/swn

# Sepete ürün ekle
curl -X POST http://localhost:6001/basket \
  -H "Content-Type: application/json" \
  -d '{
    "userName": "test-user",
    "items": [{
      "quantity": 2,
      "color": "Black",
      "price": 500,
      "productId": "5334c996-8457-4cf0-815c-ed2b77c4ff61",
      "productName": "IPhone X"
    }]
  }'
```

### Dokümantasyon Görevi
`01-basket-temelleri.md` dosyası oluştur ve şunları yaz:
- [ ] ShoppingCart modelinin yapısı
- [ ] Repository pattern'ın ne olduğu
- [ ] API endpoint'leri ve kullanımları

---

## Bölüm 2: Redis ile Caching (3-5 Gün)

### Hedef
Redis'in ne olduğunu, neden kullanıldığını ve nasıl entegre edildiğini anlamak.

### Teori: Redis Nedir?

**Redis** = **RE**mote **DI**ctionary **S**erver

- In-memory veri yapısı deposu
- Çok hızlı okuma/yazma (milisaniye altı)
- Key-Value store
- Cache, session, pub/sub için kullanılır

### Neden Cache Gerekli?

```
Cache OLMADAN:
Kullanıcı → API → Veritabanı (yavaş, 50-100ms)
                      ↓
              Her seferinde DB'ye git

Cache İLE:
Kullanıcı → API → Redis (hızlı, <1ms) → Cache'te var mı?
                                            ↓
                                    Evet: Direkt dön
                                    Hayır: DB'den al, cache'e koy
```

### İncelenecek Dosyalar

| Sıra | Dosya | Açıklama |
|------|-------|----------|
| 1 | `src/Services/Basket/Basket.API/Data/CachedBasketRepository.cs` | **ANA ODAK** - Decorator pattern |
| 2 | `src/Services/Basket/Basket.API/Program.cs` | Redis bağlantısı ve DI kaydı |

### Kod İnceleme: CachedBasketRepository

Bu dosya **Decorator Pattern** kullanır:

```
┌─────────────────────────────┐
│   CachedBasketRepository    │  ← Redis cache katmanı
│   (IBasketRepository)       │
└──────────────┬──────────────┘
               │ içinde tutar
               ▼
┌─────────────────────────────┐
│     BasketRepository        │  ← Asıl veritabanı işlemleri
│   (IBasketRepository)       │
└─────────────────────────────┘
```

### Öğrenme Adımları

#### Adım 2.1: CachedBasketRepository'yi Satır Satır Oku

```csharp
// Her satırın ne yaptığını anla:
// 1. Constructor'da ne alıyor?
// 2. GetBasket metodunda önce nereye bakıyor?
// 3. Cache'te yoksa ne yapıyor?
// 4. StoreBasket'ta cache nasıl güncelleniyor?
```

#### Adım 2.2: Program.cs'de Redis Kaydını Bul

```csharp
// Şu satırları ara:
// - AddStackExchangeRedisCache
// - Scrutor ile Decorate pattern
```

#### Adım 2.3: Redis CLI ile Pratik

```bash
# Redis container'ına bağlan
docker exec -it distributedcache redis-cli

# Tüm key'leri listele
KEYS *

# Bir sepeti görüntüle
GET basket:swn

# Cache'i temizle
FLUSHALL
```

#### Adım 2.4: Cache Davranışını Gözlemle

1. Web'den sepete ürün ekle
2. Redis CLI'da `KEYS *` ile kontrol et
3. `GET basket:kullanici-adi` ile veriyi gör
4. Servisi yeniden başlat, cache'in hala orada olduğunu gör

### Dokümantasyon Görevi
`02-redis-cache.md` dosyası oluştur ve şunları yaz:
- [ ] Redis nedir, ne için kullanılır
- [ ] Cache-aside pattern açıklaması
- [ ] Decorator pattern'ın nasıl çalıştığı
- [ ] Redis CLI komutları ve çıktıları
- [ ] Projede Redis'in nasıl entegre edildiği

---

## Bölüm 3: RabbitMQ ile Mesajlaşma (5-7 Gün)

### Hedef
Mikroservisler arası asenkron iletişimi anlamak.

### Teori: Message Broker Nedir?

```
SENKRON İletişim (HTTP):
Basket API ──HTTP──► Ordering API
    │                    │
    └── Bekle ◄──────────┘
    (Ordering cevap verene kadar)

ASENKRON İletişim (Message Broker):
Basket API ──mesaj──► RabbitMQ ──mesaj──► Ordering API
    │                     │
    └── Devam et          └── Mesajı kuyrukta tut
    (Beklemeden)              (Ordering hazır olunca işle)
```

### Neden Asenkron?

- Servisler birbirinden bağımsız çalışır
- Bir servis çökse bile mesaj kaybolmaz
- Ölçeklenebilirlik artar
- Performans artar (bekleme yok)

### MassTransit Nedir?

RabbitMQ'yu .NET'te kolayca kullanmak için bir kütüphane:
- Mesaj serialization/deserialization
- Retry mekanizması
- Consumer yönetimi

### İncelenecek Dosyalar

#### Publisher (Mesaj Gönderen - Basket)

| Sıra | Dosya | Açıklama |
|------|-------|----------|
| 1 | `src/BuildingBlocks/BuildingBlocks.Messaging/Events/BasketCheckoutEvent.cs` | Event modeli |
| 2 | `src/Services/Basket/Basket.API/Basket/CheckoutBasket/CheckoutBasketHandler.cs` | Event yayınlama |
| 3 | `src/Services/Basket/Basket.API/Program.cs` | MassTransit kaydı |

#### Consumer (Mesaj Alan - Ordering)

| Sıra | Dosya | Açıklama |
|------|-------|----------|
| 1 | `src/Services/Ordering/Ordering.Application/Orders/EventHandlers/Integration/BasketCheckoutEventHandler.cs` | Event işleme |
| 2 | `src/Services/Ordering/Ordering.API/Program.cs` | Consumer kaydı |

### Mesaj Akışı

```
1. Kullanıcı checkout yapar
         │
         ▼
2. CheckoutBasketHandler çalışır
         │
         ▼
3. BasketCheckoutEvent oluşturulur
         │
         ▼
4. _publishEndpoint.Publish(eventMessage)
         │
         ▼
5. RabbitMQ kuyruğuna mesaj gider
         │
         ▼
6. Ordering servisi kuyruğu dinler
         │
         ▼
7. BasketCheckoutEventHandler çalışır
         │
         ▼
8. Yeni sipariş oluşturulur
```

### Öğrenme Adımları

#### Adım 3.1: Event Modelini İncele
```csharp
// BasketCheckoutEvent'te hangi bilgiler var?
// - Kullanıcı bilgileri
// - Adres bilgileri
// - Ödeme bilgileri
// - Sepet toplam tutarı
```

#### Adım 3.2: Publisher Kodunu Oku
```csharp
// CheckoutBasketHandler'da:
// 1. Sepet nasıl alınıyor?
// 2. Event nasıl oluşturuluyor?
// 3. IPublishEndpoint nasıl kullanılıyor?
```

#### Adım 3.3: Consumer Kodunu Oku
```csharp
// BasketCheckoutEventHandler'da:
// 1. IConsumer<T> interface'i
// 2. Consume metodu
// 3. Gelen mesaj nasıl işleniyor?
```

#### Adım 3.4: RabbitMQ Dashboard ile Gözlemle

1. http://localhost:15672 adresine git (guest/guest)
2. Queues sekmesine bak
3. Web'den bir checkout yap
4. Queue'da mesajı gözlemle
5. Ordering servisinin mesajı aldığını loglardan kontrol et

```bash
# Ordering servis loglarını izle
docker compose logs -f ordering.api
```

### Pratik Deney

1. Ordering servisini durdur:
   ```bash
   docker compose stop ordering.api
   ```

2. Checkout yap ve RabbitMQ'da mesajın beklediğini gör

3. Ordering'i başlat:
   ```bash
   docker compose start ordering.api
   ```

4. Mesajın işlendiğini gözlemle

### Dokümantasyon Görevi
`03-rabbitmq-messaging.md` dosyası oluştur ve şunları yaz:
- [ ] Message Broker nedir, neden kullanılır
- [ ] RabbitMQ temel kavramlar (Queue, Exchange, Binding)
- [ ] MassTransit'in rolü
- [ ] Publisher ve Consumer kod açıklamaları
- [ ] Mesaj akışı diyagramı
- [ ] RabbitMQ Dashboard kullanımı

---

## Bölüm 4: Bütünleştirme (2-3 Gün)

### Hedef
Tüm parçaların birlikte nasıl çalıştığını anlamak.

### Tam Alışveriş Akışı

```
1. Kullanıcı ürün sayfasını açar
   └── Catalog API → PostgreSQL

2. Sepete ürün ekler
   └── Basket API → Redis (cache) → PostgreSQL

3. İndirim uygulanır
   └── Basket API → Discount gRPC → SQLite

4. Checkout yapar
   └── Basket API → RabbitMQ → Ordering API → SQL Server

5. Siparişleri görüntüler
   └── Ordering API → SQL Server
```

### Öğrenme Adımları

#### Adım 4.1: End-to-End Test
Tüm akışı test et ve her adımda logları izle:

```bash
# Tüm logları izle
docker compose logs -f

# Ayrı terminallerde her servisi izle
docker compose logs -f catalog.api
docker compose logs -f basket.api
docker compose logs -f ordering.api
```

#### Adım 4.2: Sistem Şeması Çiz
Kendi anlayışınla bir mimari diyagram çiz.

#### Adım 4.3: Soruları Cevapla
- Redis çökerse ne olur?
- RabbitMQ çökerse ne olur?
- Bir mikroservis çökerse diğerleri etkilenir mi?

### Dokümantasyon Görevi
`04-butunlestirme.md` dosyası oluştur ve şunları yaz:
- [ ] Tam sistem akış diyagramı
- [ ] Her servisin sorumluluğu
- [ ] Hata senaryoları ve çözümleri
- [ ] Öğrenilen dersler

---

## Pratik Komutlar

### Redis Komutları

```bash
# Container'a bağlan
docker exec -it distributedcache redis-cli

# Temel komutlar
KEYS *                    # Tüm key'leri listele
GET key                   # Değer getir
SET key value             # Değer ata
DEL key                   # Key sil
TTL key                   # Kalan süre (saniye)
FLUSHALL                  # Tüm cache'i temizle
```

### RabbitMQ Dashboard

- **URL**: http://localhost:15672
- **Kullanıcı**: guest
- **Şifre**: guest

Önemli sekmeler:
- **Overview**: Genel durum
- **Queues**: Kuyruklar ve mesaj sayıları
- **Exchanges**: Mesaj yönlendirme

### Docker Compose Log Komutları

```bash
# Belirli servisin logları
docker compose logs -f basket.api
docker compose logs -f ordering.api

# Son 100 satır
docker compose logs --tail=100 basket.api

# Zaman damgası ile
docker compose logs -t basket.api
```

---

## Başarı Kriterleri

Her bölümü tamamladığınızda şunları yapabiliyor olmalısınız:

### Bölüm 1 Sonunda
- [ ] Repository pattern'ı açıklayabiliyorum
- [ ] Basket API endpoint'lerini kullanabiliyorum

### Bölüm 2 Sonunda
- [ ] Redis'in ne olduğunu açıklayabiliyorum
- [ ] Cache-aside pattern'ı anlıyorum
- [ ] Decorator pattern'ı anlıyorum
- [ ] Redis CLI kullanabiliyorum

### Bölüm 3 Sonunda
- [ ] Message broker kavramını açıklayabiliyorum
- [ ] Publisher/Consumer pattern'ı anlıyorum
- [ ] MassTransit kullanımını anlıyorum
- [ ] RabbitMQ Dashboard kullanabiliyorum

### Bölüm 4 Sonunda
- [ ] Tüm sistemi uçtan uca anlıyorum
- [ ] Kendi projemde Redis kullanabilirim
- [ ] Kendi projemde RabbitMQ kullanabilirim

---

## Sonraki Adımlar

Bu projeyi tamamladıktan sonra:

1. **Mini Proje**: Öğrendiklerinizi kullanarak basit bir proje yapın
2. **Derinleştirme**: Redis pub/sub, RabbitMQ exchange tipleri
3. **Diğer Teknolojiler**: gRPC, Yarp API Gateway

---

*Başarılar! Sorularınız için her zaman yardımcı olmaya hazırım.*

