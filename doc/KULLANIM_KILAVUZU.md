# E-Commerce Microservices - Kullanım Kılavuzu

Bu kılavuz, .NET 8 ile geliştirilmiş mikroservis tabanlı e-ticaret projesinin nasıl çalıştırılacağını adım adım açıklamaktadır.

---

## İçindekiler

1. [Gereksinimler](#gereksinimler)
2. [IDE Kurulumu (Kod Geliştirme İçin)](#ide-kurulumu-kod-geliştirme-i̇çin)
3. [Proje Yapısı](#proje-yapısı)
4. [Projeyi Çalıştırma](#projeyi-çalıştırma)
5. [Servis URL'leri](#servis-urlleri)
6. [Kullanıcı Bilgileri](#kullanıcı-bilgileri)
7. [Terminal Komutları Referansı](#terminal-komutları-referansı)
8. [Sorun Giderme](#sorun-giderme)

---

## Gereksinimler

Projeyi çalıştırmadan önce aşağıdaki yazılımların kurulu olduğundan emin olun:

| Yazılım | Minimum Versiyon | Kontrol Komutu |
|---------|------------------|----------------|
| Docker | 20.x | `docker --version` |
| Docker Compose | 2.x | `docker compose version` |
| .NET SDK (opsiyonel) | 8.0 | `dotnet --list-sdks` |

### Sistem Gereksinimleri

- **RAM**: Minimum 4 GB (Docker'a tahsis edilmiş)
- **Disk**: En az 10 GB boş alan
- **CPU**: 2 çekirdek önerilir

---

## IDE Kurulumu (Kod Geliştirme İçin)

Eğer kodu incelemek veya geliştirme yapmak istiyorsanız, IDE'nin IntelliSense ve "Go to Definition" (Ctrl+Click) özelliklerinin çalışması için NuGet paketlerini yüklemeniz gerekir.

### Paketleri Yükleme (NuGet Restore)

```bash
# Proje dizinine git
cd "/home/kSEN/Desktop/ Projects/DotNet-eShop-Mehmet-Ozkaya/run-aspnetcore-microservices/src"

# Tüm paketleri yükle (solution dosyasını belirtmek zorunlu)
dotnet restore eshop-microservices.sln

# Projeyi derle (hataları kontrol etmek için)
dotnet build eshop-microservices.sln
```

### Tek Satırda

```bash
dotnet restore eshop-microservices.sln && dotnet build eshop-microservices.sln
```

> **Not:** Paketler yüklendikten sonra IDE'yi yeniden başlatın veya **Ctrl+Shift+P** → "Reload Window" yapın. Artık kod üzerinde Ctrl+Click ile tanımlara gidebilirsiniz.

---

## Proje Yapısı

```
run-aspnetcore-microservices/
├── src/
│   ├── ApiGateways/
│   │   └── YarpApiGateway/          # API Gateway (Yarp Reverse Proxy)
│   ├── BuildingBlocks/
│   │   ├── BuildingBlocks/          # Ortak kütüphaneler (CQRS, Exceptions)
│   │   └── BuildingBlocks.Messaging/ # RabbitMQ mesajlaşma
│   ├── Services/
│   │   ├── Basket/                  # Sepet mikroservisi
│   │   ├── Catalog/                 # Ürün kataloğu mikroservisi
│   │   ├── Discount/                # İndirim mikroservisi (gRPC)
│   │   └── Ordering/                # Sipariş mikroservisi
│   ├── WebApps/
│   │   └── Shopping.Web/            # Web arayüzü (Razor Pages)
│   ├── docker-compose.yml           # Ana Docker yapılandırması
│   └── docker-compose.override.yml  # Ortam değişkenleri ve portlar
```

### Mikroservisler ve Görevleri

| Mikroservis | Açıklama | Veritabanı |
|-------------|----------|------------|
| **Catalog.API** | Ürün listesi, ekleme, güncelleme, silme | PostgreSQL |
| **Basket.API** | Sepet yönetimi, ürün ekleme/çıkarma | PostgreSQL + Redis |
| **Discount.Grpc** | İndirim kuponları hesaplama | SQLite |
| **Ordering.API** | Sipariş oluşturma ve yönetimi | SQL Server |
| **YarpApiGateway** | Tüm API'lere tek giriş noktası | - |
| **Shopping.Web** | Kullanıcı arayüzü | - |

---

## Projeyi Çalıştırma

### Adım 1: Terminal Açın ve Proje Dizinine Gidin

```bash
cd "/home/kSEN/Desktop/ Projects/DotNet-eShop-Mehmet-Ozkaya/run-aspnetcore-microservices/src"
```

### Adım 2: Docker'ın Çalıştığını Kontrol Edin

```bash
# Docker servis durumunu kontrol et
sudo systemctl status docker

# Eğer çalışmıyorsa başlat
sudo systemctl start docker
```

### Adım 3: Tüm Servisleri Başlatın

```bash
docker compose up -d
```

Bu komut:
- Tüm Docker image'larını indirir (ilk seferde)
- Container'ları oluşturur
- Servisleri arka planda başlatır

**İlk çalıştırmada 3-5 dakika bekleyin.** Veritabanları ve servisler hazırlanıyor olacak.

### Adım 4: Servislerin Durumunu Kontrol Edin

```bash
docker compose ps
```

Tüm servislerin "Up" durumunda olduğunu görmelisiniz.

### Adım 5: Web Arayüzüne Erişin

Tarayıcınızda şu adresi açın:

```
http://localhost:6005
```

---

## Servis URL'leri

### Ana Servisler

| Servis | URL | Açıklama |
|--------|-----|----------|
| **Shopping Web** | http://localhost:6005 | Ana e-ticaret sitesi |
| **API Gateway** | http://localhost:6004 | Tüm API'lere erişim noktası |

### API Endpointleri

| API | URL | Örnek Kullanım |
|-----|-----|----------------|
| **Catalog API** | http://localhost:6000 | `/products` - Tüm ürünleri listele |
| **Basket API** | http://localhost:6001 | `/basket/{userName}` - Sepet görüntüle |
| **Ordering API** | http://localhost:6003 | `/orders` - Siparişleri listele |
| **Discount gRPC** | http://localhost:6002 | gRPC protokolü ile çalışır |

### Yönetim Panelleri

| Panel | URL | Kullanıcı Adı | Şifre |
|-------|-----|---------------|-------|
| **RabbitMQ Dashboard** | http://localhost:15672 | guest | guest |
| **Redis Commander** | http://localhost:8081 | - | - |

### Veritabanı Bağlantıları

| Veritabanı | Port | Kullanıcı | Şifre |
|------------|------|-----------|-------|
| **PostgreSQL (Catalog)** | 5432 | postgres | postgres |
| **PostgreSQL (Basket)** | 5433 | postgres | postgres |
| **SQL Server (Order)** | 1433 | sa | SwN12345678 |
| **Redis** | 6379 | - | - |
| **RabbitMQ** | 5672 | guest | guest |

---

## Kullanıcı Bilgileri

### Web Arayüzü (Shopping.Web)

Web arayüzünde **giriş sistemi yoktur**. Doğrudan kullanabilirsiniz:

1. http://localhost:6005 adresine gidin
2. Ürünleri görüntüleyin
3. Sepete ürün ekleyin
4. Checkout yaparak sipariş oluşturun

### RabbitMQ Dashboard

```
URL: http://localhost:15672
Kullanıcı Adı: guest
Şifre: guest
```

Bu panelde:
- Mesaj kuyruklarını izleyebilirsiniz
- Basket → Ordering arasındaki mesajları görebilirsiniz
- Checkout yapıldığında `BasketCheckoutEvent` mesajını takip edebilirsiniz

### Redis Commander (Redis Web Arayüzü)

```
URL: http://localhost:8081
Kullanıcı Adı: Gerekmez (otomatik bağlanır)
Şifre: Gerekmez
```

Bu panelde:
- Redis'teki tüm key'leri görsel olarak görüntüleyebilirsiniz
- Sepet verilerini (JSON formatında) görebilirsiniz
- Key'leri arayabilir, düzenleyebilir ve silebilirsiniz
- Real-time olarak sepete eklenen ürünleri izleyebilirsiniz

**Kullanım Örneği:**
1. Sepete ürün ekleyin (Web arayüzünden veya API'den)
2. Redis Commander'ı açın: http://localhost:8081
3. Sol panelde kullanıcı adını (key) bulun ve tıklayın
4. Sağ panelde JSON formatında sepet verilerini görüntüleyin

**Not:** Redis Commander, `docker-compose.yml` dosyasına eklenmiştir. Servisleri başlattığınızda otomatik olarak çalışır.

### Veritabanı Erişimi

#### PostgreSQL (Catalog veritabanı)
```bash
docker exec -it catalogdb psql -U postgres -d CatalogDb
```

#### PostgreSQL (Basket veritabanı)
```bash
docker exec -it basketdb psql -U postgres -d BasketDb
```

#### SQL Server (Order veritabanı)
```bash
docker exec -it orderdb /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P SwN12345678 -C
```

#### Redis (Cache)

**Redis Commander ile (Web Arayüzü):**
- Tarayıcıda http://localhost:8081 adresine gidin
- Tüm key'leri görsel olarak görüntüleyin

**Redis CLI ile (Terminal):**
```bash
# Redis container'ına bağlan
docker exec -it distributedcache redis-cli

# Tüm key'leri listele
KEYS *

# Belirli bir key'in değerini görüntüle (örn: kullanıcı adı)
GET swn

# Key'in var olup olmadığını kontrol et
EXISTS swn

# Key'i sil
DEL swn

# Tüm cache'i temizle
FLUSHALL
```

**Örnek Kullanım:**
```bash
# 1. Redis'e bağlan
docker exec -it distributedcache redis-cli

# 2. Sepete ürün ekledikten sonra key'leri gör
KEYS *

# 3. Kullanıcının sepetini görüntüle
GET test-user
```

---

## Terminal Komutları Referansı

### Temel Komutlar

| Komut | Açıklama |
|-------|----------|
| `docker compose up -d` | Tüm servisleri arka planda başlat |
| `docker compose down` | Tüm servisleri durdur |
| `docker compose ps` | Çalışan servisleri listele |
| `docker compose ps -a` | Tüm servisleri listele (durmuş olanlar dahil) |

### Log Komutları

| Komut | Açıklama |
|-------|----------|
| `docker compose logs` | Tüm servislerin loglarını göster |
| `docker compose logs -f` | Logları canlı takip et |
| `docker compose logs catalog.api` | Sadece Catalog API loglarını göster |
| `docker compose logs -f shopping.web` | Shopping Web loglarını canlı takip et |

### Yönetim Komutları

| Komut | Açıklama |
|-------|----------|
| `docker compose restart` | Tüm servisleri yeniden başlat |
| `docker compose restart catalog.api` | Sadece Catalog API'yi yeniden başlat |
| `docker compose stop` | Servisleri durdur (silme) |
| `docker compose start` | Durmuş servisleri başlat |

### Temizlik Komutları

| Komut | Açıklama |
|-------|----------|
| `docker compose down` | Container'ları durdur ve sil |
| `docker compose down -v` | Container'ları ve verileri sil (veritabanları sıfırlanır) |
| `docker system prune -a` | Kullanılmayan tüm Docker kaynaklarını temizle |

### Yeniden Build

| Komut | Açıklama |
|-------|----------|
| `docker compose up -d --build` | Tüm servisleri yeniden build et ve başlat |
| `docker compose build catalog.api` | Sadece Catalog API'yi build et |

---

## API Test Örnekleri

### Ürünleri Listele (Catalog API)

```bash
curl http://localhost:6000/products
```

### Belirli Ürünü Getir

```bash
curl http://localhost:6000/products/5334c996-8457-4cf0-815c-ed2b77c4ff61
```

### Siparişleri Listele (Ordering API)

```bash
curl http://localhost:6003/orders
```

### Sepeti Görüntüle (Basket API)

```bash
curl http://localhost:6001/basket/swn
```

---

## Sorun Giderme

### Sorun: Servisler başlamıyor

**Çözüm:**
```bash
# Logları kontrol et
docker compose logs

# Tüm servisleri yeniden başlat
docker compose down
docker compose up -d
```

### Sorun: "Port already in use" hatası

**Çözüm:**
```bash
# Hangi portun kullanıldığını bul
sudo lsof -i :6005

# İlgili process'i sonlandır
sudo kill -9 <PID>
```

### Sorun: Veritabanı bağlantı hatası

**Çözüm:**
```bash
# Veritabanı container'larının durumunu kontrol et
docker compose ps catalogdb basketdb orderdb

# Logları incele
docker compose logs catalogdb
```

### Sorun: Bellek yetersiz

**Çözüm:**
```bash
# Docker'a ayrılan belleği kontrol et
docker info | grep Memory

# Kullanılmayan kaynakları temizle
docker system prune -a
```

### Sorun: Image build hatası

**Çözüm:**
```bash
# Cache'i temizleyerek yeniden build et
docker compose build --no-cache
docker compose up -d
```

---

## Mimari Akış Şeması

```
┌─────────────────┐
│  Shopping.Web   │ ← Kullanıcı Arayüzü (http://localhost:6005)
│  (Razor Pages)  │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│ YarpApiGateway  │ ← Tek Giriş Noktası (http://localhost:6004)
│ (Reverse Proxy) │
└────────┬────────┘
         │
    ┌────┴────┬─────────────┬─────────────┐
    ▼         ▼             ▼             ▼
┌───────┐ ┌───────┐   ┌──────────┐  ┌──────────┐
│Catalog│ │Basket │   │ Discount │  │ Ordering │
│  API  │ │  API  │◄──│   gRPC   │  │   API    │
└───┬───┘ └───┬───┘   └────┬─────┘  └────┬─────┘
    │         │            │             │
    ▼         ▼            ▼             ▼
┌───────┐ ┌───────┐   ┌────────┐    ┌─────────┐
│Postgre│ │Postgre│   │ SQLite │    │SQL Server│
│  SQL  │ │SQL+Red│   │        │    │         │
└───────┘ └───┬───┘   └────────┘    └────┬────┘
              │                          │
              └─────────┬────────────────┘
                        ▼
                  ┌──────────┐
                  │ RabbitMQ │ ← Mesaj Kuyruğu
                  │(MassTransit)│
                  └──────────┘
```

---

## Hızlı Başlangıç (Özet)

```bash
# 1. Proje dizinine git
cd "/home/kSEN/Desktop/ Projects/DotNet-eShop-Mehmet-Ozkaya/run-aspnetcore-microservices/src"

# 2. Servisleri başlat
docker compose up -d

# 3. Durumu kontrol et (tüm servisler "Up" olmalı)
docker compose ps

# 4. Tarayıcıda aç
# http://localhost:6005
```

---

## Yararlı Linkler

- **GitHub Repository**: https://github.com/aspnetrun/run-aspnetcore-microservices
- **Udemy Kursu**: https://www.udemy.com/course/microservices-architecture-and-implementation-on-dotnet/
- **Docker Dokümantasyonu**: https://docs.docker.com/compose/

---

*Bu kılavuz, projenin Linux (Fedora) üzerinde çalıştırılması için hazırlanmıştır.*

