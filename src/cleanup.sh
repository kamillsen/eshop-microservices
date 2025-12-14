#!/bin/bash

# Docker Compose Temizlik Script'i
# Kullanım: ./cleanup.sh

echo "🧹 Docker Compose temizliği başlatılıyor..."

cd "$(dirname "$0")"

# 1. Tüm container'ları durdur ve sil
echo "📦 Container'lar durduruluyor..."
docker compose down --remove-orphans

# 2. Kullanılmayan network'leri temizle
echo "🌐 Network'ler temizleniyor..."
docker network prune -f

# 3. Kullanılmayan volume'ları temizle (opsiyonel - verileri siler!)
# echo "💾 Volume'lar temizleniyor..."
# docker volume prune -f

# 4. Port proxy process'lerini temizle (eğer hala varsa)
echo "🔌 Port proxy process'leri kontrol ediliyor..."
PORTS=(6000 6001 6002 6003 6004 6005 5432 5433 6379 1433 5672 15672)

for port in "${PORTS[@]}"; do
    PIDS=$(sudo lsof -ti :$port 2>/dev/null)
    if [ ! -z "$PIDS" ]; then
        echo "⚠️  Port $port hala kullanılıyor, temizleniyor..."
        sudo kill -9 $PIDS 2>/dev/null || true
    fi
done

echo "✅ Temizlik tamamlandı!"
echo ""
echo "Servisleri başlatmak için:"
echo "  docker compose up -d"

