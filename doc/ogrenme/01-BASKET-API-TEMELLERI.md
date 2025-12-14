# Basket API Temelleri ve Yapısı

> **Durum**: 🔴 Başlanmadı | 🟡 Devam Ediyor | 🟢 Tamamlandı
> 
> **Tarih**: _______________

---

## Hedef

Sepet mikroservisinin temel yapısını, klasör organizasyonunu ve Repository Pattern'ı anlamak.

---

## 📂 Klasör Yapısı

```
Basket.API/
├── 📁 Basket/              → CQRS Pattern (Endpoint + Handler)
│   ├── GetBasket/          → Sepet getirme
│   ├── StoreBasket/        → Sepet kaydetme
│   ├── DeleteBasket/       → Sepet silme
│   └── CheckoutBasket/     → Sepet ödeme (RabbitMQ)
├── 📁 Data/                → Veri erişim katmanı (Repository)
│   ├── IBasketRepository.cs
│   ├── BasketRepository.cs
│   └── CachedBasketRepository.cs
├── 📁 Models/              → Veri modelleri (Entity)
│   ├── ShoppingCart.cs
│   └── ShoppingCartItem.cs
├── 📁 Dtos/                → Data Transfer Objects
├── 📁 Exceptions/          → Özel exception sınıfları
├── 📄 Program.cs           → Uygulama giriş noktası
├── 📄 GlobalUsing.cs       → Global using direktifleri
├── 📄 appsettings.json     → Uygulama ayarları
└── 📄 Basket.API.csproj    → Proje dosyası
```

---

## 📁 İncelenen Dosyalar

### 1. ShoppingCart.cs

**Dosya Yolu**: `src/Services/Basket/Basket.API/Models/ShoppingCart.cs`

**📦 Model Yapısı:**
- `ShoppingCart`: Sepet modeli
  - `UserName`: Sepet sahibi (string)
  - `Items`: Sepetteki ürünler (List<ShoppingCartItem>)
  - `TotalPrice`: Toplam fiyat (hesaplanmış property)

**🔧 Constructor'lar:**
- **Parametreli**: `new ShoppingCart("swn")` → Normal kullanım
- **Parametresiz**: `new ShoppingCart()` → Mapping/JSON için gerekli

**💡 Property Detayları:**
- `UserName = default!` → Başlangıçta null, sonra değer atanır
- `Items = new()` → Her nesne oluşturulduğunda boş liste
- `TotalPrice => Items.Sum(...)` → Her çağrıldığında hesaplanır

**⚡ Syntax Özellikleri:**
- **Expression Body**: `=>` ile kısa getter syntax
- **Lambda**: `x => x.Price * x.Quantity` → Her item için hesaplama

---

### 2. ShoppingCartItem.cs

**Dosya Yolu**: `src/Services/Basket/Basket.API/Models/ShoppingCartItem.cs`

**İçerik:**
- `Quantity`: Ürün adedi
- `Color`: Ürün rengi
- `Price`: Ürün fiyatı
- `ProductId`: Ürün ID'si
- `ProductName`: Ürün adı

---

### 3. IBasketRepository.cs

**Dosya Yolu**: `src/Services/Basket/Basket.API/Data/IBasketRepository.cs`

**📋 Interface (Arayüz):**
- `IBasketRepository`: Sözleşme tanımlar (ne yapılacak)
- Nasıl yapılacağını söylemez, sadece ne yapılacağını belirtir
- Repository Pattern'in temelini oluşturur

**🔧 Tanımlanan Metodlar:**
- `GetBasket()` → Sepeti getir
- `StoreBasket()` → Sepeti kaydet
- `DeleteBasket()` → Sepeti sil

**⏱️ CancellationToken:**
- Asenkron işlemleri iptal etmek için kullanılır
- `= default` → Opsiyonel parametre (verilmezse `CancellationToken.None`)
- Token verilmesi iptal değil, sadece kontrol mekanizması sağlar

---

### 4. BasketRepository.cs

**Dosya Yolu**: `src/Services/Basket/Basket.API/Data/BasketRepository.cs`

**🏗️ Repository Pattern:**
- `IBasketRepository` → Sözleşme (ne yapılacak)
- `BasketRepository` → Uygulama (nasıl yapılacak)
- Veritabanı işlemlerini soyutlar, test edilebilirliği artırır

**⚙️ Primary Constructor (C# 12):**
- `BasketRepository(IDocumentSession session)` → Constructor parametresi otomatik field olur
- `session` direkt kullanılabilir (eski yöntemde `_session` field'ı gerekirdi)
- Kod daha kısa ve temiz

**💾 IDocumentSession (Marten ORM):**
- PostgreSQL ile veritabanı işlemleri yapar
- `LoadAsync<T>()` → Veritabanından okur
- `Store()` → Veritabanına yazar
- `Delete()` → Veritabanından siler
- `SaveChangesAsync()` → Değişiklikleri kaydeder

**🔌 Program.cs'de Kayıt:**
- `AddMarten()` → IDocumentSession otomatik kaydedilir (DI)
- `Connection()` → PostgreSQL bağlantı string'i
- `Schema.For<ShoppingCart>().Identity(x => x.UserName)` → Primary key: UserName
- `UseLightweightSessions()` → Hafif session (daha performanslı)
- Her HTTP isteği için yeni session oluşturulur (Scoped)

**🔧 Metodlar:**
- `GetBasket()` → Sepeti getir, yoksa exception fırlat
- `StoreBasket()` → Sepeti kaydet
  - `session.Store(basket)` → Session'a ekle (henüz DB'ye yazılmaz)
  - `await session.SaveChangesAsync()` → Veritabanına yaz
  - `return basket` → Kaydedilen sepeti döndür
- `DeleteBasket()` → Sepeti sil

---

## 🔄 Veri Akışı

### GET /basket/{userName} İsteği

```
1. HTTP Request
   ↓
2. GetBasketEndpoints.cs (MapGet)
   ↓
3. GetBasketQuery → MediatR
   ↓
4. GetBasketHandler.cs
   ↓
5. IBasketRepository.GetBasket()
   ↓
6. CachedBasketRepository (Redis kontrolü)
   ↓
7. BasketRepository (PostgreSQL)
   ↓
8. Marten ORM → PostgreSQL
   ↓
9. Response döndürülür
```

---

## 📚 Öğrendiğim Kavramlar

### Repository Pattern

**Tanım:**
Veritabanı işlemlerini soyutlayan bir tasarım deseni. Interface (sözleşme) ve implementasyon (uygulama) ayrımı yapar.

**Neden Kullanılır:**
1. Test edilebilirlik (mock yapılabilir)
2. Veritabanı değişikliği kolaylaşır
3. Kod organizasyonu iyileşir
4. Separation of Concerns (sorumluluk ayrımı)

### Marten Kütüphanesi

**Ne İşe Yarıyor:**
PostgreSQL'i document database olarak kullanmayı sağlayan .NET ORM kütüphanesi.

---

## 🧪 API Testleri

### Test 1: Sepet Getirme

```bash
# Kullandığım komut:
curl http://localhost:6001/basket/swn

# Beklenen cevap:
{
  "cart": {
    "userName": "swn",
    "items": [...],
    "totalPrice": 1000
  }
}
```

### Test 2: Sepete Ürün Ekleme

```bash
# Kullandığım komut:
curl -X POST http://localhost:6001/basket \
  -H "Content-Type: application/json" \
  -d '{
    "cart": {
      "userName": "test-user",
      "items": [{
        "quantity": 2,
        "color": "Black",
        "price": 500,
        "productId": "5334c996-8457-4cf0-815c-ed2b77c4ff61",
        "productName": "IPhone X"
      }]
    }
  }'
```

### Test 3: Sepet Silme

```bash
# Kullandığım komut:
curl -X DELETE http://localhost:6001/basket/test-user
```

---

## 📊 Özet Tablo

| Klasör/Dosya | Ne İşe Yarar? | Ezber/Dokümantasyon |
|--------------|---------------|---------------------|
| `Basket/` | CQRS endpoints + handlers | CQRS ezber, Carter/MediatR dokümantasyon |
| `Data/` | Repository pattern (veri erişimi) | Pattern ezber, Marten/Redis dokümantasyon |
| `Models/` | Domain modelleri | C# ezber, Marten mapping dokümantasyon |
| `Dtos/` | API dışına veri transferi | DTO pattern ezber |
| `Exceptions/` | Özel hata yönetimi | Exception handling ezber |
| `Program.cs` | DI ve middleware yapılandırması | .NET standartı ezber |
| `GlobalUsing.cs` | Global using direktifleri | C# 10+ ezber |
| `appsettings.json` | Yapılandırma ayarları | .NET config ezber |

---

## Sonraki Adım

✅ Bu bölümü tamamladığımda `02-REDIS-CACHE-DECORATOR.md` dosyasına geçeceğim.

---

*Notlar:*




