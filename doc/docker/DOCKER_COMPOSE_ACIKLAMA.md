# Docker Compose Dosyaları Açıklaması

Bu doküman, projedeki Docker Compose dosyalarının ne işe yaradığını ve nasıl çalıştığını açıklar.

---

## 📁 Dosya Yapısı

```
run-aspnetcore-microservices/src/
├── docker-compose.yml           ← Temel tanımlar
└── docker-compose.override.yml  ← Portlar, environment, bağımlılıklar
```

---

## 🎯 Docker Compose Nedir?

**Docker Compose**, birden fazla container'ı tek bir komutla yönetmek için kullanılan bir araçtır.

### Basit Örnek:
```yaml
# Tek bir servis tanımlamak yerine:
docker run -d -p 6001:8080 basket.api

# Compose ile tüm servisleri tanımlayıp:
docker compose up -d
# → Tüm servisler otomatik başlar!
```

---

## 📄 docker-compose.yml (Temel Tanımlar)

### Ne İçerir?

Bu dosya **temel servis tanımlarını** içerir:

1. **Hangi image'lar kullanılacak?**
   - `postgres:16` → PostgreSQL veritabanı
   - `redis` → Redis cache
   - `rabbitmq:management` → RabbitMQ message broker

2. **Hangi servisler build edilecek?**
   - `.NET` mikroservisleri (Dockerfile'lardan build edilir)
   - `catalog.api`, `basket.api`, `ordering.api`, vb.

3. **Hangi volumes oluşturulacak?**
   - `postgres_catalog` → Catalog veritabanı verileri
   - `postgres_basket` → Basket veritabanı verileri

### Örnek İçerik:

```yaml
services:
  catalogdb:
    image: postgres:16  # PostgreSQL image'ı kullan

  basket.api:
    image: ${DOCKER_REGISTRY-}basketapi
    build:
      context: .
      dockerfile: Services/Basket/Basket.API/Dockerfile  # Bu Dockerfile'dan build et
```

### Neden Ayrı?

- **Temizlik**: Temel yapıyı ayrı tutar
- **Yeniden Kullanılabilirlik**: Farklı ortamlar için farklı override dosyaları kullanılabilir
- **Okunabilirlik**: Dosya daha kısa ve anlaşılır kalır

---

## 📄 docker-compose.override.yml (Ortam Ayarları)

### Ne İçerir?

Bu dosya **ortam-spesifik ayarları** içerir:

1. **Port Yönlendirmeleri**
   ```yaml
   ports:
     - "6001:8080"  # Host:Container
   ```
   - Host makinenizdeki `6001` portu → Container içindeki `8080` portuna yönlenir
   - Tarayıcıda `http://localhost:6001` → Container'daki servise erişir

2. **Environment Variables (Ortam Değişkenleri)**
   ```yaml
   environment:
     - ASPNETCORE_ENVIRONMENT=Development
     - ConnectionStrings__Database=Server=basketdb;...
   ```
   - Servislerin çalışması için gerekli ayarlar
   - Veritabanı bağlantı string'leri
   - API key'ler, şifreler, vb.

3. **Bağımlılıklar (depends_on)**
   ```yaml
   depends_on:
     - basketdb
     - distributedcache
     - messagebroker
   ```
   - `basket.api` başlamadan önce bu servislerin hazır olması gerekir
   - Docker Compose otomatik sıralama yapar

4. **Container İsimleri**
   ```yaml
   container_name: basketdb
   ```
   - Container'a özel isim verir
   - `docker ps` komutunda bu isimle görünür

5. **Restart Politikaları**
   ```yaml
   restart: always
   ```
   - Container çökerse otomatik yeniden başlatır

### Neden Ayrı?

- **Ortam Ayrımı**: Development, Staging, Production için farklı override dosyaları
- **Gizlilik**: Şifreler ve hassas bilgiler override dosyasında (gitignore'a eklenebilir)
- **Esneklik**: Aynı temel yapı, farklı ayarlarla kullanılabilir

---

## 🔄 İki Dosya Nasıl Birleşir?

Docker Compose **otomatik olarak iki dosyayı birleştirir**:

```
docker-compose.yml (temel)
    +
docker-compose.override.yml (ayarlar)
    ↓
    Birleşik Yapılandırma
```

### Örnek Birleştirme:

**docker-compose.yml:**
```yaml
basket.api:
  image: basketapi
  build:
    dockerfile: Services/Basket/Basket.API/Dockerfile
```

**docker-compose.override.yml:**
```yaml
basket.api:
  ports:
    - "6001:8080"
  environment:
    - ConnectionStrings__Redis=distributedcache:6379
  depends_on:
    - distributedcache
```

**Sonuç (Docker Compose'un gördüğü):**
```yaml
basket.api:
  image: basketapi
  build:
    dockerfile: Services/Basket/Basket.API/Dockerfile
  ports:
    - "6001:8080"
  environment:
    - ConnectionStrings__Redis=distributedcache:6379
  depends_on:
    - distributedcache
```

---

## 🚀 `docker compose up -d` Komutu

### Ne Yapar?

1. **Dosyaları Okur**
   - `docker-compose.yml` ve `docker-compose.override.yml` dosyalarını okur
   - İki dosyayı birleştirir

2. **Image'ları Kontrol Eder**
   - Eğer image yoksa indirir (`postgres:16`, `redis`, vb.)
   - Eğer build gerekiyorsa Dockerfile'lardan build eder

3. **Container'ları Oluşturur**
   - Her servis için bir container oluşturur
   - Network'leri ayarlar (servisler birbirini bulabilir)

4. **Bağımlılık Sırasına Göre Başlatır**
   - `depends_on` listesine göre sıralama yapar
   - Önce veritabanları, sonra API'ler başlar

5. **Arka Planda Çalıştırır**
   - `-d` bayrağı sayesinde terminal bloke olmaz

### Komut Detayı:

```bash
docker compose up -d
```

- `docker compose` → Docker Compose aracını kullan
- `up` → Servisleri başlat
- `-d` → Detached mode (arka planda çalıştır)

---

## 📊 Servis Başlatma Sırası

Docker Compose, `depends_on` ayarlarına göre otomatik sıralama yapar:

```
1. catalogdb (PostgreSQL)
2. basketdb (PostgreSQL)
3. orderdb (SQL Server)
4. distributedcache (Redis)
5. messagebroker (RabbitMQ)
   ↓
6. discount.grpc (gRPC servisi)
   ↓
7. catalog.api (catalogdb'ye bağlı)
   ↓
8. basket.api (basketdb, distributedcache, discount.grpc, messagebroker'a bağlı)
   ↓
9. ordering.api (orderdb, messagebroker'a bağlı)
   ↓
10. yarpapigateway (catalog.api, basket.api, ordering.api'ye bağlı)
   ↓
11. shopping.web (yarpapigateway'e bağlı)
```

### Neden Bu Sıra Önemli?

- **Veritabanı hazır olmadan API başlarsa** → Bağlantı hatası
- **RabbitMQ hazır olmadan basket.api başlarsa** → Mesajlaşma hatası
- **API'ler hazır olmadan gateway başlarsa** → Yönlendirme hatası

Docker Compose bunu otomatik halleder!

---

## 🔌 Port Yönlendirme Açıklaması

### Format: `"HOST_PORT:CONTAINER_PORT"`

```yaml
ports:
  - "6001:8080"
```

### Ne Anlama Gelir?

```
Host Makine (Bilgisayarınız)          Container İçi
─────────────────────────────         ────────────────
localhost:6001  ────────────────►     basket.api:8080
     ↑                                    ↑
     │                                    │
Tarayıcıdan erişim              Container içinde çalışan servis
```

### Örnek:

1. **Tarayıcıda:** `http://localhost:6001` yazarsınız
2. **Docker:** Port 6001'i container içindeki 8080'e yönlendirir
3. **Container:** `basket.api` servisi 8080 portunda dinliyor
4. **Sonuç:** Sepet API'sine erişirsiniz!

### Neden 8080?

- .NET servisleri genellikle container içinde `8080` portunda çalışır
- Host makinede farklı portlar kullanılır (6000, 6001, 6002, vb.)
- Çakışma olmaz, her servis kendi portunda çalışır

---

## 🔗 Servisler Arası İletişim

### Container İçi İletişim:

Container'lar **servis isimleriyle** birbirini bulur:

```yaml
# basket.api içinden:
ConnectionStrings__Database=Server=basketdb;Port=5432;...
#                              ↑
#                    Servis ismi (container_name değil!)
```

### Örnek:

```yaml
# docker-compose.yml
basketdb:
  image: postgres:16

# docker-compose.override.yml
basketdb:
  container_name: basketdb  # Bu sadece görünür isim
```

**basket.api içinden bağlanırken:**
- ✅ `Server=basketdb` (servis ismi)
- ❌ `Server=catalogdb` (yanlış!)

### Network:

Docker Compose otomatik bir network oluşturur:
- Tüm servisler aynı network'te
- Birbirlerini servis isimleriyle bulabilirler
- `localhost` yerine servis ismi kullanılır

---

## 📝 Önemli Notlar

### 1. İlk Çalıştırmada:

- Image'lar indirilir (3-5 dakika sürebilir)
- .NET servisleri build edilir (ilk seferde uzun sürebilir)
- Veritabanları hazırlanır

### 2. Sonraki Çalıştırmalarda:

- Sadece container'lar başlatılır (çok hızlı)
- Image'lar zaten var, build edilmez

### 3. Veri Kalıcılığı:

```yaml
volumes:
  - postgres_catalog:/var/lib/postgresql/data/
```

- Veritabanı verileri volume'da saklanır
- Container silinse bile veriler kalır
- `docker compose down -v` ile volume'lar da silinir

### 4. Environment Variables:

```yaml
environment:
  - ConnectionStrings__Database=Server=basketdb;...
```

- `__` (çift alt çizgi) → .NET'te `:` (iki nokta üst üste) olur
- `ConnectionStrings__Database` → `ConnectionStrings:Database`
- .NET Configuration sistemi bunu otomatik okur

---

## 🛠️ Yararlı Komutlar

### Servisleri Başlat:
```bash
docker compose up -d
```

### Servisleri Durdur:
```bash
docker compose down
```

### Servisleri Yeniden Başlat:
```bash
docker compose restart
```

### Belirli Bir Servisi Yeniden Başlat:
```bash
docker compose restart basket.api
```

### Logları İzle:
```bash
docker compose logs -f basket.api
```

### Servis Durumunu Kontrol Et:
```bash
docker compose ps
```

### Servisleri Yeniden Build Et:
```bash
docker compose up -d --build
```

---

## ❓ Sık Sorulan Sorular

### S1: Neden iki dosya var?

**Cevap:** 
- `docker-compose.yml` → Temel yapı (her ortamda aynı)
- `docker-compose.override.yml` → Ortam ayarları (development, staging, production için farklı olabilir)

### S2: Override dosyası zorunlu mu?

**Cevap:** 
- Hayır, ama portlar ve environment variables olmadan servisler çalışmaz
- Override dosyası olmadan sadece temel container'lar oluşur, ama bağlantılar çalışmaz

### S3: Port çakışması olursa ne yapmalıyım?

**Cevap:**
```bash
# Hangi port kullanılıyor kontrol et:
sudo lsof -i :6001

# Process'i sonlandır:
sudo kill -9 <PID>

# Veya docker-compose.override.yml'de portu değiştir:
ports:
  - "6006:8080"  # 6001 yerine 6006 kullan
```

### S4: depends_on garantili sıralama sağlar mı?

**Cevap:**
- `depends_on` sadece **başlatma sırasını** kontrol eder
- Servisin **hazır olmasını** beklemez (sadece container'ın başlamasını bekler)
- Veritabanının tamamen hazır olması için servislerin kendi retry mekanizmaları olmalı

---

## 📚 Özet

| Dosya | İçerik | Amaç |
|-------|--------|------|
| `docker-compose.yml` | Temel servis tanımları, image'lar, build ayarları | Yapıyı tanımlar |
| `docker-compose.override.yml` | Portlar, environment variables, bağımlılıklar | Ortam ayarlarını tanımlar |
| `docker compose up -d` | Komut | Her iki dosyayı okur, birleştirir, servisleri başlatır |

---

*Bu doküman, Docker Compose dosyalarının temel işleyişini açıklar. Daha fazla detay için Docker Compose resmi dokümantasyonuna bakabilirsiniz.*

