#!/usr/bin/env bash
# AVTO TECH: server har 4 soatda o'zi yangilanishni tekshiradi (backend va ilova yangilanishlari). Root nomidan:
#   bash /root/avtotech-baza/ornatish/avto-yangilash.sh yoqish    — har 4 soatda (02:30, 06:30, 10:30, 14:30, 18:30, 22:30 — Toshkent vaqti) o'zi tekshiradigan qilish
#   bash /root/avtotech-baza/ornatish/avto-yangilash.sh            — hozir bir marta yangilash
#   bash /root/avtotech-baza/ornatish/avto-yangilash.sh --quruq    — faqat tekshirish: nima qilinishini aytadi, hech narsa o'zgartirmaydi
#   bash /root/avtotech-baza/ornatish/avto-yangilash.sh holat      — taymer holati va oxirgi yangilash jurnali
#   bash /root/avtotech-baza/ornatish/avto-yangilash.sh ochirish   — o'zi yangilanishni o'chirish
# Har safar:
#   1. Shu omborni (avtotech-baza) GitHub'dan yangilaydi.
#   2. Ombordagi backend serverdagidan yangi bo'lsa: ma'lumot nusxasini oladi, ornatish.sh bilan yangilaydi (ma'lumot va sozlamalar
#      saqlanadi). Server yangi versiyada javob bermasa — eski versiyaga o'zi qaytadi.
#   3. Ilova yangilanishini (o'rnatuvchi .exe) asosiy serverdan ko'chiradi — faqat backend o'sha versiyaga yetgan bo'lsa (ilova
#      serverdan oldinga o'tib ketmasin). Fayl SHA-512 bilan tekshiriladi; latest.json eng oxirida qo'yiladi.
set -euo pipefail

REPO=${AVTOTECH_REPO:-/root/avtotech-baza}
D=${AVTOTECH_DIR:-/opt/avtotech}   # faqat sinov uchun o'zgartiriladi
export HOME=${HOME:-/root}
SRC_UPDATES=${AVTOTECH_UPDATE_URL:-https://avtotech.ibbo.uz/update}
ZAXIRA=/root/avtotech-yangilash-zaxira
UNIT=avtotech-yangilash
DRY=0

log() { echo "[$(date '+%F %T')] $*"; }
die() { log "XATO: $*" >&2; exit 1; }

# git pull shu faylning o'zini ham o'zgartirishi mumkin — skript vaqtinchalik nusxadan ishlaydi.
if [ -z "${AVTO_YANGILASH_NUSXA:-}" ]; then
  SELF=$(readlink -f "$0")
  T=$(mktemp /tmp/avto-yangilash.XXXXXX)
  cp "$SELF" "$T"
  AVTO_YANGILASH_NUSXA="$T" AVTO_YANGILASH_ASL="$SELF" exec bash "$T" "$@"
fi
trap 'rm -f "$AVTO_YANGILASH_NUSXA"' EXIT
SELF=$AVTO_YANGILASH_ASL

[ "$(id -u)" = 0 ] || die "root nomidan bering."

case "${1:-}" in
  yoqish)
    cat > /etc/systemd/system/$UNIT.service <<EOF
[Unit]
Description=AVTO TECH: backend va ilova yangilanishlari
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/bin/bash $SELF
TimeoutStartSec=3600
EOF
    cat > /etc/systemd/system/$UNIT.timer <<EOF
[Unit]
Description=AVTO TECH: har 4 soatda yangilanishni tekshirish

[Timer]
OnCalendar=*-*-* 02/4:30:00 Asia/Tashkent
RandomizedDelaySec=10min
Persistent=true

[Install]
WantedBy=timers.target
EOF
    systemctl daemon-reload
    systemctl enable --now $UNIT.timer
    log "Yoqildi: har 4 soatda (Toshkent vaqti bilan 02:30 dan boshlab). Keyingi tekshiruv:"
    systemctl list-timers $UNIT.timer --no-pager | sed -n 2p
    log "Hozir sinab ko'rish: bash $SELF --quruq"
    exit 0 ;;
  ochirish)
    systemctl disable --now $UNIT.timer 2>/dev/null || true
    rm -f /etc/systemd/system/$UNIT.timer /etc/systemd/system/$UNIT.service
    systemctl daemon-reload
    log "O'chirildi: server endi o'zi yangilanmaydi."
    exit 0 ;;
  holat)
    systemctl list-timers $UNIT.timer --no-pager || true
    journalctl -u $UNIT -n 40 --no-pager || true
    exit 0 ;;
  --quruq) DRY=1 ;;
  '') ;;
  *) die "noma'lum buyruq: $1 (yoqish | ochirish | holat | --quruq)" ;;
esac

exec 9>/run/$UNIT.lock
flock -n 9 || { log "Boshqa yangilash hozir ishlayapti — bu safar o'tkazib yuborildi."; exit 0; }

[ -f "$D/app/server/server.cjs" ] || die "$D da AVTO TECH o'rnatilmagan."
[ ! -e "$D/.ornatish-tugallanmagan" ] || die "birinchi o'rnatish hali tugallanmagan — avval README bo'yicha yakunlang."
[ -d "$REPO/.git" ] || die "$REPO — git ombori emas (README, 2-qadam: git clone)."

PORT=$(sed -n 's/^PORT=//p' "$D/app/server/.env" | tail -1)
PORT=${PORT:-8790}
running() { curl -fs -m 5 "http://127.0.0.1:$PORT/health" | sed -n 's/.*"version":"\([^"]*\)".*/\1/p'; }
# $1 > $2 (versiyalar: 2.55.0 kabi)
newer() { [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -1)" = "$1" ]; }
wait_version() { for _ in $(seq 1 30); do [ "$(running)" = "$1" ] && return 0; sleep 2; done; return 1; }

# 1. Ombor
if [ $DRY = 1 ]; then
  git -C "$REPO" fetch -q origin
  [ "$(git -C "$REPO" rev-parse HEAD)" = "$(git -C "$REPO" rev-parse '@{u}')" ] || log "[quruq] Omborda yangi o'zgarish bor — git pull qilinadi."
else
  git -C "$REPO" pull -q --ff-only || die "ombor yangilanmadi (git pull). Qo'lda o'zgartirilgan fayl bo'lsa: git -C $REPO status"
fi

CUR=$(running)
[ -n "$CUR" ] || die "server javob bermayapti (http://127.0.0.1:$PORT/health) — yangilash qilinmadi. Tekshirish: systemctl status avtotech"
PKG=$(sed -n 's/^# AVTO TECH backend \([0-9][0-9.]*\) .*/\1/p' "$REPO/ornatish/ornatish.sh" | head -1)
[ -n "$PKG" ] || die "ombordagi ornatish.sh versiyasi o'qilmadi."
[ $DRY = 1 ] && [ "$(git -C "$REPO" rev-parse HEAD)" != "$(git -C "$REPO" rev-parse '@{u}')" ] && PKG=$(git -C "$REPO" show '@{u}:ornatish/ornatish.sh' | sed -n 's/^# AVTO TECH backend \([0-9][0-9.]*\) .*/\1/p' | head -1)
log "Server: $CUR, ombordagi backend: $PKG"

# 2. Backend
if newer "$PKG" "$CUR"; then
  if [ $DRY = 1 ]; then
    log "[quruq] Backend $CUR → $PKG yangilanadi (oldin ma'lumot nusxasi: $ZAXIRA)."
  else
    install -d -m 700 "$ZAXIRA"
    Z="$ZAXIRA/$(date +%F-%H%M)-$CUR.tgz"
    tar -czf "$Z" -C "$D" data
    chmod 600 "$Z"
    log "Ma'lumot nusxasi: $Z"
    ls -1t "$ZAXIRA"/*.tgz 2>/dev/null | tail -n +8 | xargs -r rm -f   # oxirgi 7 tasi qoladi
    log "Backend yangilanmoqda: $CUR → $PKG"
    if bash "$REPO/ornatish/ornatish.sh" && wait_version "$PKG"; then
      log "Backend yangilandi: $PKG"
      CUR=$PKG
    else
      log "Yangi versiya ishga tushmadi — $CUR ga qaytarilmoqda."
      if [ -d "$D/app.old" ] && [ "$(running)" != "$CUR" ]; then
        rm -rf "$D/app.buzilgan" && mv "$D/app" "$D/app.buzilgan" && mv "$D/app.old" "$D/app"
        systemctl restart avtotech
      fi
      if wait_version "$CUR"; then die "$PKG o'rnatilmadi, server $CUR da qoldi. Sabab: journalctl -u $UNIT -n 80; kod: $D/app.buzilgan"
      else die "server javob bermayapti! Ma'lumot nusxasi: $Z. journalctl -u avtotech -n 80 --no-pager"; fi
    fi
  fi
else
  log "Backend yangi: o'zgartirish kerak emas."
fi

# 3. Ilova yangilanishi (o'rnatuvchi)
UPD="$D/updates"
TMPJ=$(mktemp /tmp/avto-latest.XXXXXX)
trap 'rm -f "$AVTO_YANGILASH_NUSXA" "$TMPJ"' EXIT
if ! curl -fsS -m 60 "$SRC_UPDATES/latest.json" -o "$TMPJ"; then
  log "Ilova yangilanishi tekshirilmadi: $SRC_UPDATES ga ulanib bo'lmadi. Keyingi safar qayta urinadi."
  exit 0
fi
jq_() { node -e 'const j=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"));const v=j[process.argv[2]];process.stdout.write(v==null?"":String(v))' "$1" "$2"; }
AV=$(jq_ "$TMPJ" version); AF=$(jq_ "$TMPJ" file); AS=$(jq_ "$TMPJ" size); AH=$(jq_ "$TMPJ" sha512)
case "$AF" in AVTO-TECH-Setup-*.exe) ;; *) die "latest.json dagi fayl nomi kutilmagan: $AF" ;; esac
[ -n "$AV" ] && [ -n "$AH" ] || die "latest.json to'liq emas."
HAVE=""
[ -f "$UPD/latest.json" ] && HAVE=$(jq_ "$UPD/latest.json" version || true)
if [ "$HAVE" = "$AV" ]; then
  log "Ilova yangilanishi joyida: $AV."
  exit 0
fi
if newer "$AV" "$CUR"; then
  log "Ilova $AV chiqqan, lekin backend hali $CUR — ilova yangilanishi backend yangilangach qo'yiladi."
  exit 0
fi
if [ $DRY = 1 ]; then
  log "[quruq] Ilova yangilanishi ${HAVE:-hali yo‘q} → $AV ko'chiriladi ($AF, $((AS / 1048576)) MB)."
  exit 0
fi
install -d -o root -g root -m 755 "$UPD"
log "Ilova yangilanishi yuklanmoqda: $AF ($((AS / 1048576)) MB)"
curl -fsS -m 3600 -C - "$SRC_UPDATES/$AF" -o "$UPD/$AF.part" || curl -fsS -m 3600 "$SRC_UPDATES/$AF" -o "$UPD/$AF.part"
[ "$(stat -c %s "$UPD/$AF.part")" = "$AS" ] || { rm -f "$UPD/$AF.part"; die "$AF hajmi mos emas — keyingi safar qayta yuklanadi."; }
[ "$(openssl dgst -sha512 -binary "$UPD/$AF.part" | base64 -w0)" = "$AH" ] || { rm -f "$UPD/$AF.part"; die "$AF SHA-512 mos emas — fayl tashlab yuborildi."; }
mv -f "$UPD/$AF.part" "$UPD/$AF"
# Farq bo'yicha (kichik) yuklash uchun blockmap — bo'lmasa ham ilova to'liq yuklab oladi.
curl -fsS -m 300 "$SRC_UPDATES/$AF.blockmap" -o "$UPD/$AF.blockmap.part" && mv -f "$UPD/$AF.blockmap.part" "$UPD/$AF.blockmap" || rm -f "$UPD/$AF.blockmap.part"
install -m 644 "$TMPJ" "$UPD/latest.json"
chmod 644 "$UPD/$AF" "$UPD/$AF.blockmap" 2>/dev/null || true
# Diskni to'ldirmaslik uchun: oxirgi 2 ta o'rnatuvchi (va blockmap'lari) qoladi.
ls -1 "$UPD"/AVTO-TECH-Setup-*.exe 2>/dev/null | sort -V | head -n -2 | while read -r f; do rm -f "$f" "$f.blockmap"; done
log "Ilova yangilanishi qo'yildi: $AV. Ilovalar uni o'zi yuklab oladi."
