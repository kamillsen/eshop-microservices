# Bölüm 3: RabbitMQ ile Mesajlaşma

> **Durum**: 🔴 Başlanmadı | 🟡 Devam Ediyor | 🟢 Tamamlandı
> 
> **Tarih**: _______________

---

## Hedef

Mikroservisler arası asenkron iletişimi (message broker) anlamak ve RabbitMQ'yu kullanabilmek.

---

## Teori Bölümü

### Message Broker Nedir?

**Kendi tanımım:**
```
(Araştır ve kendi cümlelerinle yaz)



```

### Senkron vs Asenkron İletişim

**Senkron (HTTP):**
```
Avantajları:


Dezavantajları:


```

**Asenkron (Message Broker):**
```
Avantajları:


Dezavantajları:


```

### RabbitMQ Temel Kavramlar

**Producer (Üretici):**
```
Mesajı gönderen servis


```

**Consumer (Tüketici):**
```
Mesajı alan ve işleyen servis


```

**Queue (Kuyruk):**
```
Mesajların beklediği yer


```

**Exchange:**
```
Mesajları kuyruklara yönlendiren bileşen


```

### MassTransit Nedir?

**Tanım:**
```


```

**Neden doğrudan RabbitMQ yerine MassTransit:**
```


```

---

## Kod İnceleme

### PUBLISHER (Mesaj Gönderen) - Basket Servisi

#### 1. BasketCheckoutEvent.cs

**Dosya Yolu**: `src/BuildingBlocks/BuildingBlocks.Messaging/Events/BasketCheckoutEvent.cs`

**Event modelinde hangi bilgiler var:**
```csharp
// Kopyala ve açıkla



```

**Neden ayrı bir "Event" sınıfı:**
```


```

---

#### 2. CheckoutBasketHandler.cs

**Dosya Yolu**: `src/Services/Basket/Basket.API/Basket/CheckoutBasket/CheckoutBasketHandler.cs`

**Satır Satır Analiz:**

```csharp
// IPublishEndpoint ne işe yarıyor?


// Event nasıl oluşturuluyor?


// Publish metodu ne yapıyor?


```

**Mesaj gönderme akışı:**
```
1. Kullanıcı checkout yapar
2. 
3. 
4. 
```

---

#### 3. Program.cs - MassTransit Kaydı (Basket)

**Dosya Yolu**: `src/Services/Basket/Basket.API/Program.cs`

**MassTransit nasıl yapılandırılmış:**
```csharp
// İlgili satırları kopyala ve açıkla



```

---

### CONSUMER (Mesaj Alan) - Ordering Servisi

#### 1. BasketCheckoutEventHandler.cs

**Dosya Yolu**: `src/Services/Ordering/Ordering.Application/Orders/EventHandlers/Integration/BasketCheckoutEventHandler.cs`

**Satır Satır Analiz:**

```csharp
// IConsumer<T> interface'i ne işe yarıyor?


// Consume metodu nasıl çalışıyor?


// Gelen mesajdan sipariş nasıl oluşturuluyor?


```

---

#### 2. Program.cs - Consumer Kaydı (Ordering)

**Dosya Yolu**: `src/Services/Ordering/Ordering.API/Program.cs`

**Consumer nasıl kaydedilmiş:**
```csharp
// İlgili satırları kopyala ve açıkla



```

---

## Pratik Çalışmalar

### RabbitMQ Dashboard Kullanımı

**URL**: http://localhost:15672
**Kullanıcı**: guest
**Şifre**: guest

**Overview Sekmesi:**
```
Ne gördüm:


```

**Queues Sekmesi:**
```
Hangi kuyruklar var:


```

**Exchanges Sekmesi:**
```
Hangi exchange'ler var:


```

---

### Deney 1: Checkout Yaparak Mesaj Gözlemleme

```bash
# 1. RabbitMQ Dashboard'u aç (Queues sekmesi)

# 2. Web'den checkout yap

# 3. Queue'da ne gördüm:


# 4. Mesaj içeriği (Get Message ile):


```

---

### Deney 2: Ordering Servisini Durdur, Mesajın Beklediğini Gör

```bash
# 1. Ordering servisini durdur:
docker compose stop ordering.api

# 2. Web'den checkout yap

# 3. RabbitMQ'da mesaj sayısı:


# 4. Ordering'i başlat:
docker compose start ordering.api

# 5. Mesaj işlendi mi:


# 6. Yeni sipariş oluştu mu:
curl http://localhost:6003/orders
# Sonuç:


```

---

### Deney 3: Log'ları İzleyerek Akışı Takip Et

```bash
# Terminal 1 - Basket API logları:
docker compose logs -f basket.api

# Terminal 2 - Ordering API logları:
docker compose logs -f ordering.api

# Checkout yaptığımda:

# Basket loglarında ne gördüm:


# Ordering loglarında ne gördüm:


```

---

## Mesaj Akış Diyagramı

**Kendi çizimim:**
```
(Aşağıdaki şablonu doldurun veya kendi diyagramınızı çizin)

[Kullanıcı] 
    │
    ▼
[Shopping.Web] ──checkout──► [?]
                                │
                                ▼
                            [?] ──mesaj──► [?]
                                              │
                                              ▼
                                          [?] ──sipariş──► [?]
```

---

## Öğrendiğim Kavramlar

### Publish/Subscribe Pattern

**Nedir:**
```


```

**Bu projede nasıl kullanılmış:**
```


```

### Event-Driven Architecture

**Nedir:**
```


```

**Faydaları:**
```


```

### Message Durability (Dayanıklılık)

**Mesaj kaybolur mu:**
```


```

---

## Sorular ve Cevaplar

**S1: RabbitMQ çökerse mesajlar kaybolur mu?**
```
Cevap:


```

**S2: Aynı mesaj iki kez işlenirse ne olur?**
```
Cevap (Idempotency):


```

**S3: Consumer hata verirse mesaj ne olur?**
```
Cevap (Retry, Dead Letter Queue):


```

**S4: Birden fazla consumer olursa mesaj kime gider?**
```
Cevap:


```

---

## Özet

Bu bölümde öğrendiklerim:

1. Message Broker: 
2. RabbitMQ: 
3. MassTransit: 
4. Publisher/Consumer: 
5. Event-Driven Architecture: 

---

## Sonraki Adım

✅ Bu bölümü tamamladığımda `04-butunlestirme.md` dosyasına geçeceğim.

---

*Notlar:*


