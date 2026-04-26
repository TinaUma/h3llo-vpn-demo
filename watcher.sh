#!/bin/sh
while true; do
  sleep 1800

  STATUS=$(docker inspect --format='{{.State.Health.Status}}' sing-box 2>/dev/null)

  if [ "$STATUS" != "healthy" ]; then
    MESSAGE="⚠️ h3llo-vpn: sing-box статус — ${STATUS}. Проверь контейнер на сервере."
    curl -s -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
      -d "chat_id=${TELEGRAM_CHAT_ID}" \
      -d "text=${MESSAGE}" > /dev/null
  fi
done
