# CQRS Pattern ve MediatR Kütüphanesi

> **Durum**: 🔴 Başlanmadı | 🟡 Devam Ediyor | 🟢 Tamamlandı
> 
> **Tarih**: _______________

---

## İçindekiler

1. [MediatR Nedir?](#mediatr-nedir)
2. [Kütüphane Yapısı](#kütüphane-yapısı)
3. [Interface Hiyerarşisi](#interface-hiyerarşisi)
4. [Tam Akış - Adım Adım](#tam-akış---adım-adım)
5. [Pipeline Behaviors (Otomatik Validation ve Logging)](#pipeline-behaviors-otomatik-validation-ve-logging)
6. [Handler Nasıl Bulunur?](#handler-nasıl-bulunur)
7. [Where Constraint Açıklaması](#where-constraint-açıklaması)
8. [Sık Sorulan Sorular](#sık-sorulan-sorular)

---

## MediatR Nedir?

**MediatR**, .NET için bir **Mediator Pattern** kütüphanesidir. İstekleri (request) handler'lara yönlendirir ve handler'ları otomatik bulup çağırır.

### Avantajları:

- **Loose Coupling**: Controller ve business logic arasında gevşek bağlantı
- **Separation of Concerns**: İş mantığı endpoint'lerden ayrılır
- **Otomatik Handler Bulma**: Handler'ları otomatik bulur ve çağırır
- **Pipeline Behavior**: Validation, logging gibi işlemler eklenebilir

### NuGet Paketi:

```
MediatR (Version 12.2.0)
```

**Projede Kullanımı:**
- `BuildingBlocks.csproj` içinde referans edilmiş
- `Program.cs` içinde `AddMediatR()` ile kaydedilmiş

---

## Kütüphane Yapısı

### 1. IRequest<TResponse> Interface

**Kaynak:** MediatR kütüphanesinden (NuGet paketi)

```csharp
// MediatR kütüphanesinden
public interface IRequest<out TResponse> : IBaseRequest
{
    // Boş interface (marker interface)
}
```

**Ne Yapıyor:**
- Marker interface (işaretleyici)
- "Bu bir Request'dir" der
- MediatR bunu tanır ve işler

**Generic Parametre:**
- `TResponse`: Request'in döndüreceği sonuç tipi (metadata olarak)

**Örnek:**
```csharp
// GetBasketQuery → IRequest<GetBasketResult>
public record GetBasketQuery(string UserName) : IQuery<GetBasketResult>;
// IQuery<GetBasketResult> → IRequest<GetBasketResult> ✅
```

**TResponse Nasıl Anlaşılıyor?**

`IRequest<TResponse>` interface'i içi boş (marker interface). TResponse, handler ile eşleştirme için kullanılır:

```csharp
// 1. Query'de TResponse belirtilir:
public record GetBasketQuery(string UserName) : IQuery<GetBasketResult>;
//                                                     ↑
//                                         TResponse = GetBasketResult

// 2. Handler'da constraint ile eşleşir:
public interface IRequestHandler<in TRequest, TResponse>
    where TRequest : IRequest<TResponse>  // ← TResponse buradan alınır
{
    Task<TResponse> Handle(...);  // ← TResponse burada döndürülür
}

// 3. MediatR eşleştirme yapar:
// GetBasketQuery → IRequest<GetBasketResult>
// IRequestHandler<GetBasketQuery, GetBasketResult> handler'ı bulur
// Handle metodu GetBasketResult döndürür ✅
```

**Özet:** TResponse, IRequest'te sadece metadata'dır. Gerçek kullanımı IRequestHandler'ın constraint'i ve Handle metodundadır.

---

### 2. IRequestHandler<TRequest, TResponse> Interface

**Kaynak:** MediatR kütüphanesinden (NuGet paketi)

```csharp
// MediatR kütüphanesinden
public interface IRequestHandler<in TRequest, TResponse> 
    where TRequest : IRequest<TResponse>
{
    Task<TResponse> Handle(TRequest request, CancellationToken cancellationToken);
}
```

**Ne Yapıyor:**
- Handler'ların implement etmesi gereken interface
- `Handle` metodunu tanımlar
- MediatR bu interface'e göre handler'ları bulur

**Generic Parametreler:**
- `TRequest`: Request tipi (IRequest<TResponse> implement etmeli)
- `TResponse`: Dönüş tipi

**Constraint:**
- `where TRequest : IRequest<TResponse>`
- TRequest, IRequest<TResponse> implement etmeli

**Handle Metodu:**
- Her handler bu metodu implement etmek zorunda
- İş mantığı burada çalışır

---

### 3. ISender Interface

**Kaynak:** MediatR kütüphanesinden (NuGet paketi)

**Ne Yapıyor:**
- Request'leri göndermek için kullanılır
- Dependency Injection ile otomatik inject edilir

**Kullanım:**
```csharp
app.MapGet("/basket/{userName}", async (string userName, ISender sender) =>
{
    var result = await sender.Send(new GetBasketQuery(userName));
    return Results.Ok(result);
});
```

---

## Interface Hiyerarşisi

### Projeye Özel Interface'ler

```
IQuery<TResponse> (BuildingBlocks.CQRS)
    │
    │ : IRequest<TResponse> (inherits)
    ▼
IRequest<TResponse> (MediatR kütüphanesi)

---

IQueryHandler<TQuery, TResponse> (BuildingBlocks.CQRS)
    │
    │ : IRequestHandler<TQuery, TResponse> (inherits)
    ▼
IRequestHandler<TQuery, TResponse> (MediatR kütüphanesi)
    │
    │ Handle metodu burada tanımlı:
    ▼
Task<TResponse> Handle(TRequest request, CancellationToken cancellationToken)
```

### Tam Hiyerarşi Diyagramı

```
GetBasketQuery
    │
    │ implements
    ▼
IQuery<GetBasketResult> (BuildingBlocks.CQRS)
    │
    │ inherits
    ▼
IRequest<GetBasketResult> (MediatR)
    │
    │ MediatR tanır
    ▼
ISender.Send(query) → Handler bul
    │
    ▼
IRequestHandler<GetBasketQuery, GetBasketResult> (MediatR)
    │
    │ Handler implement eder
    ▼
GetBasketQueryHandler
    │
    │ implements
    ▼
IQueryHandler<GetBasketQuery, GetBasketResult> (BuildingBlocks.CQRS)
    │
    │ inherits
    ▼
IRequestHandler<GetBasketQuery, GetBasketResult> (MediatR)
```

---

## Tam Akış - Adım Adım

### Senaryo: GET /basket/swn İsteği

```
┌─────────────────────────────────────────────────────────────┐
│ ADIM 1: HTTP Request Gelir                                  │
│                                                              │
│ GET /basket/swn                                              │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ ADIM 2: Endpoint Çağrılır                                   │
│                                                              │
│ GetBasketEndpoints.cs - Satır 10-12:                        │
│                                                              │
│ app.MapGet("/basket/{userName}", async (string userName,    │
│     ISender sender) =>                                       │
│ {                                                           │
│     var query = new GetBasketQuery(userName);              │
│     var result = await sender.Send(query);                 │
│     return Results.Ok(result);                              │
│ })                                                          │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ ADIM 3: Query Oluşturulur ve MediatR'a Gönderilir          │
│                                                              │
│ var query = new GetBasketQuery("swn");                      │
│ var result = await sender.Send(query);                      │
│                                                              │
│ MediatR şunu kontrol eder:                                  │
│ "Bu query hangi interface'i implement ediyor?"              │
│                                                              │
│ query tipi: GetBasketQuery                                  │
│ query implements: IQuery<GetBasketResult>                  │
│ query implements: IRequest<GetBasketResult> ✅              │
│                                                              │
│ "Tamam, bu bir IRequest<GetBasketResult>!"                  │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ ADIM 4: MediatR Handler'ı Arar                              │
│                                                              │
│ MediatR şunu sorar:                                         │
│ "IRequestHandler<GetBasketQuery, GetBasketResult> kim?"    │
│                                                              │
│ DI Container'a bakar:                                       │
│ "IRequestHandler<GetBasketQuery, GetBasketResult> var mı?" │
│ "Evet! → GetBasketQueryHandler" ✅                         │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ ADIM 5: Handler Bulundu, Handle Metodu Çağrılır            │
│                                                              │
│ GetBasketQueryHandler handler = DI Container'dan al         │
│                                                              │
│ handler.Handle(query, cancellationToken) çağrılır:          │
│                                                              │
│ public async Task<GetBasketResult> Handle(                  │
│     GetBasketQuery query,                                   │
│     CancellationToken cancellationToken)                    │
│ {                                                           │
│     var basket = await repository.GetBasket(query.UserName);│
│     return new GetBasketResult(basket);                    │
│ }                                                           │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ ADIM 6: İş Mantığı Çalışır                                  │
│                                                              │
│ CachedBasketRepository.GetBasket() çağrılır:                │
│   - Redis cache kontrolü                                    │
│   - PostgreSQL'den okuma (gerekirse)                        │
│   - Cache'e yazma (gerekirse)                               │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ ADIM 7: Sonuç Döner                                         │
│                                                              │
│ GetBasketResult result = handler.Handle(...) sonucu         │
│                                                              │
│ sender.Send() metodundan döner:                             │
│ var result = await sender.Send(...);                        │
│ // result tipi: GetBasketResult ✅                         │
│                                                              │
│ var response = result.Adapt<GetBasketResponse>();           │
│ return Results.Ok(response);                                 │
└─────────────────────────────────────────────────────────────┘
```

---

## Pipeline Behaviors (Otomatik Validation ve Logging)

### Pipeline Behavior Nedir?

**Pipeline Behavior**, MediatR'ın bir özelliğidir. Handler'ların çalışmasından **önce** ve **sonra** otomatik olarak çalışan middleware benzeri yapılardır.

**Avantajları:**
- **Cross-Cutting Concerns**: Validation, logging, caching gibi işlemler handler'lardan ayrılır
- **DRY Principle**: Her handler'da aynı kodu yazmaya gerek yok
- **Otomatik Çalışma**: Handler çağrıldığında otomatik devreye girer

### 1. Behavior'ların Kayıt Edilmesi

**Program.cs - Satır 13-18:**
```csharp
builder.Services.AddMediatR(config =>
{
    config.RegisterServicesFromAssembly(assembly);
    config.AddOpenBehavior(typeof(ValidationBehavior<,>));  // ← Validation otomatik
    config.AddOpenBehavior(typeof(LoggingBehavior<,>));      // ← Logging otomatik
});
```

**Ne Yapıyor:**
- `AddOpenBehavior()` ile behavior'lar MediatR pipeline'ına ekleniyor
- Her handler çağrısında bu behavior'lar **otomatik** çalışır
- Sıralama önemli: Önce eklenen önce çalışır

**Sıralama:**
1. `LoggingBehavior` (önce eklenmiş → önce çalışır)
2. `ValidationBehavior` (sonra eklenmiş → sonra çalışır)
3. Handler (en son çalışır)

---

### 2. ValidationBehavior Nasıl Çalışır?

**Dosya:** `src/BuildingBlocks/BuildingBlocks/Behaviors/ValidationBehavior.cs`

```csharp
public class ValidationBehavior<TRequest, TResponse>
    (IEnumerable<IValidator<TRequest>> validators)
    : IPipelineBehavior<TRequest, TResponse>  // ← MediatR interface'i
    where TRequest : ICommand<TResponse>
{
    public async Task<TResponse> Handle(
        TRequest request, 
        RequestHandlerDelegate<TResponse> next,  // ← Sonraki adım (handler)
        CancellationToken cancellationToken)
    {
        // 1. Validation yap:
        var context = new ValidationContext<TRequest>(request);
        var validationResults = await Task.WhenAll(
            validators.Select(v => v.ValidateAsync(context, cancellationToken)));
        
        var failures = validationResults
            .Where(r => r.Errors.Any())
            .SelectMany(r => r.Errors)
            .ToList();
        
        // 2. Hata varsa exception fırlat:
        if (failures.Any())
            throw new ValidationException(failures);
        
        // 3. Yoksa devam et (handler'ı çağır):
        return await next();  // ← Handler'a geç
    }
}
```

**Ne Yapıyor:**
- Handler'dan **önce** validation çalışır
- FluentValidation kullanarak request'i doğrular
- Hata varsa handler'a **geçilmez**, exception fırlatılır
- Başarılıysa `next()` ile handler çağrılır

**Önemli Not:**
- Sadece `ICommand<TResponse>` için çalışır (Query'ler için validation yok)
- `where TRequest : ICommand<TResponse>` constraint'i var

---

### 3. LoggingBehavior Nasıl Çalışır?

**Dosya:** `src/BuildingBlocks/BuildingBlocks/Behaviors/LoggingBehavior.cs`

```csharp
public class LoggingBehavior<TRequest, TResponse>
    (ILogger<LoggingBehavior<TRequest, TResponse>> logger)
    : IPipelineBehavior<TRequest, TResponse>  // ← MediatR interface'i
    where TRequest : notnull, IRequest<TResponse>
    where TResponse : notnull
{
    public async Task<TResponse> Handle(
        TRequest request, 
        RequestHandlerDelegate<TResponse> next,  // ← Sonraki adım (handler)
        CancellationToken cancellationToken)
    {
        // 1. Başlangıç logu:
        logger.LogInformation("[START] Handle request={Request} - Response={Response} - RequestData={RequestData}",
            typeof(TRequest).Name, typeof(TResponse).Name, request);
        
        // 2. Timer başlat:
        var timer = new Stopwatch();
        timer.Start();
        
        // 3. Handler'ı çağır:
        var response = await next();  // ← Handler çalışır
        
        // 4. Timer durdur:
        timer.Stop();
        var timeTaken = timer.Elapsed;
        
        // 5. Performans uyarısı (3 saniyeden uzunsa):
        if (timeTaken.Seconds > 3)
            logger.LogWarning("[PERFORMANCE] The request {Request} took {TimeTaken} seconds.",
                typeof(TRequest).Name, timeTaken.Seconds);
        
        // 6. Bitiş logu:
        logger.LogInformation("[END] Handled {Request} with {Response}", 
            typeof(TRequest).Name, typeof(TResponse).Name);
        
        return response;
    }
}
```

**Ne Yapıyor:**
- Handler'dan **önce** başlangıç logu yazar
- Handler çalışırken **süreyi ölçer**
- Handler'dan **sonra** bitiş logu yazar
- Performans uyarısı verir (3 saniyeden uzunsa)

**Önemli Not:**
- Hem Query hem Command için çalışır
- `where TRequest : notnull, IRequest<TResponse>` constraint'i var

---

### 4. IPipelineBehavior Interface'i

**Kaynak:** MediatR kütüphanesinden (NuGet paketi)

```csharp
// MediatR kütüphanesinden
public interface IPipelineBehavior<in TRequest, TResponse>
{
    Task<TResponse> Handle(
        TRequest request, 
        RequestHandlerDelegate<TResponse> next,  // ← Sonraki adım
        CancellationToken cancellationToken);
}
```

**Nasıl Çalışır:**
- `next()` çağrıldığında sonraki behavior veya handler çalışır
- Behavior'lar **zincirleme** çalışır (ASP.NET Core middleware gibi)
- `next()` çağrılmazsa handler'a geçilmez

---

### 5. Pipeline Akışı - Detaylı Diyagram

**Senaryo:** `sender.Send(new GetBasketQuery("swn"))` çağrıldığında:

```
┌─────────────────────────────────────────────────────────────┐
│ sender.Send(query) çağrıldı                                 │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ ADIM 1: LoggingBehavior.Handle() çalışır                   │
│                                                              │
│ logger.LogInformation("[START] Handle request=GetBasketQuery│
│     - Response=GetBasketResult - RequestData=...");         │
│ timer.Start();                                               │
│ var response = await next();  // ← ValidationBehavior'a git │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ ADIM 2: ValidationBehavior.Handle() çalışır                │
│                                                              │
│ // GetBasketQuery bir Query, validation yok                 │
│ // (Sadece Command'ler için validation var)                 │
│ return await next();  // ← Handler'a git                    │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ ADIM 3: GetBasketQueryHandler.Handle() çalışır             │
│                                                              │
│ var basket = await repository.GetBasket(query.UserName);    │
│ return new GetBasketResult(basket);  // ← Sonuç döner      │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ ADIM 4: ValidationBehavior devam eder                       │
│                                                              │
│ return response;  // ← Response'u geçir                      │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ ADIM 5: LoggingBehavior devam eder                          │
│                                                              │
│ timer.Stop();                                                │
│ logger.LogInformation("[END] Handled GetBasketQuery...");   │
│ return response;  // ← Response'u döndür                   │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│ sender.Send() sonuç döner                                   │
│                                                              │
│ var result = await sender.Send(...);                        │
│ // result tipi: GetBasketResult ✅                         │
└─────────────────────────────────────────────────────────────┘
```

**Özet:**
- Behavior'lar **zincirleme** çalışır
- Her behavior `next()` çağırarak sonraki adıma geçer
- Handler en son çalışır
- Response geri dönerken behavior'lar **ters sırada** devam eder

---

### 6. Neden Handler'da Yazmaya Gerek Yok?

#### ❌ MediatR Olmadan (Eski Yöntem):

```csharp
public class GetBasketQueryHandler
{
    private readonly ILogger<GetBasketQueryHandler> _logger;
    
    public async Task<GetBasketResult> Handle(GetBasketQuery query, ...)
    {
        // Validation yazmak zorundasın ❌
        if (string.IsNullOrEmpty(query.UserName))
            throw new ValidationException("UserName is required");
        
        // Logging yazmak zorundasın ❌
        _logger.LogInformation("Getting basket for {UserName}", query.UserName);
        var startTime = DateTime.UtcNow;
        
        // İş mantığı:
        var basket = await repository.GetBasket(query.UserName);
        
        // Logging yazmak zorundasın ❌
        var duration = (DateTime.UtcNow - startTime).TotalSeconds;
        _logger.LogInformation("Basket retrieved for {UserName} in {Duration}s", 
            query.UserName, duration);
        
        return new GetBasketResult(basket);
    }
}
```

**Sorunlar:**
- Her handler'da aynı kod tekrar eder
- İş mantığı validation/logging ile karışır
- Kod okunabilirliği düşer

#### ✅ MediatR ile (Yeni Yöntem):

```csharp
public class GetBasketQueryHandler
{
    public async Task<GetBasketResult> Handle(GetBasketQuery query, ...)
    {
        // Validation otomatik ✅ (ValidationBehavior)
        // Logging otomatik ✅ (LoggingBehavior)
        
        // Sadece iş mantığına odaklan:
        var basket = await repository.GetBasket(query.UserName);
        return new GetBasketResult(basket);
    }
}
```

**Avantajlar:**
- Handler sadece iş mantığına odaklanır
- Validation ve logging otomatik çalışır
- Kod daha temiz ve okunabilir

---

### 7. Gerçek Örnek: GetBasketQuery Endpoint'i

**Endpoint:** `GetBasketEndpoints.cs - Satır 10-12`

```csharp
app.MapGet("/basket/{userName}", async (string userName, ISender sender) =>
{
    var result = await sender.Send(new GetBasketQuery(userName));
    // ↑ Bu çağrıda otomatik olarak:
    //   1. LoggingBehavior çalışır (başlangıç logu)
    //   2. ValidationBehavior çalışır (Query olduğu için validation yok)
    //   3. GetBasketQueryHandler çalışır (iş mantığı)
    //   4. ValidationBehavior devam eder
    //   5. LoggingBehavior devam eder (bitiş logu)
    
    var response = result.Adapt<GetBasketResponse>();
    return Results.Ok(response);
});
```

**Log Çıktısı (Otomatik):**
```
[START] Handle request=GetBasketQuery - Response=GetBasketResult - RequestData=GetBasketQuery { UserName = "swn" }
[END] Handled GetBasketQuery with GetBasketResult
```

---

### 8. Özet Tablo

| Öğe | Nerede | Ne Yapıyor | Ne Zaman Çalışır |
|------|--------|------------|------------------|
| **Kayıt** | `Program.cs` - Satır 16-17 | `AddOpenBehavior()` ile pipeline'a ekleniyor | Uygulama başlangıcında |
| **ValidationBehavior** | `Behaviors/ValidationBehavior.cs` | Handler'dan önce validation yapar | Her Command için |
| **LoggingBehavior** | `Behaviors/LoggingBehavior.cs` | Handler öncesi/sonrası log yazar | Her Request için |
| **IPipelineBehavior** | MediatR kütüphanesi | Behavior interface'i | - |
| **Otomatik Çalışma** | MediatR Pipeline | Her `sender.Send()` çağrısında otomatik | Her request'te |

---

### 9. Önemli Notlar

1. **Sıralama Önemli:**
   - Önce eklenen behavior önce çalışır
   - `LoggingBehavior` → `ValidationBehavior` → Handler

2. **ValidationBehavior Sadece Command'ler İçin:**
   - `where TRequest : ICommand<TResponse>` constraint'i var
   - Query'ler için validation yapılmaz

3. **LoggingBehavior Her Request İçin:**
   - Hem Query hem Command için çalışır
   - `where TRequest : notnull, IRequest<TResponse>` constraint'i var

4. **next() Çağrılmazsa:**
   - Handler'a geçilmez
   - Pipeline durur

---

## Handler Nasıl Bulunur?

### 1. RegisterServicesFromAssembly

**Program.cs - Satır 13-18:**
```csharp
builder.Services.AddMediatR(config =>
{
    config.RegisterServicesFromAssembly(assembly);
    config.AddOpenBehavior(typeof(ValidationBehavior<,>));
    config.AddOpenBehavior(typeof(LoggingBehavior<,>));
});
```

**Ne Yapıyor:**
- Assembly içindeki tüm sınıfları tarar
- `IRequestHandler<TRequest, TResponse>` implement eden sınıfları bulur
- Bu handler'ları Dependency Injection container'a kaydeder

**Adım Adım:**

```
RegisterServicesFromAssembly(assembly) çalıştığında:

1. assembly içindeki TÜM sınıfları tara
   │
   ├─ GetBasketQueryHandler bulundu ✅
   │  └─ IRequestHandler<GetBasketQuery, GetBasketResult> implement ediyor mu?
   │     └─ EVET! ✅
   │        └─ DI Container'a kaydet:
   │           IRequestHandler<GetBasketQuery, GetBasketResult> → GetBasketQueryHandler
   │
   ├─ StoreBasketCommandHandler bulundu ✅
   │  └─ IRequestHandler<StoreBasketCommand, StoreBasketResult> implement ediyor mu?
   │     └─ EVET! ✅
   │        └─ DI Container'a kaydet
   │
   └─ ... diğer handler'lar
```

### 2. Type Matching (Tip Eşleştirme)

**Önemli:** MediatR, handler'ı **isimle değil, tip eşleştirmesiyle** bulur!

#### ✅ Çalışan Örnekler:

```csharp
// Class ismi: GetBasketQueryHandler
public class GetBasketQueryHandler
    : IRequestHandler<GetBasketQuery, GetBasketResult>
// ✅ Çalışır

// Class ismi: A
public class A
    : IRequestHandler<GetBasketQuery, GetBasketResult>
// ✅ Çalışır (isim önemli değil!)

// Class ismi: BasketManager
public class BasketManager
    : IRequestHandler<GetBasketQuery, GetBasketResult>
// ✅ Çalışır (isim önemli değil!)
```

**Neden?**
- MediatR, `IRequestHandler<GetBasketQuery, GetBasketResult>` interface'ini implement eden sınıfı arar
- Class ismi önemli değil, interface implementasyonu önemli!

#### Naming Convention (İsimlendirme Kuralı)

**Neden GetBasketQueryHandler İsmi Kullanılıyor?**

Kod okunabilirliği için bir **naming convention** (isimlendirme kuralı). MediatR için zorunlu değil!

**Convention:**
```
{QueryName}Handler

Örnekler:
- GetBasketQuery → GetBasketQueryHandler
- StoreBasketCommand → StoreBasketCommandHandler
- DeleteBasketCommand → DeleteBasketCommandHandler
```

**Avantajları:**
1. Okunabilirlik: Hangi handler hangi query/command'i işliyor hemen anlaşılır
2. Consistency: Tüm projede aynı pattern
3. IntelliSense: IDE'de arama yaparken kolay bulunur

---

## Where Constraint Açıklaması

### IRequestHandler Interface Tanımı

```csharp
// MediatR kütüphanesinden
public interface IRequestHandler<in TRequest, TResponse> 
    where TRequest : IRequest<TResponse>
{
    Task<TResponse> Handle(TRequest request, CancellationToken cancellationToken);
}
```

### Önemli Ayrım

**İki farklı şey var:**

1. **IRequestHandler interface'i**
   - Bu interface, **IRequest'i implement ETMİYOR**
   - Kendisi başka bir interface

2. **TRequest generic parametresi**
   - `where TRequest : IRequest<TResponse>` kısmı
   - **TRequest'in** IRequest<TResponse> implement etmesi gerektiğini belirtir

### Where Constraint Ne Anlama Geliyor?

```csharp
where TRequest : IRequest<TResponse>
```

**Bu şu demek:**
- TRequest, IRequest<TResponse> interface'ini **implement etmeli**
- TRequest, IRequest<TResponse> tipinde (veya ondan türeyen) bir şey olmalı

### Görsel Açıklama

```
┌─────────────────────────────────────────────────────────┐
│ IRequestHandler<TRequest, TResponse>                    │
│ (Bu interface, IRequest'i implement ETMİYOR)           │
│                                                          │
│ where TRequest : IRequest<TResponse>                    │
│         ↑                                               │
│         Generic parametre (TRequest)                    │
│         Bu parametre IRequest<TResponse> olmalı!       │
└─────────────────────────────────────────────────────────┘
```

### Örnekler

#### ✅ Çalışan Kod:

```csharp
// GetBasketQuery → IRequest<GetBasketResult> ✅
public class GetBasketQueryHandler
    : IRequestHandler<GetBasketQuery, GetBasketResult>

// TRequest = GetBasketQuery
// GetBasketQuery : IRequest<GetBasketResult> ✅
// Constraint'i karşılıyor!
```

#### ❌ Çalışmayan Kod:

```csharp
// string → IRequest<int> ❌ (string, IRequest'i implement etmiyor)
public class XyzHandler
    : IRequestHandler<string, int>  // ❌ COMPILER HATASI!
```

### Constraint'in Amacı

```csharp
where TRequest : IRequest<TResponse>
```

**Ne Sağlıyor:**
1. **Type Safety**: Sadece IRequest<TResponse> implement eden tipler kullanılabilir
2. **Compile-time Kontrol**: Yanlış tip kullanılırsa derleyici hata verir
3. **MediatR'ın Tanıması**: MediatR sadece IRequest<T> tipindeki şeyleri tanır

---

## Gerçek Kod Örnekleri

### 1. Query Tanımı

```csharp
// GetBasketHandler.cs - Satır 3
public record GetBasketQuery(string UserName) : IQuery<GetBasketResult>;
```

**Interface Zinciri:** Bkz: [Interface Hiyerarşisi](#interface-hiyerarşisi) bölümü

### 2. Handler Tanımı

```csharp
// GetBasketHandler.cs - Satır 6-8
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

**Interface Zinciri:** Bkz: [Interface Hiyerarşisi](#interface-hiyerarşisi) bölümü

**Handle Metodu:**
- `IRequestHandler<TRequest, TResponse>` interface'inden geliyor
- Her handler bu metodu implement etmek zorunda

### 3. Endpoint'te Kullanım

```csharp
// GetBasketEndpoints.cs - Satır 10-12
app.MapGet("/basket/{userName}", async (string userName, ISender sender) =>
{
    var query = new GetBasketQuery(userName);
    var result = await sender.Send(query);  // MediatR'a gönderilir
    var response = result.Adapt<GetBasketResponse>();
    return Results.Ok(response);
});
```

**Akış:** Detaylı akış için bkz: [Tam Akış - Adım Adım](#tam-akış---adım-adım) bölümü

---

## Sık Sorulan Sorular

### S1: Handler'ları nasıl bulacak, nereden tanıyacak?

**Cevap:**
- `RegisterServicesFromAssembly()` assembly'yi tarar
- `IRequestHandler<TRequest, TResponse>` implement eden sınıfları bulur
- DI Container'a kaydeder
- Request geldiğinde DI Container'dan handler'ı alır

### S2: Class ismi GetBasketQueryHandler değil de A olsaydı bulabilir miydi?

**Cevap:**
- **Evet, bulurdu!**
- MediatR **isimle değil, tip eşleştirmesiyle** çalışır
- Class ismi önemli değil, `IRequestHandler<TRequest, TResponse>` implement ediyor mu önemli

### S3: İlla GetBasketQuery - GetBasketQueryHandler şeklinde mi olmalı?

**Cevap:**
- **Hayır, zorunlu değil!**
- Sadece bir **naming convention** (isimlendirme kuralı)
- Kod okunabilirliği için önerilir

### S4: IRequestHandler, IRequest'i implement ediyor mu?

**Cevap:**
- **Hayır!**
- `IRequestHandler` interface'i, `IRequest` interface'ini implement **ETMİYOR**
- Sadece generic parametresi `TRequest`, `IRequest<TResponse>` implement **ETMELİ**

### S5: Where constraint ne anlama geliyor?

**Cevap:**
- `where TRequest : IRequest<TResponse>`
- TRequest, IRequest<TResponse> interface'ini implement **ETMELİ**
- Type safety ve compile-time kontrol için

### S6: Handle metodu nereden geliyor?

**Cevap:**
- `IRequestHandler<TRequest, TResponse>` interface'inden geliyor
- MediatR kütüphanesinde tanımlı
- Her handler bu metodu implement etmek **ZORUNDA**

### S7: sender.Send() çağrıldığında ne oluyor?

**Cevap:**
1. Query tipi kontrol edilir
2. IRequest<TResponse> olduğu görülür
3. Handler aranır: `IRequestHandler<GetBasketQuery, GetBasketResult>`
4. DI Container'dan handler bulunur
5. `handler.Handle(query, cancellationToken)` çağrılır
6. Sonuç döner

---

## Özet Tablo

| Öğe | Nereden Geliyor | Ne İşe Yarar | Örnek |
|-----|----------------|--------------|-------|
| `IRequest<TResponse>` | MediatR NuGet paketi | Request marker interface | `IRequest<GetBasketResult>` |
| `IRequestHandler<TRequest, TResponse>` | MediatR NuGet paketi | Handler interface, Handle metodu tanımlı | `IRequestHandler<GetBasketQuery, GetBasketResult>` |
| `ISender` | MediatR NuGet paketi | Request gönderme interface'i | `sender.Send(query)` |
| `IQuery<TResponse>` | Projeye özel (BuildingBlocks.CQRS) | Query marker interface | `IQuery<GetBasketResult>` |
| `IQueryHandler<TQuery, TResponse>` | Projeye özel (BuildingBlocks.CQRS) | Query handler marker interface | `IQueryHandler<GetBasketQuery, GetBasketResult>` |
| `GetBasketQuery` | Projeye özel | Query nesnesi | `new GetBasketQuery("swn")` |
| `GetBasketQueryHandler` | Projeye özel | Handler sınıfı | `Handle()` metodu burada |

---

## Pipeline Behavior Best Practices - Kaynaklar

### 🔗 Resmi Kaynaklar

1. **MediatR Resmi GitHub Repository**
   - **URL:** https://github.com/jbogard/MediatR
   - **Açıklama:** MediatR'ın resmi kaynak kodu ve dokümantasyonu
   - **İçerik:** Pipeline Behavior örnekleri, wiki, issue'lar

2. **MediatR Resmi Wiki - Pipeline Behaviors**
   - **URL:** https://github.com/jbogard/MediatR/wiki
   - **Açıklama:** Resmi dokümantasyon, pipeline behavior'lar bölümü
   - **İçerik:** Detaylı açıklamalar ve örnekler

3. **DeepWiki - Pipeline Behaviors (Jimmy Bogard)**
   - **URL:** https://deepwiki.com/jbogard/MediatR/2.3-pipeline-behaviors
   - **Açıklama:** MediatR'ın yazarı Jimmy Bogard'ın detaylı dokümantasyonu
   - **İçerik:** Pipeline behavior pattern'leri, best practices

---

### 📚 Örnek Projeler ve Repository'ler

1. **MediatRPipelines (GitHub)**
   - **URL:** https://github.com/GabrieleTronchin/MediatRPipelines
   - **Açıklama:** Pipeline behavior'lar için örnek proje
   - **İçerik:** Logging, caching, validation, exception handling örnekleri

2. **NetCore-Clean-Architecture (GitHub)**
   - **URL:** https://github.com/INNVTV/NetCore-Clean-Architecture
   - **Açıklama:** Clean Architecture ile MediatR kullanımı
   - **İçerik:** CQRS, MediatR, Pipeline Behavior örnekleri

3. **eShopOnContainers (Microsoft)**
   - **URL:** https://github.com/dotnet-architecture/eShopOnContainers
   - **Açıklama:** Microsoft'un mikroservis örnek projesi
   - **İçerik:** MediatR, CQRS, Pipeline Behavior best practices

---

### 📖 Makaleler ve Tutorial'lar

1. **MediatR Pipeline Behaviors and Fluent Validation in .NET 8**
   - **URL:** https://mehmetozkaya.medium.com/mediatr-pipeline-behaviors-and-fluent-validation-in-net-8-microservices-363e3d464433
   - **Yazar:** Mehmet Ozkaya
   - **İçerik:** FluentValidation ile MediatR entegrasyonu, detaylı örnekler

2. **How to Use MediatR Pipeline Behaviours**
   - **URL:** https://garywoodfine.com/how-to-use-mediatr-pipeline-behaviours/
   - **Yazar:** Gary Woodfine
   - **İçerik:** Pipeline behavior'ların nasıl kullanılacağı, pratik örnekler

3. **Cross-Cutting Concerns with MediatR Pipeline Behaviors**
   - **URL:** https://anderly.com/2019/12/12/cross-cutting-concerns-with-mediatr-pipeline-behaviors/
   - **Yazar:** Adam Anderly
   - **İçerik:** Cross-cutting concerns kavramı ve uygulamaları

4. **Advanced Features of MediatR Package - Pipeline Behaviors**
   - **URL:** https://www.linkedin.com/pulse/advanced-features-mediatr-package-pipeline-behaviors
   - **İçerik:** Gelişmiş özellikler ve kullanım senaryoları

5. **The Best Behaviors of MediatR**
   - **URL:** https://medium.com/@mohsen_rajabi/the-best-behaviors-of-mediatr-2a590fe47def
   - **Yazar:** Mohsen Rajabi
   - **İçerik:** En yaygın kullanılan behavior'lar ve örnekleri

---

### 🎥 Video Tutorial'lar

1. **MediatR Pipeline Behavior in .NET - For Beginners**
   - **URL:** https://www.youtube.com/watch?v=km4W27ggQzY
   - **İçerik:** Başlangıç seviyesi pipeline behavior eğitimi

2. **5 Amazing Use Cases for MediatR Pipelines - Cross-Cutting Concerns**
   - **URL:** https://www.youtube.com/watch?v=Iql4yjHYRiA
   - **İçerik:** 5 farklı pipeline behavior kullanım senaryosu

---

### 📘 Microsoft Learn

1. **Implementing the microservice application layer using the Web API**
   - **URL:** https://learn.microsoft.com/en-us/dotnet/architecture/microservices/microservice-ddd-cqrs-patterns/microservice-application-layer-implementation-web-api
   - **İçerik:** Mikroservis mimarisi, MediatR, CQRS, Pipeline Behavior

---

### 🎯 Önerilen Okuma Sırası

1. **Başlangıç için:**
   - DeepWiki - Pipeline Behaviors (Jimmy Bogard'ın resmi dokümantasyonu)
   - YouTube: "MediatR Pipeline Behavior in .NET - For Beginners"

2. **Uygulamalı öğrenme için:**
   - MediatRPipelines GitHub repository (örnek kodları incele)
   - Mehmet Ozkaya'nın Medium makalesi (FluentValidation entegrasyonu)

3. **İleri seviye için:**
   - Gary Woodfine'ın makalesi (detaylı pratikler)
   - eShopOnContainers repository (Microsoft'un production-ready örneği)

---

## Kaynaklar (Genel MediatR)

- [MediatR GitHub](https://github.com/jbogard/MediatR)
- [MediatR Documentation](https://github.com/jbogard/MediatR/wiki)
- [CQRS Pattern](https://martinfowler.com/bliki/CQRS.html)
- [Mediator Pattern](https://refactoring.guru/design-patterns/mediator)

---

*Son Güncelleme: _______________*

