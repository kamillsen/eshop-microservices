# Redis Cache ve Decorator Pattern

> **Durum**: 🔴 Başlanmadı | 🟡 Devam Ediyor | 🟢 Tamamlandı
> 
> **Tarih**: _______________

---

## Hedef

Redis'in ne olduğunu, neden kullanıldığını, Decorator Pattern'ı ve bu projede nasıl entegre edildiğini anlamak.

---

## Teori: Redis Nedir?

**Redis** = **RE**mote **DI**ctionary **S**erver

- In-memory veri yapısı deposu
- Çok hızlı okuma/yazma (milisaniye altı)
- Key-Value store
- Cache, session, pub/sub için kullanılır

### Cache Neden Gerekli?

```
Cache olmadan: Kullanıcı sepeti her açtığında → Veritabanına git → Bekle → Dön
Cache ile: Kullanıcı sepeti açtığında → Redis'e bak → Varsa hemen dön, yoksa DB'ye git
```

**Faydaları:**
1. Performans artışı (milisaniye altı erişim)
2. Veritabanı yükü azalır
3. Kullanıcı deneyimi iyileşir

---

## Decorator Pattern Nedir?

Decorator Pattern, bir nesneye dinamik olarak yeni özellikler eklemek için kullanılan bir tasarım desenidir. Nesnenin yapısını değiştirmeden, sarmalayarak (wrapping) yeni işlevsellik ekler.

### Bu Projede Nasıl Kullanılıyor?

```
┌─────────────────────────────────┐
│  CachedBasketRepository         │  ← Üst katman (cache)
│  ┌───────────────────────────┐  │
│  │  BasketRepository         │  │  ← İç katman (veritabanı)
│  │  - PostgreSQL işlemleri   │  │
│  └───────────────────────────┘  │
└─────────────────────────────────┘
```

**Avantajları:**
- `BasketRepository` değişmedi (Açık-Kapalı Prensibi)
- Her sınıf tek sorumluluğa sahip (Single Responsibility)
- Test etmesi kolay
- Cache'i kolayca açıp kapatabilirsiniz

---

## Program.cs'de Kayıt

### Decorate Metodu

```csharp
// Program.cs - Satır 27-28
builder.Services.AddScoped<IBasketRepository, BasketRepository>();
builder.Services.Decorate<IBasketRepository, CachedBasketRepository>();
```

**Ne Oluyor:**

```
ADIM 1: AddScoped
┌─────────────────────────────────────────┐
│  DI Container'a kaydedildi:             │
│  IBasketRepository → BasketRepository  │
└─────────────────────────────────────────┘
              ↓
ADIM 2: Decorate
┌─────────────────────────────────────────┐
│  Scrutor şunu yapar:                    │
│  1. Mevcut IBasketRepository kaydını   │
│     bulur (BasketRepository)            │
│  2. CachedBasketRepository oluştururken│
│     constructor'a BasketRepository      │
│     instance'ını verir                  │
│  3. Yeni kayıt:                         │
│     IBasketRepository →                 │
│     CachedBasketRepository             │
│       └─ İçinde BasketRepository var   │
└─────────────────────────────────────────┘
```

### Redis Bağlantısı

```csharp
// Program.cs - Satır 30-34
builder.Services.AddStackExchangeRedisCache(options =>
{
    options.Configuration = builder.Configuration.GetConnectionString("Redis");
});
```

**Ne Yapıyor:**
- `AddStackExchangeRedisCache()` metodu Redis bağlantısını yapılandırır
- `IDistributedCache` interface'ini implement eden `RedisCache` sınıfını oluşturur
- DI Container'a `IDistributedCache` olarak kaydeder

---

## CachedBasketRepository Detaylı İnceleme

### Constructor

```csharp
public class CachedBasketRepository
    (IBasketRepository repository, IDistributedCache cache) 
    : IBasketRepository
```

**Parametreler Nereden Geliyor?**
- `IBasketRepository repository` → `BasketRepository` instance'ı (Decorate sayesinde)
- `IDistributedCache cache` → Redis cache instance'ı (AddStackExchangeRedisCache sayesinde)

---

### GetBasket Metodu (Satır 10-19)

```csharp
public async Task<ShoppingCart> GetBasket(string userName, CancellationToken cancellationToken = default)
{
    var cachedBasket = await cache.GetStringAsync(userName, cancellationToken);
    if (!string.IsNullOrEmpty(cachedBasket))
        return JsonSerializer.Deserialize<ShoppingCart>(cachedBasket)!;

    var basket = await repository.GetBasket(userName, cancellationToken);
    await cache.SetStringAsync(userName, JsonSerializer.Serialize(basket), cancellationToken);
    return basket;
}
```

**Kısa Özet - Ne İşe Yarar:**
- Kullanıcının sepetini getirir
- Önce Redis cache'e bakar (hızlı erişim)
- Cache'te yoksa PostgreSQL'den okur
- Veritabanından geleni cache'e yazar (sonraki istekler için)
- Cache-Aside Pattern kullanır

#### Satır Satır Açıklama

**Satır 12: Cache'ten Okuma**
- `cache.GetStringAsync(userName)` → Redis'ten string değer okur
- `userName` key olarak kullanılır (örn: "swn")
- Dönen değer: JSON string veya `null`

**Satır 13: Cache Kontrolü**
- `string.IsNullOrEmpty(cachedBasket)` → Null veya boş string kontrolü
- Cache'te veri varsa true

**Satır 14: JSON'dan Nesneye Dönüştürme**
- `JsonSerializer.Deserialize<ShoppingCart>(cachedBasket)` → JSON'dan nesne
- `!` → Null-forgiving operator (null olmayacağını belirtir)

**Satır 16: Veritabanından Okuma**
- `repository.GetBasket(userName)` → BasketRepository'ye gider
- PostgreSQL'den okur (Marten ORM ile)

**Satır 17: Cache'e Yazma**
- `cache.SetStringAsync(userName, JsonSerializer.Serialize(basket))` → Redis'e yaz
- Sonraki isteklerde cache'ten gelsin

---

### StoreBasket Metodu (Satır 21-28)

**Ne İşe Yarar:**
- Sepeti kaydeder (günceller veya yeni oluşturur)
- Önce PostgreSQL'e yazar (kalıcı veri)
- Sonra Redis cache'e yazar (hızlı erişim için)

**Akış:**
```
1. PostgreSQL'e yaz (repository.StoreBasket)
2. Cache'e yaz (cache.SetStringAsync)
3. Döndür
```

**Neden Önce DB, Sonra Cache?**
- Veritabanı "source of truth" (gerçek veri kaynağı)
- Cache sadece performans için
- DB yazma başarısız olursa cache'e yazılmaz (tutarlılık)

---

### DeleteBasket Metodu (Satır 30-37)

**Ne İşe Yarar:**
- Sepeti siler
- Önce PostgreSQL'den siler
- Sonra Redis cache'ten siler

**Akış:**
```
1. PostgreSQL'den sil (repository.DeleteBasket)
2. Cache'ten sil (cache.RemoveAsync)
3. true döndür
```

---

## IDistributedCache Metodları

### 1. GetStringAsync()

```csharp
Task<string?> GetStringAsync(string key, CancellationToken token = default)
```

**Ne İşe Yarar:**
- Redis'ten string değer okur
- Key'e göre değeri getirir
- Null dönebilir (key yoksa)

**Redis Komutu:** `GET swn`

---

### 2. SetStringAsync()

```csharp
Task SetStringAsync(string key, string value, DistributedCacheEntryOptions? options = null, CancellationToken token = default)
```

**Ne İşe Yarar:**
- Redis'e string değer yazar
- Key-value çifti oluşturur
- TTL (Time To Live) ayarlanabilir (opsiyonel)

**Redis Komutu:** `SET swn "{...JSON...}"`

---

### 3. RemoveAsync()

```csharp
Task RemoveAsync(string key, CancellationToken token = default)
```

**Ne İşe Yarar:**
- Redis'ten key'i siler
- Cache'ten veriyi kaldırır

**Redis Komutu:** `DEL swn`

---

### Özet Tablo: IDistributedCache Metodları

| Metod | Ne İşe Yarar | Bu Projede Kullanımı | Redis Komutu |
|-------|--------------|---------------------|--------------|
| `GetStringAsync()` | Redis'ten string okur | GetBasket'te cache kontrolü | `GET key` |
| `SetStringAsync()` | Redis'e string yazar | GetBasket ve StoreBasket'te cache güncelleme | `SET key value` |
| `RemoveAsync()` | Redis'ten key siler | DeleteBasket'te cache temizleme | `DEL key` |

---

## IDistributedCache Nereden Geliyor?

### Namespace
```
Microsoft.Extensions.Caching.Distributed
```

### NuGet Paketi

```xml
<!-- Basket.API.csproj - Satır 20 -->
<PackageReference Include="Microsoft.Extensions.Caching.StackExchangeRedis" Version="8.0.1" />
```

### Paket Hiyerarşisi

```
Microsoft.Extensions.Caching.StackExchangeRedis (8.0.1)
    ↓ (dependency)
Microsoft.Extensions.Caching.Abstractions
    ↓ (içerir)
IDistributedCache interface
    ↓ (namespace)
Microsoft.Extensions.Caching.Distributed
```

---

## Cache-Aside Pattern

### Akış Diyagramı

```
┌─────────────────────────────────────────────────────┐
│  GetBasket("swn") çağrıldı                          │
└─────────────────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────────────────┐
│  cache.GetStringAsync("swn")                        │
│  └─ Redis'e gider: GET swn                         │
└─────────────────────────────────────────────────────┘
                    ↓
        ┌───────────┴───────────┐
        │                       │
    VAR (JSON)              YOK (null)
        │                       │
        ↓                       ↓
┌──────────────────┐   ┌──────────────────────────────┐
│  Deserialize()   │   │  repository.GetBasket()     │
│  └─ JSON → Obje │   │  └─ PostgreSQL'den oku      │
└──────────────────┘   └──────────────────────────────┘
        │                       │
        │                       ↓
        │              ┌──────────────────────────────┐
        │              │  cache.SetStringAsync()       │
        │              │  └─ Redis'e yaz               │
        │              └──────────────────────────────┘
        │                       │
        └───────────┬───────────┘
                    ↓
        ┌───────────────────────┐
        │  return basket        │
        │  ShoppingCart döner  │
        └───────────────────────┘
```

### Özet

1. **Önce Cache'e Bak** → `GetStringAsync()` ile Redis'ten oku
2. **Varsa Döndür** → JSON'dan deserialize et, direkt döndür (HIZLI ✅)
3. **Yoksa DB'den Al** → `repository.GetBasket()` ile PostgreSQL'den oku
4. **Cache'e Yaz** → `SetStringAsync()` ile Redis'e yaz
5. **Döndür** → Veritabanından alınan veriyi döndür

---

## Pratik Çalışmalar

### Redis CLI Kullanımı

```bash
# Container'a bağlan
docker exec -it distributedcache redis-cli

# Tüm key'leri listele
KEYS *

# Bir sepeti görüntüle
GET swn

# Yeni key oluştur
SET test-key "merhaba redis"

# Key sil
DEL test-key

# Cache'i temizle
FLUSHALL
```

### Cache Davranışını Gözlemleme

**Deney 1: Sepete ürün ekle ve Redis'te kontrol et**

```bash
# 1. Web'den sepete ürün ekle
# 2. Redis'te kontrol et:
KEYS *
# 3. Sepet verisini görüntüle:
GET swn
```

**Deney 2: Cache'i sil ve veritabanından geldiğini gözlemle**

```bash
# 1. Cache'i temizle:
FLUSHALL

# 2. API'den sepeti iste:
curl http://localhost:6001/basket/swn

# 3. Redis'te yeni key oluştu mu:
KEYS *
```

---

## Neden Decorate Kullanıyoruz?

### Decorate YOK ❌

```csharp
// BasketRepository'yi değiştirmek zorunda kalırsınız
public class BasketRepository 
{
    private readonly IDistributedCache _cache; // ← Cache eklemek zorunda
    
    // Hem DB hem cache kodu burada olur
    // ❌ Karmaşık
    // ❌ Test etmesi zor
    // ❌ Cache'i kapatmak zor
}
```

### Decorate VAR ✅

```csharp
// BasketRepository değişmedi
// CachedBasketRepository ayrı bir sınıf
// ✅ Temiz
// ✅ Test etmesi kolay
// ✅ Cache'i kolayca açıp kapatabilirsiniz
```

---

## Sorular ve Cevaplar

**S1: Redis çökerse ne olur?**
```
Cevap: Uygulama çalışmaya devam eder, sadece cache kullanılamaz.
Her istek veritabanına gider (yavaş ama çalışır).
```

**S2: Cache'teki veri ne kadar süre kalır?**
```
Cevap: Bu projede TTL (Time To Live) ayarlanmamış.
Veri manuel silinene veya Redis restart olana kadar kalır.
```

**S3: Decorator pattern yerine başka ne kullanılabilirdi?**
```
Cevap: 
- BasketRepository içine cache kodu eklenebilirdi (kötü)
- Ayrı bir CacheService kullanılabilirdi (orta)
- Decorator pattern en temiz çözüm (iyi) ✅
```

---

## Özet

Bu bölümde öğrendiklerim:

1. **Redis**: In-memory cache sistemi, çok hızlı
2. **Cache-Aside Pattern**: Önce cache'e bak, yoksa DB'ye git
3. **Decorator Pattern**: Nesneyi sarmalayarak özellik ekleme
4. **IDistributedCache**: .NET'in cache interface'i
5. **Scrutor**: Decorate metodu ile DI'da decorator kullanma

---

## Sonraki Adım

✅ Bu bölümü tamamladığımda `03-CQRS-MEDIATR.md` dosyasına geçeceğim.

---

*Notlar:*




