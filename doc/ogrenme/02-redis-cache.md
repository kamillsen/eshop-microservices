# Bölüm 2: Redis ile Caching

> **Durum**: 🔴 Başlanmadı | 🟡 Devam Ediyor | 🟢 Tamamlandı
> 
> **Tarih**: _______________

---

## Hedef

Redis'in ne olduğunu, neden kullanıldığını ve bu projede nasıl entegre edildiğini anlamak.

---

## Teori Bölümü

### Redis Nedir?

**Kendi tanımım:**
```
(Araştır ve kendi cümlelerinle yaz)



```

**Önemli özellikler:**
- [ ] In-memory veri deposu
- [ ] Key-Value yapısı
- [ ] Çok hızlı (milisaniye altı)
- [ ] Persistence desteği

### Cache Neden Gerekli?

**Senaryo:**
```
Cache olmadan: Kullanıcı sepeti her açtığında → Veritabanına git → Bekle → Dön
Cache ile: Kullanıcı sepeti açtığında → Redis'e bak → Varsa hemen dön, yoksa DB'ye git
```

**Faydaları:**
1. 
2. 
3. 

### Cache-Aside Pattern

**Nasıl çalışır:**
```
(Diyagram çiz veya açıkla)



```

---

## Kod İnceleme

### 1. CachedBasketRepository.cs (ANA ODAK)

**Dosya Yolu**: `src/Services/Basket/Basket.API/Data/CachedBasketRepository.cs`

#### Satır Satır Analiz

**Constructor:**
```csharp
// Ne alıyor? Ne işe yarıyor?


```

**GetBasket metodu:**
```csharp
// Adım adım ne yapıyor?
// 1. Önce nereye bakıyor?
// 2. Cache'te bulursa?
// 3. Cache'te bulamazsa?


```

**StoreBasket metodu:**
```csharp
// Cache nasıl güncelleniyor?


```

#### Decorator Pattern

**Nedir:**
```


```

**Bu projede nasıl kullanılmış:**
```
CachedBasketRepository (dış katman - cache)
        │
        └── BasketRepository (iç katman - veritabanı)
```

---

### 2. Program.cs - Redis Kaydı

**Dosya Yolu**: `src/Services/Basket/Basket.API/Program.cs`

**Redis bağlantısı nasıl yapılmış:**
```csharp
// İlgili satırları buraya kopyala ve açıkla


```

**Scrutor ile Decorator kaydı:**
```csharp
// İlgili satırları buraya kopyala ve açıkla


```

---

## Pratik Çalışmalar

### Redis CLI Kullanımı

```bash
# Container'a bağlan
docker exec -it distributedcache redis-cli

# Denediğim komutlar ve sonuçları:

# 1. Tüm key'leri listele
KEYS *
# Sonuç:


# 2. Bir sepeti görüntüle
GET basket:swn
# Sonuç:


# 3. Yeni key oluştur
SET test-key "merhaba redis"
# Sonuç:


# 4. Key sil
DEL test-key
# Sonuç:


# 5. Cache'i temizle
FLUSHALL
# Sonuç:

```

### Cache Davranışını Gözlemleme

**Deney 1: Sepete ürün ekle ve Redis'te kontrol et**

```bash
# 1. Web'den sepete ürün ekledim

# 2. Redis'te kontrol ettim:
KEYS *
# Sonuç:


# 3. Sepet verisini görüntüledim:
GET basket:xxxxx
# Sonuç:

```

**Deney 2: Servisi yeniden başlat, cache'in kalıcı olduğunu gör**

```bash
# 1. Basket API'yi yeniden başlattım:
docker compose restart basket.api

# 2. Redis'te veri hala var mı:
KEYS *
# Sonuç:

```

**Deney 3: Cache'i sil ve veritabanından geldiğini gözlemle**

```bash
# 1. Cache'i temizledim:
FLUSHALL

# 2. API'den sepeti istedim:
curl http://localhost:6001/basket/swn

# 3. Redis'te yeni key oluştu mu:
KEYS *
# Sonuç:

```

---

## Öğrendiğim Kavramlar

### Distributed Cache

**Nedir:**
```


```

**Neden "distributed":**
```


```

### StackExchange.Redis

**Ne işe yarıyor:**
```


```

---

## Sorular ve Cevaplar

**S1: Redis çökerse ne olur?**
```
Cevap:


```

**S2: Cache'teki veri ne kadar süre kalır?**
```
Cevap:


```

**S3: Decorator pattern yerine başka ne kullanılabilirdi?**
```
Cevap:


```

---

## Özet

Bu bölümde öğrendiklerim:

1. Redis: 
2. Cache-Aside Pattern: 
3. Decorator Pattern: 
4. StackExchange.Redis: 

---

## Sonraki Adım

✅ Bu bölümü tamamladığımda `03-rabbitmq-messaging.md` dosyasına geçeceğim.

---

*Notlar:*


