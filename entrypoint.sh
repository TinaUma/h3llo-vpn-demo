#!/bin/sh
set -e
mkdir -p /etc/sing-box
sed \
  -e "s|\${SINGBOX_SERVER_IP}|${SINGBOX_SERVER_IP}|g" \
  -e "s|\${SINGBOX_UUID}|${SINGBOX_UUID}|g" \
  -e "s|\${SINGBOX_PUBLIC_KEY}|${SINGBOX_PUBLIC_KEY}|g" \
  -e "s|\${SINGBOX_SHORT_ID}|${SINGBOX_SHORT_ID}|g" \
  /tmp/config.json.tmpl > /etc/sing-box/config.json
exec sing-box run -c /etc/sing-box/config.json
