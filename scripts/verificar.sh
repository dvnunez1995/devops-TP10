#!/bin/bash

set -uo pipefail

NS="devops-portfolio"
ERRORS=0

ok() {
  echo "  [OK]   $1"
}

fail() {
  echo "  [FAIL] $1"
  ERRORS=$((ERRORS+1))
}

echo "=== Verificación Helm + Ingress — TP10 ==="
echo ""

# ─────────────────────────────────────────────
echo "--- Helm release ---"

if helm status mi-app -n $NS &>/dev/null; then
    STATUS=$(helm status mi-app -n $NS | grep STATUS | awk '{print $2}')

    if [ "$STATUS" = "deployed" ]; then
        ok "Release mi-app → $STATUS"
    else
        fail "Release mi-app → $STATUS"
    fi
else
    fail "Release mi-app no encontrado"
fi

echo ""

# ─────────────────────────────────────────────
echo "--- Pods ---"

kubectl get pods -n $NS --no-headers 2>/dev/null | while read line; do
    NAME=$(echo $line | awk '{print $1}')
    READY=$(echo $line | awk '{print $2}')
    STATUS=$(echo $line | awk '{print $3}')

    if [ "$STATUS" = "Running" ]; then
        ok "$NAME → $STATUS ($READY)"
    else
        fail "$NAME → $STATUS"
    fi
done

echo ""

# ─────────────────────────────────────────────
echo "--- Ingress ---"

kubectl get ingress -n $NS --no-headers 2>/dev/null | while read line; do
    NAME=$(echo $line | awk '{print $1}')
    HOST=$(echo $line | awk '{print $3}')

    ok "$NAME → host: $HOST"
done

echo ""

# ─────────────────────────────────────────────
echo "--- Healthcheck via Ingress ---"

for path in "/" "/health" "/api/notes"; do

    CODE=$(curl -s -o /dev/null -w "%{http_code}" \
      -H "Host: devops-portfolio.local" \
      --max-time 5 \
      "http://devops-portfolio.local:30081$path" \
      2>/dev/null || echo "000")

    if [ "$CODE" = "200" ]; then
        ok "$path → HTTP $CODE"
    else
        fail "$path → HTTP $CODE"
    fi
done

echo ""

if [ "$ERRORS" -eq 0 ]; then
    echo "TP10 OK"
else
    echo "$ERRORS checks fallaron"
fi
