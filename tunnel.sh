#!/usr/bin/env bash
# Утренний скрипт для дня защиты.
# Поднимает backend + Cloudflare Tunnel, пересобирает APK с новым публичным URL,
# раскладывает его в /static/ и печатает ссылки для телефона / админки / API.
#
# Использование:
#   ./tunnel.sh           — полный цикл (backend + tunnel + сборка APK)
#   ./tunnel.sh --no-apk  — только backend + tunnel, без пересборки APK
#
# Остановить всё:
#   pkill -f "cloudflared tunnel"
#   lsof -tiTCP:8000 -sTCP:LISTEN | xargs kill -9

set -e
cd "$(dirname "$0")"

PROJECT_DIR="$(pwd)"
FRONTEND_DIR="$PROJECT_DIR/app/frontend"
STATIC_DIR="$PROJECT_DIR/app/static"
APK_OUT="$FRONTEND_DIR/build/app/outputs/flutter-apk/app-release.apk"
APK_PUBLIC="$STATIC_DIR/partnercargo.apk"

SKIP_APK=false
if [[ "${1:-}" == "--no-apk" ]]; then
  SKIP_APK=true
fi

# ---------- 1. Чистим хвосты ----------
echo "🧹 Останавливаем старые процессы..."
lsof -tiTCP:8000 -sTCP:LISTEN 2>/dev/null | xargs kill -9 2>/dev/null || true
pkill -f "run.sh backend" 2>/dev/null || true
pkill -f "cloudflared tunnel" 2>/dev/null || true
sleep 1

# ---------- 2. Backend ----------
echo "🚀 Запускаем backend..."
nohup bash run.sh backend > /tmp/backend.log 2>&1 &
BACKEND_PID=$!
echo "   PID $BACKEND_PID  •  логи: /tmp/backend.log"

# Ждём, пока backend поднимется
for i in {1..20}; do
  if curl -s -o /dev/null --max-time 1 http://localhost:8000/docs; then
    echo "   ✅ Backend отвечает на localhost:8000"
    break
  fi
  sleep 1
  if [[ $i -eq 20 ]]; then
    echo "   ❌ Backend не поднялся за 20 секунд — смотри /tmp/backend.log"
    tail -20 /tmp/backend.log
    exit 1
  fi
done

# ---------- 3. Cloudflare Tunnel ----------
echo "🌐 Запускаем Cloudflare Tunnel..."
nohup cloudflared tunnel --url http://localhost:8000 > /tmp/cf.log 2>&1 &
TUNNEL_PID=$!
echo "   PID $TUNNEL_PID  •  логи: /tmp/cf.log"

# Ждём URL (до 30 секунд)
URL=""
for i in {1..30}; do
  URL=$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' /tmp/cf.log 2>/dev/null | head -1)
  if [[ -n "$URL" ]]; then
    break
  fi
  sleep 1
done

if [[ -z "$URL" ]]; then
  echo "   ❌ Не получили URL за 30 секунд — смотри /tmp/cf.log"
  tail -20 /tmp/cf.log
  exit 1
fi
echo "   ✅ URL: $URL"

# Проверяем, что тоннель действительно проксирует
if ! curl -s -o /dev/null --max-time 10 "$URL/docs"; then
  echo "   ⚠️  Тоннель поднялся, но /docs пока не отвечает. Подождём ещё 5 сек..."
  sleep 5
fi

# ---------- 4. Пересборка APK ----------
if $SKIP_APK; then
  echo "⏭  Пропускаем пересборку APK (--no-apk)"
else
  echo "📦 Собираем APK с URL=$URL ..."
  cd "$FRONTEND_DIR"
  if ! flutter build apk --release \
        --dart-define=API_BASE_URL="$URL" 2>&1 | tail -5; then
    echo "   ❌ Сборка APK упала"
    exit 1
  fi
  cd "$PROJECT_DIR"

  mkdir -p "$STATIC_DIR"
  cp "$APK_OUT" "$APK_PUBLIC"
  APK_SIZE=$(du -h "$APK_PUBLIC" | awk '{print $1}')
  echo "   ✅ APK ($APK_SIZE) → $APK_PUBLIC"
fi

# ---------- 5. Итог ----------
cat <<EOF

═══════════════════════════════════════════════════════════════
✅ ВСЁ ГОТОВО

📱 Скачать APK на телефон (открыть в браузере телефона):
   $URL/static/partnercargo.apk

🖥  Админка в браузере:
   $URL/static/admin-web/index.html

🔧 Swagger / API-доки:
   $URL/docs

📊 Логи в реальном времени:
   tail -f /tmp/backend.log
   tail -f /tmp/cf.log

🛑 Остановить всё:
   pkill -f "cloudflared tunnel"
   lsof -tiTCP:8000 -sTCP:LISTEN | xargs kill -9
═══════════════════════════════════════════════════════════════
EOF
