# Деплой

## Обновление контейнеров на сервере

```bash
ssh <your-user>@<your-server-ip>
cd /home/<your-user>/h3llo-vpn
git pull
docker compose up -d --build
docker ps
```

После `docker compose up` контейнер `sing-box` должен показывать `(healthy)` через ~30 секунд.

---

## Полезные команды

**Перезапустить только sing-box:**
```bash
docker compose restart sing-box
```

**Посмотреть логи:**
```bash
docker compose logs -f sing-box
docker compose logs -f watcher
```

**Проверить статус:**
```bash
docker ps
# sing-box должен показывать (healthy)
```

---

## Переменные окружения

Хранятся в `.env` на сервере — никогда не коммитятся в репозиторий.

| Переменная | Назначение |
|---|---|
| `SINGBOX_SERVER_IP` | IP VPS с VLESS Reality |
| `SINGBOX_UUID` | UUID клиента |
| `SINGBOX_PUBLIC_KEY` | публичный ключ Reality |
| `SINGBOX_SHORT_ID` | short ID Reality |
| `TELEGRAM_BOT_TOKEN` | токен бота watcher-алёртов |
| `TELEGRAM_CHAT_ID` | chat_id для алёртов |
