# Minimal API ve Carter Kütüphanesi

> **Soru:** `GetBasketEndpoints.cs` dosyasındaki `app.MapGet()` nedir? Nasıl çalışıyor?

---

## Kod: GetBasketEndpoints.cs

```csharp
public class GetBasketEndpoints : ICarterModule
{
    public void AddRoutes(IEndpointRouteBuilder app)
    {
        app.MapGet("/basket/{userName}", async (string userName, ISender sender) =>
        {
            var result = await sender.Send(new GetBasketQuery(userName));
            var respose = result.Adapt<GetBasketResponse>();
            return Results.Ok(respose);
        });
    }
}
```

**Bu kod ne yapıyor?**
- `GET /basket/{userName}` endpoint'i oluşturur
- Örnek: `GET /basket/swn` isteği geldiğinde lambda fonksiyonu çalışır

---

## 1. `app` Parametresi Nereden Geliyor?

### Program.cs

```csharp
// Program.cs - Satır 62
var app = builder.Build();  // app = WebApplication nesnesi

// Program.cs - Satır 65
app.MapCarter();  // ← Bu satır GetBasketEndpoints.AddRoutes(app) çağırır
```

**Ne Oluyor:**
1. `builder.Build()` → `app` nesnesi oluşturulur
2. `app.MapCarter()` → Carter kütüphanesi çalışır
3. `GetBasketEndpoints` sınıfı bulunur (`ICarterModule` implement ediyor)
4. `AddRoutes(app)` metodu çağrılır
5. `app` parametresi `GetBasketEndpoints.cs`'ye gelir

---

## 2. `app.MapGet()` Nedir?

### Basit Açıklama

```csharp
app.MapGet("/basket/{userName}", async (string userName, ISender sender) =>
{
    // İstek geldiğinde bu kod çalışır
    var result = await sender.Send(new GetBasketQuery(userName));
    return Results.Ok(result);
});
```

**Ne Yapıyor:**
- `GET /basket/{userName}` endpoint'i oluşturur
- İstek geldiğinde lambda fonksiyonu çalışır

**Parametreler:**
- **1. parametre:** `"/basket/{userName}"` → URL pattern (route)
- **2. parametre:** `async (string userName, ISender sender) => { ... }` → Handler (çalışacak kod)

**Örnek:**
- `GET /basket/swn` isteği → `userName = "swn"` olur, lambda çalışır

---

## 3. `MapGet` Metodu Nereden Geliyor?

### Extension Method

`MapGet` metodu ASP.NET Core framework'ünden gelir (extension method).

**Kütüphaneden:**
```csharp
// Microsoft.AspNetCore.Builder namespace'inde
public static RouteHandlerBuilder MapGet(
    this IEndpointRouteBuilder endpoints,  // ← Extension method
    string pattern,
    Delegate handler)
```

**Nasıl Çalışıyor:**
- `app.MapGet(...)` → `EndpointRouteBuilderExtensions.MapGet(app, ...)` şeklinde çalışır
- `app` nesnesinin içinde değil, framework'te tanımlı
- Extension method syntax sayesinde `app.MapGet()` şeklinde kullanılabiliyor

---

## 4. Handler Nedir?

### Handler = Çalışacak Kod

```csharp
app.MapGet("/basket/{userName}", async (string userName, ISender sender) =>
{
    // Bu kod HTTP isteği geldiğinde çalışır
    var result = await sender.Send(new GetBasketQuery(userName));
    return Results.Ok(result);
});
```

**Handler nedir?**
- Lambda expression: `async (string userName, ISender sender) => { ... }`
- İstek geldiğinde çalışacak kod
- `Delegate` tipinde (fonksiyon referansı)

**Parametreler:**
- `string userName` → URL'den gelir (`/basket/swn` → `userName = "swn"`)
- `ISender sender` → Dependency Injection'dan gelir (otomatik)

**Return:**
- `Results.Ok(...)` → `IResult` döndürür

---


---

## 5. Çalışma Akışı

```
1. Program.cs: app.MapCarter() çağrılır
   ↓
2. Carter: GetBasketEndpoints sınıfını bulur
   ↓
3. GetBasketEndpoints.AddRoutes(app) çağrılır
   ↓
4. app.MapGet(...) → Endpoint oluşturulur
   ↓
5. GET /basket/swn isteği → Handler çalışır
```

---

## 6. Neden Minimal API Kullanıldı?

### Eski Yöntem (Controller)

```csharp
// Controller sınıfı yazman gerekirdi
[ApiController]
[Route("[controller]")]
public class BasketController : ControllerBase
{
    [HttpGet("{userName}")]
    public async Task<IActionResult> GetBasket(string userName)
    {
        // Kod buraya
        return Ok(result);
    }
}
```

**Sorunlar:**
- Çok fazla kod (class, attribute'lar, base class)
- Her endpoint için ayrı metod, ama class içinde
- Daha fazla dosya

### Yeni Yöntem (Minimal API)

```csharp
app.MapGet("/basket/{userName}", async (string userName, ISender sender) =>
{
    // Kod direkt buraya
    return Results.Ok(result);
});
```

**Avantajları:**
- ✅ Daha az kod (class yok, attribute yok)
- ✅ Daha basit ve okunabilir
- ✅ Controller sınıfına gerek yok
- ✅ Her endpoint kendi dosyasında (Carter ile)

### Neden Böyle Yapıldı?

**1. Daha Az Boilerplate (Tekrarlayan Kod)**
- Eski: Class, attribute, base class, metod signature...
- Yeni: Sadece `app.MapGet(...)` yeter

**2. Daha Hızlı Geliştirme**
- Controller yazmaya gerek yok
- Direkt endpoint tanımlayabiliyorsun

**3. Daha İyi Organizasyon (Carter ile)**
- Her endpoint grubu ayrı dosyada
- `GetBasketEndpoints.cs`, `StoreBasketEndpoints.cs` vb.
- `Program.cs` temiz kalır

**4. Modern C# Özellikleri**
- Lambda expressions
- Primary constructors
- Top-level statements

---

## 7. Carter Kütüphanesi Neden Kullanıldı?

### Sorun: Program.cs'de Tüm Endpoint'ler

```csharp
// Program.cs - Eğer Carter olmasaydı
var app = builder.Build();

app.MapGet("/basket/{userName}", ...);
app.MapGet("/basket", ...);
app.MapPost("/basket", ...);
app.MapDelete("/basket/{userName}", ...);
app.MapGet("/product/{id}", ...);
app.MapPost("/product", ...);
// ... 50 endpoint daha
```

**Sorunlar:**
- `Program.cs` çok uzar
- Endpoint'ler karmaşık olur
- Organizasyon zor

### Çözüm: Carter ile Modüler Yapı

```csharp
// Program.cs - Sadece bir satır
app.MapCarter();  // Tüm ICarterModule'leri bulur ve yükler

// GetBasketEndpoints.cs - Basket endpoint'leri
public class GetBasketEndpoints : ICarterModule
{
    public void AddRoutes(IEndpointRouteBuilder app)
    {
        app.MapGet("/basket/{userName}", ...);
        app.MapPost("/basket", ...);
    }
}

// ProductEndpoints.cs - Product endpoint'leri
public class ProductEndpoints : ICarterModule
{
    public void AddRoutes(IEndpointRouteBuilder app)
    {
        app.MapGet("/product/{id}", ...);
        app.MapPost("/product", ...);
    }
}
```

**Avantajları:**
- ✅ Her endpoint grubu ayrı dosyada
- ✅ `Program.cs` temiz kalır
- ✅ Daha iyi organizasyon
- ✅ Daha kolay bakım

### Carter Nasıl Çalışıyor?

```csharp
// app.MapCarter() içinde (basitleştirilmiş)
1. Assembly'deki tüm sınıfları tara
2. ICarterModule implement eden sınıfları bul (GetBasketEndpoints, ProductEndpoints, vb.)
3. Her biri için instance oluştur
4. AddRoutes(app) metodunu çağır
```

**Kısaca:** Carter otomatik olarak `ICarterModule` implement eden sınıfları bulur ve endpoint'leri yükler.

---

## 8. Builder Metodları (WithName, Produces, WithSummary)

### Kod: GetBasketEndpoints.cs - Satır 18-22

```csharp
app.MapGet("/basket/{userName}", async (string userName, ISender sender) => { ... })
    .WithName("GetProductById")                                    // ← Satır 18
    .Produces<GetBasketResponse>(StatusCodes.Status200OK)          // ← Satır 19
    .ProducesProblem(StatusCodes.Status400BadRequest)              // ← Satır 20
    .WithSummary("Get Product By Id")                               // ← Satır 21
    .WithDescription("Get Product By Id");                          // ← Satır 22
```

**Ne İşe Yarar?**

### 1. `.WithName("GetProductById")`

**Ne Yapıyor:**
- Endpoint'e bir isim verir
- URL oluştururken kullanılabilir

**Örnek:**
```csharp
var url = Url.Link("GetProductById", new { userName = "swn" });
// → "/basket/swn" URL'ini oluşturur
```

**Not:** Bu örnekte isim yanlış! `"GetProductById"` yerine `"GetBasket"` olmalıydı.

### 2. `.Produces<GetBasketResponse>(StatusCodes.Status200OK)`

**Ne Yapıyor:**
- Başarılı response tipini belirtir
- Swagger/OpenAPI dokümantasyonu için
- "Bu endpoint başarılı olduğunda `GetBasketResponse` döner" der

**Swagger'da Görünüm:**
```
GET /basket/{userName}
Response: 200 OK
Body: GetBasketResponse
```

### 3. `.ProducesProblem(StatusCodes.Status400BadRequest)`

**Ne Yapıyor:**
- Hata response tipini belirtir
- Swagger/OpenAPI dokümantasyonu için
- "Bu endpoint hata olduğunda 400 Bad Request döner" der

**Swagger'da Görünüm:**
```
GET /basket/{userName}
Response: 400 Bad Request
Body: ProblemDetails (hata detayları)
```

### 4. `.WithSummary("Get Product By Id")`

**Ne Yapıyor:**
- Swagger'da kısa açıklama gösterir
- Endpoint'in ne yaptığını kısaca açıklar

**Swagger'da Görünüm:**
```
GET /basket/{userName}
Summary: Get Product By Id
```

### 5. `.WithDescription("Get Product By Id")`

**Ne Yapıyor:**
- Swagger'da detaylı açıklama gösterir
- Endpoint hakkında daha fazla bilgi

**Swagger'da Görünüm:**
```
GET /basket/{userName}
Description: Get Product By Id
```

### Neden Bu Metodlar Var?

**1. Swagger/OpenAPI Dokümantasyonu İçin:**
- API dokümantasyonu otomatik oluşturulur
- Frontend geliştiriciler API'yi kolayca anlar
- Test edilebilir (Swagger UI'da direkt test edebilirsin)

**2. Type Safety:**
- Response tiplerini belirtirsin
- Compile-time kontrolü

**3. URL Generation:**
- `WithName` ile endpoint'e isim verirsin
- `Url.Link()` ile güvenli URL oluşturursun

### Örnek: Swagger'da Nasıl Görünür?

```
GET /basket/{userName}
─────────────────────
Summary: Get Product By Id
Description: Get Product By Id

Parameters:
  - userName (string, path, required)

Responses:
  200 OK → GetBasketResponse
  400 Bad Request → ProblemDetails
```

### Özet

| Metod | Ne İşe Yarar? | Neden Kullanılır? |
|-------|----------------|-------------------|
| `.WithName(...)` | Endpoint'e isim verir | URL oluşturma için |
| `.Produces<T>(200)` | Başarılı response tipi | Swagger dokümantasyonu |
| `.ProducesProblem(400)` | Hata response tipi | Swagger dokümantasyonu |
| `.WithSummary(...)` | Kısa açıklama | Swagger'da görünür |
| `.WithDescription(...)` | Detaylı açıklama | Swagger'da görünür |

**Kısaca:** Bu metodlar Swagger/OpenAPI dokümantasyonu ve API dokümantasyonu için kullanılır.

---

## Özet

### Basit Özet

1. **`app`** = `Program.cs`'deki `WebApplication` nesnesi
2. **`app.MapGet(...)`** = HTTP GET endpoint'i oluşturur
3. **`app.MapCarter()`** = `ICarterModule` implement eden sınıfları bulur, `AddRoutes(app)` çağırır
4. **Handler** = İstek geldiğinde çalışacak kod (lambda expression)
5. **Builder metodları** = Swagger dokümantasyonu için (WithName, Produces, WithSummary)

### Neden Minimal API?

- ✅ Daha az kod (Controller yok)
- ✅ Daha basit ve okunabilir
- ✅ Daha hızlı geliştirme

### Neden Carter?

- ✅ Endpoint'leri modüler yapı (her grup ayrı dosya)
- ✅ `Program.cs` temiz kalır
- ✅ Daha iyi organizasyon

---

*Son Güncelleme: _______________*

