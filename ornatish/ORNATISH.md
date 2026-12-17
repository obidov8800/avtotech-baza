# AVTO TECH backend — serverga o'rnatish (qisqa yo'riqnoma)

**Sizda bo'lishi kerak:**

- `avtotech-backend-2.52.0.tgz` — to'liq backend (shu yo'riqnoma ham uning ichida);
- egasidan alohida olingan ikki narsa: **domen nomi** va **zaxira boti tokeni**.

**Server:** Ubuntu 22.04+ yoki Debian 11+, root; kamida 2 GB xotira va 20 GB disk; tashqaridan 22, 80 va 443 portlar ochiq; domen DNS da shu server IP siga qaratilgan.

Hamma buyruq **serverda, root nomidan** beriladi. Oltita qadam — tartib bilan.

## 1. Kerakli dasturlar

```
apt update
apt install -y curl tar ca-certificates postgresql postgresql-client nginx certbot python3-certbot-nginx
curl -fsSL https://deb.nodesource.com/setup_24.x | bash -
apt install -y nodejs
systemctl enable --now postgresql nginx
timedatectl set-ntp true
```

## 2. Backendni o'rnatish

To'plamni serverga ko'chiring (o'z kompyuteringizdan: `scp avtotech-backend-2.52.0.tgz root@<server-ip>:/root/`), so'ng serverda:

```
cd /root
tar -xzf avtotech-backend-2.52.0.tgz
bash avtotech-backend-2.52.0/ornatish.sh
```

Oxirida **«TAYYOR»** chiqadi. Skript hammasini o'zi qiladi: xizmat foydalanuvchisi, `/opt/avtotech` papkalari, kutubxonalar, sozlama, shifrlash kaliti, PostgreSQL bazasi, systemd xizmati.

«XATO» chiqsa — yonida nima yetishmasligi yozilgan. Tuzatib, o'sha buyruqni qayta bering (qolgan joyidan davom etadi).

## 3. Ishga tushirish va tekshirish

```
systemctl start avtotech
bash /opt/avtotech/app/server-ornatish/tekshir.sh
```

`[XATO]` qatori qolmasligi kerak. `[--]` — hali qilinmagan qadamlar (HTTPS va bot), bu bosqichda normal.

> Eski serverdan ma'lumot ko'chiriladigan bo'lsa, u xizmat ishga tushirilishidan **oldin** joylanadi — egasidan so'rang (`YORIQNOMA.md`, 7-bo'lim).

## 4. HTTPS

```
bash /opt/avtotech/app/server-ornatish/https-sozlash.sh <domen>
```

Sertifikatni certbot oladi (elektron pochta manzilini so'raydi). Oxirida **«Tayyor: https://<domen> ishlayapti»** chiqadi.

## 5. Zaxira boti (Telegram)

```
bash /opt/avtotech/app/server-ornatish/bot-ornatish.sh
cd /opt/avtotech/app && node server-ornatish/backup-bot.cjs ulash
```

Birinchi buyruq tokenni so'raydi (yozganingiz ekranda ko'rinmaydi). Ikkinchisi 6 xonali kod beradi — uni **egasiga yuboring**: u 15 daqiqa ichida Telegramda botga shu kodni yozadi va ekraningizda «Ulandi» chiqadi. Shundan keyin zaxira har kuni 00:00, 06:00, 12:00 va 18:00 da (Toshkent vaqti) o'sha suhbatga boradi.

Token berilmagan bo'lsa bu qadamni o'tkazib yuboring — egasi keyin o'zi bajaradi.

## 6. Egasiga topshirish

1. Yakuniy tekshiruv: `bash /opt/avtotech/app/server-ornatish/tekshir.sh` — `[XATO]` qolmagan; `[--]` faqat SAP qatorida bo'lishi mumkin (u ichki tarmoqqa bog'liq). Chiqqan natijani egasiga yuboring.
2. Server manzili: `https://<domen>`.
3. `/etc/avtotech/data.key` faylining nusxasi — **xavfsiz yo'l bilan**. Usiz ma'lumot va zaxiralar ochilmaydi; faylni boshqa hech kimga bermang.
4. To'plamda `egasi-ssh.pub` bo'lsa — egasiga serverga kirish bering (keyingi yangilashlarni o'zi qiladi):
   `mkdir -p /root/.ssh && cat /root/avtotech-backend-2.52.0/egasi-ssh.pub >> /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys`

## Keyin kerak bo'lsa

- **Yangilash:** yangi to'plam kelganda 2-qadamdagi uch buyruq yangi fayl nomi bilan takrorlanadi. Ma'lumot va sozlamalar saqlanadi, xizmat o'zi qayta ishga tushadi.
- **Nosozlik:** `systemctl status avtotech` · `journalctl -u avtotech -n 50 --no-pager` · `bash /opt/avtotech/app/server-ornatish/tekshir.sh`
- **Qayerda nima:** kod — `/opt/avtotech/app`; ma'lumot — `/opt/avtotech/data`; zaxiralar — `/opt/avtotech/backups`; sozlama — `/opt/avtotech/app/server/.env`; kalitlar — `/etc/avtotech/`.
- **Batafsil yo'riqnoma:** `/opt/avtotech/app/server-ornatish/YORIQNOMA.md` (kalitlar, ma'lumotni ko'chirish, zaxirani tiklash, orqaga qaytish).
