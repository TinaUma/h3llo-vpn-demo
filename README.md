# h3llo-vpn

Переиспользуемый VPN-прокси контейнер для обхода блокировок на VPS.

---

## Какую проблему решает

На некоторых VPS провайдер блокирует прямые запросы к внешним API (Telegram, OpenAI и др.).
Раньше прокси поднимался как systemd-сервис и был намертво привязан к одному боту — менять
конфигурацию или подключить второй сервис было болью.

Теперь это **отдельный инфраструктурный контейнер**:
- работает независимо от конкретных сервисов
- любой контейнер в `vpn-network` получает прокси тремя строками в `docker-compose.yml`
- порт `7890` не торчит наружу — только внутри Docker-сети

---

## Архитектура

```
[сервис A]  ──┐
[сервис B]  ──┤──► http://sing-box:7890 ──► VLESS Reality (TLS) ──► внешний API
[сервис C]  ──┘          │
                    vpn-network
                  (внутренняя сеть)
```

`sing-box` поднимает HTTP-прокси на порту `7890` внутри Docker-сети `vpn-network`.
Исходящий трафик уходит по протоколу VLESS Reality через зашифрованный туннель.

---

## Стек

| Компонент | Роль |
|---|---|
| [sing-box](https://github.com/SagerNet/sing-box) | HTTP-прокси + VLESS Reality outbound |
| VLESS Reality | протокол туннелирования, имитирует HTTPS-трафик |
| Docker Compose | оркестрация контейнеров |
| alpine | базовый образ для watcher |
| bash/sh | entrypoint и watcher скрипты |

---

## Ключевые решения

### Почему порт 7890 не проброшен на хост

В `docker-compose.yml` намеренно нет секции `ports:`. Прокси доступен **только** контейнерам
внутри `vpn-network`. Это не open proxy — снаружи VPS порт недоступен.

Если пробросить порт наружу, любой желающий сможет использовать прокси бесплатно и анонимно.
При VLESS Reality это особенно критично — трафик выглядит как легитимный HTTPS.

### Почему healthcheck через /proc/net/tcp, а не curl или nc

Официальный образ `ghcr.io/sagernet/sing-box` минимальный — в нём нет `curl`, `wget`, `nc`
и других утилит. Попытки использовать их в `CMD` возвращают exit code 1 (команда не найдена),
что помечает контейнер как `unhealthy` даже при работающем прокси.

Решение — читать таблицу TCP-сокетов ядра напрямую:

```yaml
test: ["CMD-SHELL", "grep -q 1ED2 /proc/net/tcp6 2>/dev/null || grep -q 1ED2 /proc/net/tcp 2>/dev/null"]
```

`1ED2` — это порт `7890` в hex. Файл `/proc/net/tcp` всегда доступен в Linux-контейнере
и не требует никаких внешних инструментов.

### Почему watcher читает docker inspect, а не делает свой curl

Watcher проверяет `{{.State.Health.Status}}` через `docker inspect` — читает уже готовый
результат healthcheck, который Docker сам вычисляет каждые 30 секунд.

Альтернатива — делать `curl` к прокси из watcher — создала бы дублирование логики и ложные
срабатывания: watcher мог бы посчитать прокси живым, даже если healthcheck уже его
пометил как `unhealthy` (например, при зависшем процессе).

Кроме того, `restart: always` в `docker-compose.yml` уже перезапускает контейнер при
падении — watcher только сигнализирует, а не лечит.

### Как подключить любой новый сервис

Три строки в `docker-compose.yml` нужного сервиса:

```yaml
networks:
  vpn-network:
    external: true

services:
  my-service:
    networks:
      - vpn-network
    environment:
      - PROXY_URL=http://sing-box:7890
```

Сервис обращается к прокси по DNS-имени `sing-box` внутри общей сети.

---

## Быстрый старт

```bash
git clone https://github.com/TinaUma/h3llo-vpn-demo.git
cd h3llo-vpn-demo
cp .env.example .env
# Заполни .env своими значениями VLESS Reality
nano .env
docker compose up -d
```

Через ~30 секунд `docker ps` покажет `(healthy)` для контейнера `sing-box`.

---

## Как подключить свой сервис

```yaml
# В docker-compose.yml своего сервиса:
networks:
  vpn-network:
    external: true

services:
  my-bot:
    image: my-bot-image
    networks:
      - vpn-network
    environment:
      - PROXY_URL=http://sing-box:7890
```

Затем в коде сервиса используй `PROXY_URL` как HTTP-прокси. Например, в Python:

```python
import os
import requests

proxies = {"http": os.environ["PROXY_URL"], "https": os.environ["PROXY_URL"]}
response = requests.get("https://api.telegram.org/...", proxies=proxies)
```

---

## Мониторинг

Контейнер `watcher` проверяет healthcheck-статус каждые 30 минут.
Если `sing-box` не `healthy` — отправляет уведомление в Telegram.

```bash
docker ps                          # смотреть статус
docker compose logs -f sing-box    # логи прокси
docker compose logs -f watcher     # логи мониторинга
```
