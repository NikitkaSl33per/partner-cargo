#!/usr/bin/env bash
set -e

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
FRONTEND_DIR="$PROJECT_DIR/app/frontend"

usage() {
  echo "Использование: $0 [команда]"
  echo ""
  echo "Команды:"
  echo "  backend      — запустить бэкенд (uvicorn)"
  echo "  admin        — запустить Flutter-админку (web, порт 8080)"
  echo "  all          — запустить бэкенд + админку"
  echo ""
}

start_backend() {
  echo ">>> Запускаем бэкенд..."
  cd "$PROJECT_DIR"
  python3 -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
}

start_admin() {
  echo ">>> Запускаем Flutter-админку в Chrome..."
  cd "$FRONTEND_DIR"
  flutter run -d chrome --web-port 8080 --target lib/main_admin.dart
}

case "${1:-}" in
  backend)
    start_backend
    ;;
  admin)
    start_admin
    ;;
  all)
    cd "$PROJECT_DIR"
    python3 -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000 &
    BACKEND_PID=$!
    echo ">>> Бэкенд запущен (PID $BACKEND_PID)"

    cd "$FRONTEND_DIR"
    flutter run -d chrome --web-port 8080 --target lib/main_admin.dart &
    ADMIN_PID=$!
    echo ">>> Админка запущена (PID $ADMIN_PID)"

    echo ""
    echo "  Бэкенд:  http://localhost:8000"
    echo "  Docs:    http://localhost:8000/docs"
    echo "  Админка: http://localhost:8080"
    echo ""
    echo "Нажмите Ctrl+C для остановки"
    trap "kill $BACKEND_PID $ADMIN_PID 2>/dev/null; exit 0" INT TERM
    wait
    ;;
  *)
    usage
    exit 1
    ;;
esac
