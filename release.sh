#!/bin/sh
# usage: ./release.sh   -> بيرفع رقم كاش الـ service worker، ويختم وقت النسخة في index.html، ويكتب version.json
set -e
cd "$(dirname "$0")"
N=$(grep -o "kafid-lite-cav[0-9]*" sw.js | grep -o "[0-9]*$"); N=$((N+1))
sed -i "s/kafid-lite-cav[0-9]*/kafid-lite-cav$N/" sw.js
AT=$(date -u +%Y-%m-%dT%H:%M:%SZ)
sed -i "s/const APPV={v:'[^']*',at:'[^']*'}/const APPV={v:'v$N',at:'$AT'}/" index.html
printf '{"v":"v%s","at":"%s"}\n' "$N" "$AT" > version.json
echo "v$N $AT"
