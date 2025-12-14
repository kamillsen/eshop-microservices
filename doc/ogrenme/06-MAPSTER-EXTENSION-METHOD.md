# Mapster ve Extension Method Kavramı

> **Konu:** `result.Adapt<GetBasketResponse>()` nasıl çalışıyor?  
> **Soru:** `Adapt` metodu `result` nesnesinin içinden mi geliyor?

---

## 📋 İçindekiler

1. [Temel Soru](#temel-soru)
2. [GetBasketResult'ın Yapısı](#getbasketresultın-yapısı)
3. [Adapt Extension Method](#adapt-extension-method)
4. [Extension Method Syntax vs Normal Method Call](#extension-method-syntax-vs-normal-method-call)
5. [Compiler'ın Yaptığı Dönüşüm](#compilerın-yaptığı-dönüşüm)
6. [Nasıl Erişiyoruz?](#nasıl-erişiyoruz)
7. [Görsel Açıklama](#görsel-açıklama)
8. [.NET'teki Diğer Extension Method Örnekleri](#nettteki-diğer-extension-method-örnekleri)
9. [Özet](#özet)

---

## Temel Soru

**Soru:** `result.Adapt<GetBasketResponse>()` yazdığımızda, `Adapt` metodu `result` nesnesinin içinden mi geliyor?

**Cevap:** **Hayır!** `Adapt` metodu `GetBasketResult` içinde yok. Bu bir **Extension Method** ve Mapster kütüphanesinden geliyor.

---

## GetBasketResult'ın Yapısı

```csharp
// GetBasketHandler.cs - Satır 4
public record GetBasketResult(ShoppingCart Cart);
```

`GetBasketResult` sadece bir `record` tipi:
- ✅ Sadece `Cart` property'si var
- ❌ `Adapt` metodu yok!

**Kod Örneği:**

```csharp
// GetBasketEndpoints.cs - Satır 12-14
var result = await sender.Send(new GetBasketQuery(userName));
// result tipi: GetBasketResult { Cart = ShoppingCart { ... } }

var respose = result.Adapt<GetBasketResponse>();
//         ↑
//         Adapt metodu result'ın içinde değil!
```

---

## Adapt Extension Method

### Mapster Kütüphanesindeki Tanım

`Adapt` metodu Mapster kütüphanesinde extension method olarak tanımlı:

```csharp
// Mapster kütüphanesinin içinde (kaynak kod örneği)
namespace Mapster;

public static class TypeAdapter
{
    // Extension Method:
    public static TDestination Adapt<TDestination>(
        this object source)  // ← this parametresi extension method yapar!
    {
        // Mapping mantığı burada
        return TypeAdapter.Adapt<TDestination>(source);
    }
}
```

**Önemli Nokta:** `this object source` parametresi, bunu extension method yapar!

### Extension Method Nedir?

**Extension Method**, C#'ın bir özelliğidir:
- Mevcut bir tip'e (burada `object`) yeni metodlar eklemeni sağlar
- Tip'in kaynak koduna dokunmadan metod ekleyebilirsin
- `this` keyword'ü ile tanımlanır
- Sanki tip'in kendi metodu gibi kullanılabilir

---

## Extension Method Syntax vs Normal Method Call

### İki Kullanım Aynı Sonucu Verir

```csharp
// Yöntem 1: Extension Method Syntax (kısa ve okunabilir) ✅
var response = result.Adapt<GetBasketResponse>();
//          ↑
//          Sanki result'ın içindeymiş gibi görünüyor
//          Ama aslında Mapster'dan geliyor!

// Yöntem 2: Normal Method Call (uzun ama aynı)
var response = TypeAdapter.Adapt<GetBasketResponse>(result);
//                          ↑
//                          Bu şekilde de çağrılabilir
```

**Hangisi Daha İyi?**

- **Extension Method Syntax** (Yöntem 1) ✅
  - Daha okunabilir
  - Daha kısa
  - IntelliSense desteği daha iyi
  - Akış daha doğal (`result.Adapt()` vs `Adapt(result)`)

---

## Compiler'ın Yaptığı Dönüşüm

### Gerçekte Ne Oluyor?

```csharp
// Sen yazdığın:
result.Adapt<GetBasketResponse>()

// Compiler şuna çevirir:
TypeAdapter.Adapt<GetBasketResponse>(result)
```

**Yani:**
- `result.Adapt()` aslında `TypeAdapter.Adapt(result)` çağrısıdır!
- Extension method sadece bir syntax sugar'dır (şeker sözdizimi)
- Compiler arka planda normal static method call'a çevirir

### Compiler Adımları

```
1. result.Adapt<GetBasketResponse>() kodunu görür
   ↓
2. Adapt metodunun bir extension method olduğunu anlar
   ↓
3. result'ın tipini kontrol eder: GetBasketResult
   ↓
4. Mapster namespace'inde Adapt extension method'u arar
   ↓
5. Bulur: TypeAdapter.Adapt<TDestination>(this object source)
   ↓
6. Dönüştürür: TypeAdapter.Adapt<GetBasketResponse>(result)
   ↓
7. Derlenmiş koda bu şekilde yazar
```

---

## Nasıl Erişiyoruz?

### 1. Global Using Statement

**GlobalUsing.cs - Satır 5:**
```csharp
global using Mapster;
```

**Ne Yapıyor:**
- `global using Mapster;` sayesinde tüm dosyalarda Mapster namespace'i aktif
- Extension method'lar namespace aktif olduğunda otomatik kullanılabilir
- Her dosyada `using Mapster;` yazmaya gerek yok

### 2. NuGet Paketi Referansı

**BuildingBlocks.csproj - Satır 13:**
```xml
<PackageReference Include="Mapster" Version="7.4.0" />
```

**Basket.API.csproj - Satır 27:**
```xml
<ProjectReference Include="..\..\..\BuildingBlocks\BuildingBlocks\BuildingBlocks.csproj" />
```

**Akış:**
- Mapster NuGet paketi `BuildingBlocks.csproj` içinde referans edilmiş
- `Basket.API.csproj` → `BuildingBlocks.csproj`'yi referans ediyor
- Basket.API dolaylı olarak Mapster'a erişebilir

### 3. Tam Erişim Yolu

```
GetBasketEndpoints.cs
    │
    ├─► GlobalUsing.cs → global using Mapster;
    │   ↓
    │   Mapster namespace aktif
    │
    ├─► BuildingBlocks.csproj → Mapster NuGet paketi
    │   ↓
    │   Mapster kütüphanesi yüklü
    │
    └─► TypeAdapter.Adapt<T>() extension method erişilebilir
        ↓
        result.Adapt<GetBasketResponse>() kullanılabilir ✅
```

---

## Görsel Açıklama

### Kod Akış Diyagramı

```
result.Adapt<GetBasketResponse>()
│      │
│      └─► Bu metod result'ın içinde YOK!
│          ↓
│          Mapster.TypeAdapter sınıfında extension method olarak tanımlı
│          ↓
│          this object source parametresi ile extension method
│          ↓
│          Compiler bunu şuna çevirir:
│          TypeAdapter.Adapt<GetBasketResponse>(result)
│
└─► result = GetBasketResult { Cart = ShoppingCart { ... } }
    └─► Sadece bir record, içinde Adapt metodu yok!
```

### Senaryo Karşılaştırması

#### Senaryo A: Adapt Metodu result'ın İçinde Olsaydı (Gerçek Değil)

```csharp
// ❌ BÖYLE OLSAYDI (ama değil):
public record GetBasketResult(ShoppingCart Cart)
{
    // Burada Adapt metodu olsaydı:
    public GetBasketResponse Adapt<GetBasketResponse>()
    {
        // Mapping kodu burada olurdu
        return new GetBasketResponse(this.Cart);
    }
}

// O zaman şöyle çağırırdık:
var response = result.Adapt<GetBasketResponse>();
//            ↑ result'ın kendi metodu olurdu
```

#### Senaryo B: Gerçek Durum (Extension Method)

```csharp
// ✅ GERÇEK DURUM:
public record GetBasketResult(ShoppingCart Cart);
// Sadece bu, başka bir şey yok!

// Mapster kütüphanesinde:
public static class TypeAdapter
{
    public static TDestination Adapt<TDestination>(this object source)
    {
        // Mapping burada
    }
}

// Kullanım (aynı görünüyor ama farklı):
var response = result.Adapt<GetBasketResponse>();
//            ↑ Extension method, result'ın içinde değil!
```

---

## .NET'teki Diğer Extension Method Örnekleri

### 1. LINQ Extension Methods

```csharp
var list = new List<int> { 1, 2, 3 };

// Count() bir extension method
var count = list.Count();  
//         ↑ list'in içinde Count() yok!
//         System.Linq.Enumerable sınıfından geliyor

// Where() bir extension method
var filtered = list.Where(x => x > 1);
//            ↑ list'in içinde Where() yok!
//            System.Linq.Enumerable sınıfından geliyor
```

**Gerçek Tanım:**
```csharp
// System.Linq.Enumerable sınıfında
public static int Count<TSource>(this IEnumerable<TSource> source)
{
    // ...
}
```

### 2. String Extension Methods

```csharp
string text = "hello";

// ToUpper() string'in kendi metodu
var upper = text.ToUpper();  
//        ↑ Bu gerçekten string'in içinde
//        System.String sınıfında tanımlı

// Ama şu bir extension method (eğer tanımlıysa):
var hasValue = text.IsNullOrEmpty();  
//             ↑ string'in içinde IsNullOrEmpty() yok!
//             Extension method olarak tanımlanmış olabilir
```

### 3. ASP.NET Core Extension Methods

```csharp
// app.MapGet() bir extension method
app.MapGet("/basket", () => "Hello");
//   ↑
//   IEndpointRouteBuilder'ın içinde MapGet() yok!
//   Microsoft.AspNetCore.Builder sınıfından geliyor

// app.UseAuthentication() bir extension method
app.UseAuthentication();
//   ↑
//   IApplicationBuilder'ın içinde UseAuthentication() yok!
//   Microsoft.AspNetCore.Builder sınıfından geliyor
```

---

## Kod Örneği: GetBasket Endpoint'inde Kullanım

```csharp
// GetBasketEndpoints.cs - Satır 12-16
app.MapGet("/basket/{userName}", async (string userName, ISender sender) =>
{
    // 1. MediatR'dan sonuç al
    var result = await sender.Send(new GetBasketQuery(userName));
    // result tipi: GetBasketResult { Cart = ShoppingCart { ... } }
    
    // 2. Extension method ile mapping yap
    var response = result.Adapt<GetBasketResponse>();
    //         ↑
    //         Adapt extension method'u Mapster'dan geliyor
    //         Compiler bunu şuna çevirir:
    //         TypeAdapter.Adapt<GetBasketResponse>(result)
    //         response tipi: GetBasketResponse { Cart = ShoppingCart { ... } }
    
    // 3. HTTP Response döndür
    return Results.Ok(response);
});
```

---

## Özet

### Özet Tablo

| Soru | Cevap |
|------|-------|
| `result.Adapt()` nereden geliyor? | Mapster kütüphanesinden extension method olarak |
| `GetBasketResult` içinde var mı? | Hayır, içinde sadece `Cart` property'si var |
| Nasıl çalışıyor? | `this object` parametresi ile extension method |
| Compiler ne yapıyor? | `TypeAdapter.Adapt<GetBasketResponse>(result)` şeklinde çeviriyor |
| Neden böyle? | Daha okunabilir syntax için (`result.Adapt()` vs `TypeAdapter.Adapt(result)`) |
| Nasıl erişiyoruz? | `global using Mapster;` + BuildingBlocks referansı |
| Extension method nedir? | Mevcut bir tip'e kaynak kodunu değiştirmeden metod ekleme yöntemi |

### Ana Noktalar

1. **`Adapt` metodu `result` nesnesinin içinde değil**
   - Mapster kütüphanesinden geliyor
   - Extension method olarak tanımlı

2. **Extension Method Syntax**
   - `result.Adapt<T>()` → Sanki result'ın metodu gibi görünüyor
   - Ama gerçekte `TypeAdapter.Adapt<T>(result)` çağrısı

3. **Nasıl Erişiyoruz?**
   - `global using Mapster;` → Namespace aktif
   - `BuildingBlocks.csproj` → Mapster NuGet paketi
   - Extension method'lar otomatik kullanılabilir

4. **Faydaları**
   - Daha okunabilir kod
   - IntelliSense desteği
   - Tip'in kaynak koduna dokunmadan metod ekleme

---

## Sonuç

**Sonuç:** `Adapt` metodu `result` nesnesinin içinde değil. Mapster'dan gelen bir extension method ve `this object` parametresi sayesinde sanki `result`'ın metodu gibi kullanılabiliyor. Bu, C#'ın extension method özelliğidir ve kod okunabilirliğini artırır.

---

## İlgili Dosyalar

- **Kullanım Yeri:** `src/Services/Basket/Basket.API/Basket/GetBasket/GetBasketEndpoints.cs` (Satır 14)
- **Global Using:** `src/Services/Basket/Basket.API/GlobalUsing.cs` (Satır 5)
- **NuGet Paketi:** `src/BuildingBlocks/BuildingBlocks/BuildingBlocks.csproj` (Satır 13)
- **Mapster Dokümantasyonu:** https://github.com/MapsterMapper/Mapster

---

*Son Güncelleme: _______________*

