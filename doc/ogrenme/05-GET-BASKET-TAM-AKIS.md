# GetBasket Endpoint - Tam Akış Açıklaması

> **Endpoint:** `GET /basket/{userName}`  
> **Dosya:** `GetBasketEndpoints.cs`  
> **Senaryo:** `GET /basket/swn` isteği geldiğinde neler oluyor?

---

## 📋 İçindekiler

1. [Başlangıç: HTTP Request Gelir](#1-başlangıç-http-request-gelir)
2. [Endpoint Çağrılır](#2-endpoint-çağrılır)
3. [Query Oluşturulur ve MediatR'a Gönderilir](#3-query-oluşturulur-ve-mediatr'a-gönderilir)
4. [Pipeline Behavior'lar Devreye Girer](#4-pipeline-behaviors-devreye-girer)
5. [Handler Bulunur ve Çağrılır](#5-handler-bulunur-ve-çağrılır)
6. [Repository ve Cache İşlemleri](#6-repository-ve-cache-işlemleri)
7. [Response Döner](#7-response-döner)

---

## 1. Başlangıç: HTTP Request Gelir

```
┌─────────────────────────────────────────────────────────────┐
│ ADIM 1: HTTP Request                                        │
│                                                              │
│ GET /basket/swn                                              │
│ Host: localhost:8003                                         │
│                                                              │
│ Kullanıcı "swn" kullanıcısının sepetini istiyor            │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
```

**Ne Oluyor:**
- Tarayıcı veya API client `/basket/swn` endpoint'ine GET isteği gönderir
- ASP.NET Core routing sistemi bu isteği yakalar
- `userName` parametresi `"swn"` olarak parse edilir

---

## 2. Endpoint Çağrılır

```csharp
// GetBasketEndpoints.cs - Satır 10-12
app.MapGet("/basket/{userName}", async (string userName, ISender sender) =>
{
    var result = await sender.Send(new GetBasketQuery(userName));
    
    var respose = result.Adapt<GetBasketResponse>();
    
    return Results.Ok(respose);
})
```

```
┌─────────────────────────────────────────────────────────────┐
│ ADIM 2: Endpoint Metodu Çağrılır                           │
│                                                              │
│ GetBasketEndpoints.cs - AddRoutes() metodu                  │
│                                                              │
│ Parametreler:                                               │
│   - userName = "swn" (route'dan gelir)                     │
│   - sender = ISender (Dependency Injection'dan gelir)       │
│                                                              │
│ İlk satır çalışır:                                          │
│   var result = await sender.Send(new GetBasketQuery("swn"));│
│                                                              │
│ ⚠️ DİKKAT: Bu noktada MediatR pipeline'ı başlar!          │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
```

**Ne Oluyor:**
- ASP.NET Core `ICarterModule` sistemi sayesinde endpoint bulunur
- `GetBasketEndpoints.AddRoutes()` metodu çalışır
- Route parametresi `{userName}` → `"swn"` olarak parse edilir
- `ISender` Dependency Injection'dan inject edilir (MediatR'dan gelir)
- **ÖNEMLİ:** `sender.Send()` çağrıldığında MediatR pipeline'ı devreye girer

---

## 3. Query Oluşturulur ve MediatR'a Gönderilir

```csharp
// GetBasketHandler.cs - Satır 3
public record GetBasketQuery(string UserName) : IQuery<GetBasketResult>;
```

```
┌─────────────────────────────────────────────────────────────┐
│ ADIM 3: Query Nesnesi Oluşturulur                          │
│                                                              │
│ new GetBasketQuery("swn")                                   │
│                                                              │
│ Sonuç:                                                      │
│   GetBasketQuery {                                          │
│     UserName = "swn"                                        │
│   }                                                         │
│                                                              │
│ Query'nin implement ettiği interface'ler:                  │
│   ✅ IQuery<GetBasketResult>                                │
│   ✅ IRequest<GetBasketResult> (IQuery'den inherit)        │
│                                                              │
│ MediatR şunu kontrol eder:                                  │
│   "Bu bir IRequest<TResponse> mi?"                         │
│   → EVET! ✅ IRequest<GetBasketResult>                     │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
```

**Ne Oluyor:**
- `GetBasketQuery` bir `record` tipi (C# 9.0+)
- Primary constructor ile `userName` parametresi alır
- `IQuery<GetBasketResult>` implement eder
- `IQuery<TResponse>` → `IRequest<TResponse>` implement eder (BuildingBlocks.CQRS)
- MediatR bu query'yi bir `IRequest<GetBasketResult>` olarak tanır
- Pipeline başlatılır

---

## 4. Pipeline Behavior'lar Devreye Girer

**ÖNEMLİ:** MediatR, handler'ı çağırmadan önce kayıtlı behavior'ları çalıştırır!

### 4.1. Behavior Kayıtları (Program.cs)

```csharp
// Program.cs - Satır 13-18
builder.Services.AddMediatR(config =>
{
    config.RegisterServicesFromAssembly(assembly);
    config.AddOpenBehavior(typeof(ValidationBehavior<,>));  // 2. sırada çalışır
    config.AddOpenBehavior(typeof(LoggingBehavior<,>));      // 1. sırada çalışır
});
```

**Sıralama:**
1. **LoggingBehavior** (önce eklenmiş → önce çalışır)
2. **ValidationBehavior** (sonra eklenmiş → sonra çalışır)
3. **Handler** (en son çalışır)

---

### 4.2. ADIM 4.1: LoggingBehavior Çalışır (Başlangıç)

```csharp
// LoggingBehavior.cs - Satır 12-20
public async Task<TResponse> Handle(
    TRequest request,           // GetBasketQuery("swn")
    RequestHandlerDelegate<TResponse> next,  // Sonraki adım
    CancellationToken cancellationToken)
{
    // 1. Başlangıç logu yaz:
    logger.LogInformation(
        "[START] Handle request={Request} - Response={Response} - RequestData={RequestData}",
        typeof(TRequest).Name,        // "GetBasketQuery"
        typeof(TResponse).Name,       // "GetBasketResult"
        request);                      // GetBasketQuery { UserName = "swn" }
    
    // 2. Timer başlat:
    var timer = new Stopwatch();
    timer.Start();
    
    // 3. Sonraki adıma geç (ValidationBehavior):
    var response = await next();  // ← Burada ValidationBehavior'a gidilir
```

```
┌─────────────────────────────────────────────────────────────┐
│ ADIM 4.1: LoggingBehavior.Handle() - BAŞLANGIÇ             │
│                                                              │
│ Log yazılır:                                                │
│   [START] Handle request=GetBasketQuery                     │
│            - Response=GetBasketResult                       │
│            - RequestData=GetBasketQuery { UserName = "swn" }│
│                                                              │
│ Stopwatch başlatılır: timer.Start()                        │
│                                                              │
│ await next() çağrılır → ValidationBehavior'a geçilir       │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
```

**Ne Oluyor:**
- LoggingBehavior pipeline'ın ilk adımı
- Request hakkında bilgi loglanır (request tipi, response tipi, data)
- Performans ölçümü için timer başlatılır
- `next()` delegate'i çağrıldığında pipeline bir sonraki adıma (ValidationBehavior) geçer
- LoggingBehavior bu noktada bekler, response geldiğinde devam edecek

**Log Çıktısı (Bu aşamada):**
```
[START] Handle request=GetBasketQuery - Response=GetBasketResult - RequestData=GetBasketQuery { UserName = "swn" }
```

---

### 4.3. ADIM 4.2: ValidationBehavior Çalışır

```csharp
// ValidationBehavior.cs - Satır 11-27
public async Task<TResponse> Handle(
    TRequest request,           // GetBasketQuery("swn")
    RequestHandlerDelegate<TResponse> next,  // Sonraki adım (Handler)
    CancellationToken cancellationToken)
{
    // ⚠️ ÖNEMLİ: ValidationBehavior constraint'i:
    //   where TRequest : ICommand<TResponse>
    //
    // GetBasketQuery bir Query (IQuery), Command değil!
    // Bu yüzden ValidationBehavior ÇALIŞMAZ! ❌
    
    // Ama kod akışında şöyle olur:
    // Eğer GetBasketQuery bir Command olsaydı:
    //
    // var context = new ValidationContext<TRequest>(request);
    // var validationResults = await Task.WhenAll(
    //     validators.Select(v => v.ValidateAsync(context, cancellationToken)));
    //
    // var failures = validationResults
    //     .Where(r => r.Errors.Any())
    //     .SelectMany(r => r.Errors)
    //     .ToList();
    //
    // if (failures.Any())
    //     throw new ValidationException(failures);
    
    // ValidationBehavior constraint'i nedeniyle bu behavior
    // GetBasketQuery için ÇALIŞMAZ, direkt next() çağrılır:
    return await next();  // ← Handler'a geç
}
```

```
┌─────────────────────────────────────────────────────────────┐
│ ADIM 4.2: ValidationBehavior.Handle()                      │
│                                                              │
│ ValidationBehavior constraint kontrolü:                     │
│   where TRequest : ICommand<TResponse>                      │
│                                                              │
│ GetBasketQuery tipi kontrol edilir:                        │
│   GetBasketQuery implements IQuery<GetBasketResult>        │
│   GetBasketQuery implements ICommand<GetBasketResult>? ❌  │
│                                                              │
│ SONUÇ: GetBasketQuery bir Command değil!                   │
│        ValidationBehavior bu request için ÇALIŞMAZ!        │
│        Direkt next() çağrılır → Handler'a geçilir          │
│                                                              │
│ Not: Eğer CreateProductCommand gibi bir Command olsaydı,   │
│      burada validation yapılacaktı!                        │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
```

**Ne Oluyor:**
- ValidationBehavior sadece `ICommand<TResponse>` implement eden request'ler için çalışır
- `GetBasketQuery` bir `IQuery<TResponse>` olduğu için validation yapılmaz
- Behavior direkt `next()` çağırarak handler'a geçer
- **Neden?** Query'ler genelde read-only işlemler, validation gerektirmez
- Command'ler (Create, Update, Delete) validation gerektirir

**Önemli Not:**
- Eğer `CreateProductCommand` gibi bir Command olsaydı:
  1. FluentValidation validators bulunurdu
  2. `ValidateAsync()` çağrılırdı
  3. Hata varsa `ValidationException` fırlatılırdı
  4. Başarılıysa handler'a geçilirdi

---

## 5. Handler Bulunur ve Çağrılır

### 5.1. Handler Bulma Süreci

```csharp
// GetBasketHandler.cs - Satır 6-14
public class GetBasketQueryHandler(IBasketRepository repository)
    : IQueryHandler<GetBasketQuery, GetBasketResult>
{
    public async Task<GetBasketResult> Handle(
        GetBasketQuery query, 
        CancellationToken cancellationToken)
    {
        var basket = await repository.GetBasket(query.UserName);
        return new GetBasketResult(basket);
    }
}
```

```
┌─────────────────────────────────────────────────────────────┐
│ ADIM 5.1: MediatR Handler'ı Arar                           │
│                                                              │
│ MediatR şunu sorar:                                         │
│   "IRequestHandler<GetBasketQuery, GetBasketResult> kim?"  │
│                                                              │
│ DI Container'a bakar:                                       │
│   Program.cs - RegisterServicesFromAssembly(assembly)       │
│   → Assembly'deki tüm sınıfları tarar                       │
│   → GetBasketQueryHandler bulundu ✅                        │
│   → IRequestHandler<GetBasketQuery, GetBasketResult>        │
│     implement ediyor mu? EVET! ✅                           │
│                                                              │
│ Handler DI Container'dan alınır:                            │
│   GetBasketQueryHandler handler = DI.Get<...>()            │
│                                                              │
│ Handler'ın dependencies'i inject edilir:                    │
│   - IBasketRepository → CachedBasketRepository (Decorator) │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
```

**Ne Oluyor:**
- MediatR, request tipine göre handler arar
- `IRequestHandler<GetBasketQuery, GetBasketResult>` tipinde bir handler ister
- `RegisterServicesFromAssembly()` ile kayıt edilmiş handler'lar aranır
- `GetBasketQueryHandler` bulunur
- Dependency Injection'dan handler instance'ı alınır
- Handler'ın constructor parametreleri inject edilir:
  - `IBasketRepository` → `CachedBasketRepository` (Decorator Pattern sayesinde)

---

### 5.2. Handler Metodu Çağrılır

```
┌─────────────────────────────────────────────────────────────┐
│ ADIM 5.2: GetBasketQueryHandler.Handle() Çağrılır         │
│                                                              │
│ public async Task<GetBasketResult> Handle(                  │
│     GetBasketQuery query,        // { UserName = "swn" }    │
│     CancellationToken cancellationToken)                     │
│ {                                                           │
│     // İş mantığı başlar:                                   │
│     var basket = await repository.GetBasket("swn");        │
│                                                              │
│     // repository = CachedBasketRepository instance'ı       │
│     // (IBasketRepository tipinde, ama CachedBasketRepository│
│     //  Decorator Pattern ile sarılmış)                     │
│                                                              │
│     return new GetBasketResult(basket);                     │
│ }                                                           │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
```

**Ne Oluyor:**
- Handler'ın `Handle()` metodu çağrılır
- Query nesnesi parametre olarak geçilir: `GetBasketQuery { UserName = "swn" }`
- `repository.GetBasket("swn")` çağrılır
- **ÖNEMLİ:** `repository` aslında `CachedBasketRepository` instance'ı
- Decorator Pattern sayesinde önce cache kontrolü yapılır

---

## 6. Repository ve Cache İşlemleri

### 6.1. CachedBasketRepository.GetBasket() Çalışır

```csharp
// CachedBasketRepository.cs - Satır 10-19
public async Task<ShoppingCart> GetBasket(
    string userName, 
    CancellationToken cancellationToken = default)
{
    // 1. Cache'den kontrol et:
    var cachedBasket = await cache.GetStringAsync(userName, cancellationToken);
    
    // 2. Cache'de varsa direkt döndür:
    if (!string.IsNullOrEmpty(cachedBasket))
        return JsonSerializer.Deserialize<ShoppingCart>(cachedBasket)!;
    
    // 3. Cache'de yoksa PostgreSQL'den oku:
    var basket = await repository.GetBasket(userName, cancellationToken);
    
    // 4. Cache'e yaz (bir dahaki sefere cache'den gelsin):
    await cache.SetStringAsync(
        userName, 
        JsonSerializer.Serialize(basket), 
        cancellationToken);
    
    // 5. Basket'i döndür:
    return basket;
}
```

```
┌─────────────────────────────────────────────────────────────┐
│ ADIM 6.1: Cache Kontrolü                                   │
│                                                              │
│ Redis'e sorgu:                                              │
│   cache.GetStringAsync("swn")                               │
│                                                              │
│ Senaryo A: Cache HIT (Cache'de var) ✅                      │
│   ┌────────────────────────────────────────┐               │
│   │ Redis'den JSON string alınır:          │               │
│   │   "{ 'UserName': 'swn', 'Items': [...] }"              │
│   │                                         │               │
│   │ JsonSerializer.Deserialize() ile       │               │
│   │ ShoppingCart nesnesine çevrilir        │               │
│   │                                         │               │
│   │ return basket; // PostgreSQL'e gitmeden│               │
│   │                                          döndürülür ✅  │
│   └────────────────────────────────────────┘               │
│                                                              │
│ Senaryo B: Cache MISS (Cache'de yok) ❌                     │
│   ┌────────────────────────────────────────┐               │
│   │ PostgreSQL'e gidilir ↓                 │               │
│   └────────────────────────────────────────┘               │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼ (Eğer cache'de yoksa)
```

**Senaryo A: Cache HIT (Cache'de var)**
- Redis'den `"swn"` key'i ile JSON string alınır
- JSON deserialize edilir → `ShoppingCart` nesnesi
- PostgreSQL'e gidilmeden direkt döndürülür (Çok Hızlı! ⚡)

**Senaryo B: Cache MISS (Cache'de yok)**
- Redis'de `"swn"` key'i bulunamaz
- PostgreSQL'e gidilir (bir sonraki adım)

---

### 6.2. BasketRepository.GetBasket() Çalışır (Cache MISS durumunda)

```csharp
// BasketRepository.cs (PostgreSQL repository - Satır 6-11)
public async Task<ShoppingCart> GetBasket(
    string userName, 
    CancellationToken cancellationToken = default)
{
    // Marten ORM ile PostgreSQL'den oku (LoadAsync kullanır):
    var basket = await session.LoadAsync<ShoppingCart>(userName, cancellationToken);
    
    // Eğer yoksa exception fırlat:
    return basket is null ? throw new BasketNotFoundException(userName) : basket;
}
```

```
┌─────────────────────────────────────────────────────────────┐
│ ADIM 6.2: PostgreSQL'den Okuma (Cache MISS durumunda)      │
│                                                              │
│ Marten ORM sorgusu:                                         │
│   session.LoadAsync<ShoppingCart>("swn")                    │
│   → PostgreSQL'den document ID ile okur                     │
│                                                              │
│ Senaryo 1: Kayıt bulundu ✅                                 │
│   → ShoppingCart nesnesi döner                              │
│   → CachedBasketRepository'e döner                          │
│   → Cache'e yazılır (SetStringAsync)                        │
│                                                              │
│ Senaryo 2: Kayıt bulunamadı ❌                              │
│   → BasketNotFoundException("swn") exception fırlatılır    │
│   → Exception CustomExceptionHandler tarafından yakalanır  │
│   → HTTP 404 Not Found response döner                       │
│                                                              │
│ Cache'e yazılır:                                            │
│   cache.SetStringAsync("swn", JsonSerializer.Serialize(basket))│
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
```

**Ne Oluyor:**
- Marten ORM PostgreSQL'de `ShoppingCart` collection'ından okur
- Eğer kayıt varsa döner
- Eğer yoksa yeni bir `ShoppingCart` oluşturulur
- Sonuç `CachedBasketRepository`'e döner
- **ÖNEMLİ:** Sonuç cache'e yazılır (bir dahaki sefere cache'den gelsin)

---

## 7. Response Döner

### 7.1. Handler Response Oluşturur

```csharp
// GetBasketHandler.cs - Satır 11-13
var basket = await repository.GetBasket(query.UserName);
// basket = ShoppingCart { UserName = "swn", Items = [...] }

return new GetBasketResult(basket);
// GetBasketResult { Cart = ShoppingCart { ... } }
```

```
┌─────────────────────────────────────────────────────────────┐
│ ADIM 7.1: Handler Response Oluşturur                       │
│                                                              │
│ GetBasketResult {                                           │
│   Cart = ShoppingCart {                                     │
│     UserName = "swn",                                       │
│     Items = [ ... ]                                         │
│   }                                                         │
│ }                                                           │
│                                                              │
│ return new GetBasketResult(basket);                        │
│                                                              │
│ Response pipeline'a geri döner:                            │
│   GetBasketResult → ValidationBehavior → LoggingBehavior   │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
```

**Ne Oluyor:**
- `ShoppingCart` nesnesi `GetBasketResult` içine sarılır
- Handler'dan `GetBasketResult` döner
- Pipeline geri dönüş yolculuğuna başlar

---

### 7.2. ValidationBehavior Response'u Geçirir

```
┌─────────────────────────────────────────────────────────────┐
│ ADIM 7.2: ValidationBehavior Response'u Geçirir            │
│                                                              │
│ (ValidationBehavior zaten handler'a geçmişti, şimdi        │
│  sadece response'u geri döndürüyor)                         │
│                                                              │
│ return response;  // GetBasketResult                        │
│                                                              │
│ LoggingBehavior'a döner                                     │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
```

**Ne Oluyor:**
- ValidationBehavior handler'dan dönen response'u alır
- Herhangi bir işlem yapmadan bir önceki behavior'a (LoggingBehavior) döndürür

---

### 7.3. LoggingBehavior Response'u İşler ve Döndürür

```csharp
// LoggingBehavior.cs - Satır 20-29
var response = await next();  // Handler'dan response geldi ↑

timer.Stop();  // Timer durdur
var timeTaken = timer.Elapsed;

// Performans kontrolü (3 saniyeden uzunsa uyarı ver):
if (timeTaken.Seconds > 3)
    logger.LogWarning(
        "[PERFORMANCE] The request {Request} took {TimeTaken} seconds.",
        typeof(TRequest).Name, timeTaken.Seconds);

// Bitiş logu:
logger.LogInformation(
    "[END] Handled {Request} with {Response}", 
    typeof(TRequest).Name, typeof(TResponse).Name);

return response;  // GetBasketResult
```

```
┌─────────────────────────────────────────────────────────────┐
│ ADIM 7.3: LoggingBehavior Response'u İşler                 │
│                                                              │
│ Timer durdurulur:                                           │
│   timer.Stop()                                              │
│   timeTaken = Elapsed time (örn: 0.05 saniye)              │
│                                                              │
│ Performans kontrolü:                                        │
│   if (timeTaken.Seconds > 3)  // 0.05 < 3 ✅               │
│     → Uyarı verilmez                                        │
│                                                              │
│ Bitiş logu yazılır:                                         │
│   [END] Handled GetBasketQuery with GetBasketResult        │
│                                                              │
│ return response;  // GetBasketResult                        │
│                                                              │
│ sender.Send() metoduna döner                               │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
```

**Ne Oluyor:**
- Handler'dan dönen response alınır
- Timer durdurulur, süre hesaplanır
- Eğer 3 saniyeden uzun sürmüşse uyarı loglanır
- Bitiş logu yazılır
- Response bir önceki çağırana (sender.Send) döndürülür

**Log Çıktısı (Bu aşamada):**
```
[START] Handle request=GetBasketQuery - Response=GetBasketResult - RequestData=GetBasketQuery { UserName = "swn" }
[END] Handled GetBasketQuery with GetBasketResult
```

---

### 7.4. Endpoint Response Oluşturur

```csharp
// GetBasketEndpoints.cs - Satır 12-16
var result = await sender.Send(new GetBasketQuery(userName));
// result = GetBasketResult { Cart = ShoppingCart { ... } }

var respose = result.Adapt<GetBasketResponse>();
// GetBasketResponse { Cart = ShoppingCart { ... } }

return Results.Ok(respose);
```

> **📌 Not:** `result.Adapt<GetBasketResponse>()` nasıl çalışıyor? Detaylı açıklama için bkz: [MAPSTER-ADAPT-EXTENSION-METHOD.md](./MAPSTER-ADAPT-EXTENSION-METHOD.md)

---

```
┌─────────────────────────────────────────────────────────────┐
│ ADIM 7.4: Endpoint Response Oluşturur                      │
│                                                              │
│ sender.Send() metodundan dönen sonuç:                       │
│   result = GetBasketResult {                                │
│     Cart = ShoppingCart { UserName = "swn", Items = [...] } │
│   }                                                         │
│                                                              │
│ Mapping işlemi (Mapster kütüphanesi):                       │
│   result.Adapt<GetBasketResponse>()                         │
│   → GetBasketResponse { Cart = ... }                        │
│                                                              │
│ HTTP Response:                                               │
│   Status Code: 200 OK                                        │
│   Body: {                                                    │
│     "cart": {                                                │
│       "userName": "swn",                                     │
│       "items": [...]                                         │
│     }                                                        │
│   }                                                         │
│                                                              │
│ HTTP Response client'a döner                                │
└─────────────────────────────────────────────────────────────┘
```

**Ne Oluyor:**
- `sender.Send()` metodundan `GetBasketResult` döner
- Mapster kütüphanesi ile `GetBasketResult` → `GetBasketResponse` mapping yapılır
- HTTP 200 OK response oluşturulur
- JSON serialization ile response body oluşturulur
- HTTP response client'a döner

---

## 🔄 Tam Akış Özeti (Görsel)

```
1. HTTP Request
   GET /basket/swn
          │
          ▼
2. Endpoint Çağrılır
   GetBasketEndpoints.AddRoutes()
          │
          ▼
3. Query Oluşturulur
   new GetBasketQuery("swn")
          │
          ▼
4. MediatR Pipeline Başlar
   sender.Send(query)
          │
          ▼
5. LoggingBehavior (Başlangıç)
   ┌─────────────────────────┐
   │ Log: [START] ...        │
   │ Timer başlat            │
   │ await next() ──────────┼─┐
   └─────────────────────────┘ │
                               │
                               ▼
6. ValidationBehavior
   ┌─────────────────────────┐
   │ (Query olduğu için       │
   │  validation yok)        │
   │ await next() ──────────┼─┐
   └─────────────────────────┘ │
                               │
                               ▼
7. Handler Bulunur
   GetBasketQueryHandler
          │
          ▼
8. Repository Çağrılır
   CachedBasketRepository.GetBasket("swn")
          │
          ├─► Cache HIT? ──YES──► Redis'den dön
          │
          └─► Cache MISS ──NO──► PostgreSQL'den oku
                                      │
                                      └─► Cache'e yaz
          │
          ▼
9. Handler Response Oluşturur
   return new GetBasketResult(basket)
          │
          ▼
10. ValidationBehavior (Geri Dönüş)
    return response
          │
          ▼
11. LoggingBehavior (Geri Dönüş)
    ┌─────────────────────────┐
    │ Timer durdur            │
    │ Log: [END] ...          │
    │ return response ────────┼─┐
    └─────────────────────────┘ │
                                │
                                ▼
12. sender.Send() Sonuç Döner
    GetBasketResult
          │
          ▼
13. Endpoint Response Oluşturur
    result.Adapt<GetBasketResponse>()
          │
          ▼
14. HTTP Response Döner
    Results.Ok(response)
          │
          ▼
15. Client Response Alır
    { "cart": { ... } }
```

---

## 📊 Zaman Çizelgesi (Timeline)

```
Zaman ──────────────────────────────────────────────────────────▶

0ms    HTTP Request gelir
        │
5ms    Endpoint çağrılır
        │
10ms   Query oluşturulur
        │
15ms   LoggingBehavior: [START] log
        │   Timer başlat
        │
20ms   ValidationBehavior: (atlanır, Query olduğu için)
        │
25ms   Handler çağrılır
        │
30ms   CachedBasketRepository: Cache kontrolü
        │   ├─ Cache HIT: 40ms'de döner
        │   └─ Cache MISS: PostgreSQL'e gider (100ms)
        │
        │
        ▼ (Cache HIT senaryosu)
40ms   Handler response: GetBasketResult
        │
45ms   ValidationBehavior: response geçirir
        │
50ms   LoggingBehavior: Timer durdur, [END] log
        │
55ms   sender.Send() sonuç döner
        │
60ms   Endpoint: Mapping ve HTTP Response
        │
65ms   Client response alır ✅
```

---

## 🎯 Önemli Noktalar

### 1. Pipeline Behavior Sıralaması
- **LoggingBehavior** → **ValidationBehavior** → **Handler**
- Geri dönüşte ters sıra: **Handler** → **ValidationBehavior** → **LoggingBehavior**

### 2. ValidationBehavior Çalışmaz
- `GetBasketQuery` bir **Query** (IQuery)
- ValidationBehavior sadece **Command** (ICommand) için çalışır
- Bu yüzden validation atlanır

### 3. Cache-Aside Pattern
- Önce Redis cache kontrol edilir
- Cache'de yoksa PostgreSQL'den okunur
- Sonuç cache'e yazılır (bir dahaki sefere cache'den gelsin)

### 4. Decorator Pattern
- `IBasketRepository` → `BasketRepository` (PostgreSQL)
- `IBasketRepository` → `CachedBasketRepository` (Redis cache wrapper)
- `CachedBasketRepository` `BasketRepository`'yi sarar (Decorator)

### 5. Logging Otomatik
- Handler'da logging kodu yok
- LoggingBehavior otomatik log yazar
- Performance monitoring otomatik

---

## 📝 Kod Akış Özeti

```csharp
// 1. Endpoint
app.MapGet("/basket/{userName}", async (string userName, ISender sender) =>
{
    // 2. Query oluştur
    var query = new GetBasketQuery(userName);
    
    // 3. MediatR'a gönder (Pipeline başlar)
    var result = await sender.Send(query);
    //    ├─► LoggingBehavior: [START] log
    //    ├─► ValidationBehavior: (atlanır)
    //    ├─► GetBasketQueryHandler: repository.GetBasket()
    //    │      ├─► CachedBasketRepository: cache kontrolü
    //    │      │     ├─► Cache HIT: Redis'den dön
    //    │      │     └─► Cache MISS: PostgreSQL'den oku → Cache'e yaz
    //    │      └─► GetBasketResult döndür
    //    ├─► ValidationBehavior: response geçirir
    //    └─► LoggingBehavior: [END] log
    
    // 4. Mapping
    var response = result.Adapt<GetBasketResponse>();
    
    // 5. HTTP Response
    return Results.Ok(response);
});
```

---

## ✅ Sonuç

Bu endpoint çalışırken:
1. ✅ **LoggingBehavior** otomatik log yazar
2. ✅ **ValidationBehavior** Query olduğu için atlanır
3. ✅ **Handler** iş mantığını çalıştırır
4. ✅ **CachedBasketRepository** cache kontrolü yapar
5. ✅ **Cache HIT** durumunda çok hızlı response döner
6. ✅ **Cache MISS** durumunda PostgreSQL'den okur ve cache'e yazar
7. ✅ Tüm pipeline otomatik çalışır, handler sadece iş mantığına odaklanır

---

*Son Güncelleme: _______________*

