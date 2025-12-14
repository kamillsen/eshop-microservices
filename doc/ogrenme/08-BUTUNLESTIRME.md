# Sistem Bütünleştirme ve Tam Akış

> **Durum**: 🔴 Başlanmadı | 🟡 Devam Ediyor | 🟢 Tamamlandı
> 
> **Tarih**: _______________

---

## Hedef

Tüm parçaların (Redis, RabbitMQ, Mikroservisler) birlikte nasıl çalıştığını anlamak.

---

## Tam Sistem Mimarisi

### Benim Çizdiğim Diyagram

```
(Tüm sistemi gösteren kendi diyagramını çiz)










```

### Servis Sorumlulukları

| Servis | Görevi | Kullandığı Teknoloji |
|--------|--------|---------------------|
| Catalog.API | | |
| Basket.API | | |
| Discount.Grpc | | |
| Ordering.API | | |
| YarpApiGateway | | |
| Shopping.Web | | |

---

## End-to-End Test

### Senaryo: Tam Alışveriş Akışı

**Adım 1: Ürünleri Görüntüle**
```bash
# Kullandığım komut:
curl http://localhost:6000/products

# Ne oldu:


# Hangi servis çalıştı:

```

**Adım 2: Sepete Ürün Ekle**
```bash
# Kullandığım komut:


# Ne oldu:


# Redis'te ne gördüm:

```

**Adım 3: İndirim Uygula (Opsiyonel)**
```
# Discount servisi nasıl çalışıyor:


```

**Adım 4: Checkout Yap**
```bash
# Ne yaptım:


# Basket servisinde ne oldu:


# RabbitMQ'da ne oldu:


# Ordering servisinde ne oldu:

```

**Adım 5: Siparişi Kontrol Et**
```bash
# Kullandığım komut:
curl http://localhost:6003/orders

# Sonuç:


```

---

## Hata Senaryoları

### Senaryo 1: Redis Çökerse

```bash
# Redis'i durdur:
docker compose stop distributedcache

# Sepet işlemi yap:


# Ne oldu:


# Redis'i başlat:
docker compose start distributedcache

# Sonuç:

```

### Senaryo 2: RabbitMQ Çökerse

```bash
# RabbitMQ'yu durdur:
docker compose stop messagebroker

# Checkout yap:


# Ne oldu:


# RabbitMQ'yu başlat:
docker compose start messagebroker

# Sonuç:

```

### Senaryo 3: Ordering Servisi Çökerse

```bash
# Ordering'i durdur:
docker compose stop ordering.api

# Checkout yap:


# RabbitMQ'da mesaj durumu:


# Ordering'i başlat:
docker compose start ordering.api

# Mesaj işlendi mi:

```

### Senaryo 4: Veritabanı Çökerse

```bash
# Catalog DB'yi durdur:
docker compose stop catalogdb

# Ürün listesi iste:


# Ne oldu:


```

---

## Öğrenilen Dersler

### Mikroservis Mimarisi Avantajları

```
1. 

2. 

3. 

```

### Mikroservis Mimarisi Zorlukları

```
1. 

2. 

3. 

```

### Redis Kullanım Önerileri

```
Ne zaman kullanmalı:


Ne zaman kullanmamalı:


```

### RabbitMQ Kullanım Önerileri

```
Ne zaman kullanmalı:


Ne zaman kullanmamalı:


```

---

## Kendi Projemde Nasıl Kullanırım?

### Redis için Minimum Kurulum

```csharp
// NuGet paketleri:


// Program.cs'e eklenecek kod:


// Kullanım örneği:


```

### RabbitMQ için Minimum Kurulum

```csharp
// NuGet paketleri:


// Program.cs'e eklenecek kod:


// Event oluşturma:


// Publish etme:


// Consume etme:


```

---

## Proje Fikirleri

### Mini Proje 1: Cache ile Hava Durumu API

```
Açıklama:


Kullanılacak teknolojiler:


```

### Mini Proje 2: Bildirim Sistemi

```
Açıklama:


Kullanılacak teknolojiler:


```

---

## Genel Değerlendirme

### Bu Projeden Öğrendiklerim

```
1. 

2. 

3. 

4. 

5. 

```

### Hala Öğrenmem Gerekenler

```
1. 

2. 

3. 

```

### Güçlü Yanlarım

```


```

### Geliştirmem Gereken Alanlar

```


```

---

## Başarı Kontrol Listesi

### Bölüm 1 - Basket Temelleri
- [ ] Repository pattern'ı açıklayabiliyorum
- [ ] Basket API endpoint'lerini kullanabiliyorum

### Bölüm 2 - Redis
- [ ] Redis'in ne olduğunu açıklayabiliyorum
- [ ] Cache-aside pattern'ı anlıyorum
- [ ] Decorator pattern'ı anlıyorum
- [ ] Redis CLI kullanabiliyorum
- [ ] Kendi projemde Redis kullanabilirim

### Bölüm 3 - RabbitMQ
- [ ] Message broker kavramını açıklayabiliyorum
- [ ] Publisher/Consumer pattern'ı anlıyorum
- [ ] MassTransit kullanımını anlıyorum
- [ ] RabbitMQ Dashboard kullanabiliyorum
- [ ] Kendi projemde RabbitMQ kullanabilirim

### Bölüm 4 - Bütünleştirme
- [ ] Tüm sistemi uçtan uca anlıyorum
- [ ] Hata senaryolarını biliyorum
- [ ] Kendi mikroservis projemi tasarlayabilirim

---

## Sonuç

```
Bu öğrenme sürecinin bana katkısı:




Bir sonraki hedefim:




```

---

*Tebrikler! Bu öğrenme planını tamamladınız! 🎉*





