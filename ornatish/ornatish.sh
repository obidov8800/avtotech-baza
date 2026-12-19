#!/usr/bin/env bash
# AVTO TECH backend 2.62.0 (to'plam 2026-12-19) — serverga o'rnatish yoki yangilash. Root nomidan, to'plam ochilgan papkada:
#   sudo bash ornatish.sh
# Birinchi marta: talablarni tekshiradi, xizmat foydalanuvchisi, papkalar, kutubxonalar, sozlama (.env), ma'lumot kaliti, systemd
# xizmati va PostgreSQL bazasini tayyorlaydi. Xizmatni ISHGA TUSHIRMAYDI — keyingi qadam ORNATISH.md da (3-qadam).
# O'rnatilgan serverda: kodni yangilaydi va xizmatni qayta ishga tushiradi; ma'lumot va sozlamalar saqlanadi.
# Bu fayl to'plam bilan birga yaratilgan (scripts/make-server-package.cjs) — qo'lda tahrirlanmaydi.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
D=/opt/avtotech
ENVF="$D/app/server/.env"
MARK="$D/.ornatish-tugallanmagan"
SRC=""
trap 'if [ -n "$SRC" ]; then rm -f "$SRC"; fi' EXIT
die() { echo "XATO: $*" >&2; exit 1; }

[ "$(id -u)" = 0 ] || die "root nomidan ishga tushiring: sudo bash ornatish.sh"
[ -s "$HERE/backend.tgz" ] || die "backend.tgz topilmadi — to'plam to'liq ochilmagan (tar -xzf avtotech-backend-....tgz)."

if [ ! -f "$D/app/server/server.cjs" ]; then
  if [ -e "$D/app" ] || [ -e "$D/data/inventory.json" ]; then
    die "$D da chala o'rnatish yoki ma'lumot bor (app yoki data) — hech narsaga tegilmadi. Egasi bilan kelishing."
  fi
  # PostgreSQL oldindan tekshiriladi: yo'q bo'lsa, hech narsa o'rnatilmasdan to'xtaydi.
  command -v psql >/dev/null 2>&1 || die "PostgreSQL o'rnatilmagan: apt install -y postgresql postgresql-client"
  command -v pg_dump >/dev/null 2>&1 || die "pg_dump yo'q: apt install -y postgresql-client"
  systemctl is-active --quiet postgresql || die "PostgreSQL ishlamayapti: systemctl enable --now postgresql"
  echo "== AVTO TECH 2.62.0: birinchi o'rnatish ($D) =="
  mkdir -p "$D" && touch "$MARK"
  SRC=$(mktemp /tmp/avtotech-backend.XXXXXX)
  cp "$HERE/backend.tgz" "$SRC"
  (
set -e
trap 'rm -f "$SRC"' EXIT
if [ -e /opt/avtotech/app ] || [ -e /opt/avtotech/data/inventory.json ]; then echo '/opt/avtotech da AVTO TECH allaqachon o‘rnatilgan — --init ishlatilmaydi. Yangilash uchun shu buyruqni --init siz bering.' >&2; exit 1; fi
[ "$(id -u)" = 0 ] || { echo 'Buyruqlar root nomidan bajarilishi kerak (root bilan ulaning yoki --sudo qo‘shing).' >&2; exit 1; }
command -v systemctl >/dev/null || { echo 'systemd topilmadi: Linux (Ubuntu 22.04+ yoki Debian 11+) kerak.' >&2; exit 1; }
[ "$(systemctl --version | head -n1 | awk '{print $2}')" -ge 247 ] || { echo 'systemd 247 yoki yangirog‘i kerak (Ubuntu 22.04+, Debian 11+).' >&2; exit 1; }
for c in node npm curl tar; do command -v $c >/dev/null || { echo "$c topilmadi — avval o‘rnating." >&2; exit 1; }; done
[ "$(node -p "parseInt(process.versions.node)")" -ge 20 ] || { echo 'Node.js 20 yoki yangirog‘i kerak.' >&2; exit 1; }
NODE=$(readlink -f "$(command -v node)")
case "$NODE" in /root/*|/home/*) echo 'Node foydalanuvchi papkasida (nvm) o‘rnatilgan — xizmat uni ko‘rmaydi. Node’ni tizimga o‘rnating (masalan, NodeSource paketi).' >&2; exit 1;; esac
[ -x /usr/local/bin/node ] || ln -s "$NODE" /usr/local/bin/node
id -u avtotech >/dev/null 2>&1 || useradd --system --user-group --home-dir /opt/avtotech --shell /usr/sbin/nologin avtotech
install -d -m 755 /opt/avtotech
install -d -o avtotech -g avtotech -m 700 /opt/avtotech/data /opt/avtotech/backups
install -d -o root -g root -m 755 /opt/avtotech/updates
rm -rf /opt/avtotech/app.new && mkdir -p /opt/avtotech/app.new
tar -xzf "$SRC" -C /opt/avtotech/app.new
sed -e 's/\r$//' -e 's#/opt/avtotech#/opt/avtotech#g' -e 's#^PORT=.*#PORT=8790#' /opt/avtotech/app.new/server/.env.example > /opt/avtotech/app.new/server/.env
chmod 600 /opt/avtotech/app.new/server/.env
( cd /opt/avtotech/app.new && npm ci --omit=dev --omit=optional --no-audit --no-fund --loglevel=error )
chown -R avtotech:avtotech /opt/avtotech/app.new
install -d -m 700 /etc/avtotech
if [ ! -s /etc/avtotech/data.key ]; then ( umask 077 && head -c 32 /dev/urandom | base64 > /etc/avtotech/data.key ); fi
chmod 600 /etc/avtotech/data.key
if [ -s /opt/avtotech/app.new/server/backup.pub ]; then install -m 644 /opt/avtotech/app.new/server/backup.pub /etc/avtotech/backup.pub; else touch /etc/avtotech/backup.pub; fi
install -m 644 /opt/avtotech/app.new/server/avtotech.service /etc/systemd/system/avtotech.service && systemctl daemon-reload
mv /opt/avtotech/app.new /opt/avtotech/app
systemctl enable avtotech
echo 'O‘rnatildi: /opt/avtotech/app. Xizmat hali ishga tushirilmagan — avval ma’lumot (kerak bo‘lsa) va /opt/avtotech/app/server/.env, keyin: systemctl start avtotech'
  )
elif [ ! -e "$MARK" ]; then
  if [ ! -e "$D/data/inventory.json" ] && ! systemctl is-active --quiet avtotech; then
    echo "AVTO TECH allaqachon o'rnatilgan ($D), xizmat hali ishga tushirilmagan — hech narsa o'zgartirilmadi."
    echo "Keyingi qadam (ORNATISH.md, 3-qadam): systemctl start avtotech"
    exit 0
  fi
  echo "== AVTO TECH 2.62.0: yangilash ($D) =="
  SRC=$(mktemp /tmp/avtotech-backend.XXXXXX)
  cp "$HERE/backend.tgz" "$SRC"
  (
set -e
rm -rf /opt/avtotech/app.new && mkdir -p /opt/avtotech/app.new
tar -xzf "$SRC" -C /opt/avtotech/app.new
cp -a /opt/avtotech/app/server/.env /opt/avtotech/app.new/server/.env
( cp -a /opt/avtotech/app/ui /opt/avtotech/app.new/ 2>/dev/null || true )
cd /opt/avtotech/app.new && npm ci --omit=dev --omit=optional --no-audit --no-fund --loglevel=error
chown -R avtotech:avtotech /opt/avtotech/app.new
install -d -o avtotech -g avtotech -m 700 /opt/avtotech/backups
( chown -R root:root /opt/avtotech/updates && chmod 755 /opt/avtotech/updates && find /opt/avtotech/updates -maxdepth 1 -type f -exec chmod 644 {} + 2>/dev/null || true )
install -d -m 700 /etc/avtotech
if [ ! -s /etc/avtotech/data.key ]; then tar -czf /root/avtotech-pre-encrypt-$(date +%F).tgz -C /opt/avtotech data && chmod 600 /root/avtotech-pre-encrypt-*.tgz && umask 077 && head -c 32 /dev/urandom | base64 > /etc/avtotech/data.key; fi
chmod 600 /etc/avtotech/data.key
if [ -s /opt/avtotech/app.new/server/backup.pub ]; then install -m 644 /opt/avtotech/app.new/server/backup.pub /etc/avtotech/backup.pub; else touch /etc/avtotech/backup.pub; fi
install -m 644 /opt/avtotech/app.new/server/avtotech.service /etc/systemd/system/avtotech.service && systemctl daemon-reload
rm -rf /opt/avtotech/app.old && mv /opt/avtotech/app /opt/avtotech/app.old && mv /opt/avtotech/app.new /opt/avtotech/app
systemctl restart avtotech
( for i in $(seq 1 20); do sleep 1; if curl -fs -m 3 http://127.0.0.1:8790/health; then exit 0; fi; done; echo "Server 20 soniyada javob bermadi" >&2; journalctl -u avtotech -n 30 --no-pager >&2; exit 1 )
( systemctl try-restart avtotech-backup-bot 2>/dev/null || true )
echo && systemctl is-active avtotech
rm -f "$SRC"
  )
  echo
  echo "Yangilandi: AVTO TECH 2.62.0. Tekshirish: bash $D/app/server-ornatish/tekshir.sh"
  exit 0
fi

# Birinchi o'rnatishni yakunlash: zaxira soatlari (Toshkent vaqti) va PostgreSQL bazasi. Takrorlansa — bor narsaga tegmaydi.
grep -q '^BACKUP_SLOTS=' "$ENVF" || printf '\nBACKUP_SLOTS=0,6,12,18\n' >> "$ENVF"
systemctl enable avtotech >/dev/null 2>&1 || true
AVTOTECH_DIR="$D" bash "$D/app/server-ornatish/postgres-sozlash.sh"
rm -f "$MARK"
echo
echo "TAYYOR: AVTO TECH 2.62.0 o'rnatildi ($D). Xizmat hali ishga tushirilmagan."
echo "Keyingi qadam (ORNATISH.md, 3-qadam):"
echo "  systemctl start avtotech"
echo "  bash $D/app/server-ornatish/tekshir.sh"
