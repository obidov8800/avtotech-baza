# AVTO TECH — yangi serverga o'rnatish (baza bilan)

Bu omborda yangi server uchun hamma narsa bor:

| Papka / fayl | Nima |
|---|---|
| `ornatish/` | Backend (server dasturi) 2.60.0 va uni o'rnatuvchi `ornatish.sh` |
| `data/` | Boshlang'ich baza: faqat foydalanuvchilar (5 ta), rollar, omborlar nomi, hududlar |
| `nginx-ip.conf` | Domensiz, faqat IP bilan ishlash uchun nginx sozlamasi |

Bazada tovar, mijoz, kirim, sotuv, qarz yo'q. Parollar, telefon, email va kalitlar ham yo'q. Foydalanuvchilarning vaqtinchalik parollari egasida alohida turadi.

**Ma'lumot qayerda saqlanadi.** Asosiy ma'lumot serverdagi shifrlangan fayllarda (`/opt/avtotech/data`). PostgreSQL qo'shimcha nusxa: har bir o'zgarish unga ham yoziladi. O'rnatuvchi PostgreSQL bazasini o'zi yaratadi va ulaydi.

**Server:** Ubuntu 22.04+ yoki Debian 11+, root; kamida 2 GB xotira, 20 GB disk; 22 va 80 portlar ochiq (domen bo'lsa 443 ham).

Hamma buyruq serverda, root nomidan, tartib bilan beriladi.

## 1. Kerakli dasturlar

```
apt update
apt install -y git curl tar ca-certificates postgresql postgresql-client nginx certbot python3-certbot-nginx
curl -fsSL https://deb.nodesource.com/setup_24.x | bash -
apt install -y nodejs
systemctl enable --now postgresql nginx
timedatectl set-ntp true
```

## 2. Backend va PostgreSQL

```
git clone https://github.com/obidov8800/avtotech-baza.git /root/avtotech-baza
bash /root/avtotech-baza/ornatish/ornatish.sh
```

Oxirida **«TAYYOR»** chiqadi. Skript xizmat foydalanuvchisini, `/opt/avtotech` papkalarini, kutubxonalarni, shifrlash kalitini, PostgreSQL bazasini (`avtotech`) va systemd xizmatini o'zi qiladi. Xizmat hali ishga tushmaydi.

«XATO» chiqsa — yonida nima yetishmasligi yozilgan. Tuzatib, o'sha buyruqni qayta bering.

## 3. Bazani joylash

Xizmat **birinchi marta ishga tushishidan oldin**:

```
install -o avtotech -g avtotech -m 600 /root/avtotech-baza/data/users.json /root/avtotech-baza/data/inventory.json /opt/avtotech/data/
```

## 4. Ishga tushirish va tekshirish

```
systemctl start avtotech
bash /opt/avtotech/app/server-ornatish/tekshir.sh
```

`[XATO]` qolmasligi kerak (`[--]` — hali qilinmagan ixtiyoriy qadamlar). Birinchi ishga tushishda server baza fayllarini shifrlaydi va PostgreSQL'ni shu ma'lumot bilan to'ldiradi.

PostgreSQL ulanganini ko'rish:

```
journalctl -u avtotech -n 50 --no-pager | grep PostgreSQL
```

«PostgreSQL: yoqilgan» chiqishi kerak.

## 5. Tashqaridan kirish

### A. Domen bilan — HTTPS (tavsiya)

Quyida `avtotech.example.uz` o'rniga o'z domeningizni yozing. Alohida domen shart emas: bor domenning subdomeni yetadi (masalan, `avtotech2.ibbo.uz`).

**1. DNS yozuvi.** Domen ro'yxatdan o'tgan joyning boshqaruv panelida (DNS bo'limi) yozuv qo'shing:

| Turi | Nomi (Host) | Qiymati | TTL |
|---|---|---|---|
| A | `avtotech` (subdomen; asosiy domen bo'lsa `@`) | yangi server IP si | 300 yoki avtomatik |

Shu nomda boshqa A yoki CNAME yozuvi bo'lsa — o'chiring. Cloudflare ishlatilsa, yozuv **«DNS only»** (kulrang bulut) bo'lsin: proksi (to'q sariq bulut) yoqilsa, ilova ulanmaydi — u faqat Let's Encrypt sertifikatini qabul qiladi.

**2. DNS tarqalganini tekshiring** (bir necha daqiqadan bir necha soatgacha):

```
getent hosts avtotech.example.uz
```

Server IP si chiqishi kerak.

**3. Portlar.** Serverda ufw yoqilgan bo'lsa:

```
ufw allow 80,443/tcp
```

Hosting panelida tashqi firewall bo'lsa, u yerda ham 80 va 443 ochilsin.

**4. HTTPS ni sozlash:**

```
bash /opt/avtotech/app/server-ornatish/https-sozlash.sh avtotech.example.uz
```

Skript nginx sozlamasini yozadi, Let's Encrypt sertifikatini oladi (certbot email so'raydi va shartlarga rozilik so'raydi — `Y`), `.env` ga `PUBLIC_URL=https://avtotech.example.uz` yozadi va xizmatni qayta ishga tushiradi. Oxirida «Tayyor: https://avtotech.example.uz ishlayapti» chiqadi.

**5. Tekshirish:**

```
curl -s https://avtotech.example.uz/health
certbot renew --dry-run
```

Birinchisi `{"ok":true,"name":"AVTO TECH",...}` qaytaradi. Ikkinchisi sertifikat o'zi yangilanishini tekshiradi (Let's Encrypt sertifikati 90 kunlik, certbot uni o'zi yangilaydi).

Avval 5-B (IP) sozlangan bo'lsa, uni o'chiring:

```
rm -f /etc/nginx/sites-enabled/avtotech-ip.conf && nginx -t && systemctl reload nginx
```

Ilovadagi manzil: `https://avtotech.example.uz`

### A2. Hozirgi domenni (`avtotech.ibbo.uz`) yangi serverga o'tkazish

`avtotech.ibbo.uz` ning A-yozuvi yangi server IP siga burilsa, ilovalarda hech narsa o'zgartirilmaydi — hamma kompyuter (va yangi o'rnatilganlari ham) o'zi yangi serverga ulanadi. So'ng A bo'limidagi 2–5-qadamlar `avtotech.ibbo.uz` bilan bajariladi.

> Diqqat: shu daqiqadan hamma ilova yangi serverda ishlaydi, u yerda esa faqat foydalanuvchilar bor — eski serverdagi tovar, mijoz va hujjatlar ko'rinmaydi. Buni faqat butunlay yangi serverga o'tilganda qiling. Avval eski serverdagi oflayn navbatlar yuborilgan bo'lsin.

### B. Faqat IP bilan — http

```
rm -f /etc/nginx/sites-enabled/default
cp /root/avtotech-baza/nginx-ip.conf /etc/nginx/sites-available/avtotech-ip.conf
ln -sf /etc/nginx/sites-available/avtotech-ip.conf /etc/nginx/sites-enabled/avtotech-ip.conf
nginx -t && systemctl reload nginx
sed -i 's#^PUBLIC_URL=.*##' /opt/avtotech/app/server/.env && echo "PUBLIC_URL=http://<server-ip>" >> /opt/avtotech/app/server/.env
systemctl restart avtotech
curl -s http://<server-ip>/health
```

Ilovadagi manzil: `http://<server-ip>`

> http da parollar va ma'lumot shifrlanmay boradi. Faqat vaqtincha ishlating; domen olishingiz bilan 5-A ga o'ting.

## 6. Ilovalarni yangi serverga yo'naltirish

5-A2 (hozirgi domen) tanlangan bo'lsa — bu qadam kerak emas.

**Hammasini bir yo'la (2.52.0 dan, tavsiya).** Avval 7-qadamni (yangilanishlarni ko'chirish) bajaring. So'ng direktor eski serverdagi ilovada:

1. **Sozlamalar → Aloqa va integratsiya → Saqlangan serverlar → Ro'yxat**: eski va yangi serverni nomi bilan qo'shing (masalan, "AvtoTech (asosiy)" — yangi manzil, "Aylim (sinov)" — eskisi, "Sinov serveri" belgisi bilan).
2. **Almashtirish** → yangi server → **O'tish** → **Hamma uchun** → direktor paroli.

Eski server hamma ilovalarga yangi manzilni aytadi: ochiq ilovalar navbatdagi amallarini eski serverga yuborib, bir necha soniyada o'zi o'tadi; o'chiq kompyuterlar — yoqilganda. Xodimlar yangi serverdagi login va vaqtinchalik parol bilan kiradi. Eski server ishlab turishi kerak (hamma o'tguncha). Yo'naltirish holati va **Bekor qilish** — eski serverda, shu sozlamada. **Faqat men uchun** tanlansa — faqat direktorning kompyuteri o'tadi (sinab ko'rish uchun). Ilovalar 2.52.0 yoki yangiroq bo'lishi kerak (eski versiyalar avval yangilanadi).

**Qo'lda** — har bir kompyuterda:

1. Oflayn navbatda yuborilmagan amal qolmaganini tekshiring (Sozlamalar → Aloqa va integratsiya).
2. **Sozlamalar → Aloqa va integratsiya → Server manzili → O'zgartirish**.
3. Yangi manzilni kiriting (5-A yoki 5-B dagi). Ilova u yerda AVTO TECH serveri borligini tekshiradi va qayta ochiladi.
4. Kirish oynasida o'z loginingiz va vaqtinchalik parol bilan kiring.

Eski serverning oflayn ma'lumoti yangisi bilan aralashmaydi.

**Yangi kompyuter** (ilova hali ochilmagan). O'rnatilgan ilova sukut bo'yicha `https://avtotech.ibbo.uz` ga ulanadi. Yangi serverga ulanishi uchun ilovani birinchi ochishdan **oldin** PowerShell'da (manzilni o'zingiznikiga almashtiring):

```
New-Item -ItemType Directory -Force "$env:APPDATA\AvtoTechOmbor" | Out-Null
Set-Content -Encoding ascii "$env:APPDATA\AvtoTechOmbor\server.json" '{"mode":"server","url":"https://avtotech.example.uz"}'
```

So'ng ilovani oching — kirish oynasi yangi serverga ulanadi.

## 7. Ilova yangilanishlari

Ilova yangilanishni o'zi ulangan serverdan oladi. Yangi serverga hozirgi versiyani ko'chiring:

```
cd /opt/avtotech/updates
curl -fO https://avtotech.ibbo.uz/update/latest.json
curl -fO https://avtotech.ibbo.uz/update/$(node -p "require('./latest.json').file")
chmod 644 /opt/avtotech/updates/*
```

5-A2 (hozirgi domenni o'tkazish) tanlansa, bu qadamni DNS yozuvini burishdan **oldin** bajaring — keyin `avtotech.ibbo.uz` yangi serverning o'ziga olib boradi.

Keyingi versiyalarni chiqaruvchi yangi serverga ham yuklaydi.

## 8. Kirgandan keyin

- Direktor serverda ikki bosqichli kirishsiz ishlay olmaydi: birinchi kirishda «Kirishni himoyalash» oynasi chiqadi. Telegram bot hali ulanmagan bo'ladi — **Telefon ilovasi (Authenticator)** ni tanlang (Google yoki Microsoft Authenticator) va QR kodni skanerlang. Tiklash kodlarini yozib oling.
- Har kim o'z parolini almashtirsin: yuqori o'ngdagi ism → **Parolni almashtirish**.
- Xodimlar bo'limida telefon va emailni kiriting.
- Mahsulotlar bo'limida dollar kursini, Omborlar bo'limida mas'ul shaxs va telefonni kiriting.
- Ixtiyoriy: Telegram bot (Sozlamalar), email (Sozlamalar → Email), zaxira boti — `/opt/avtotech/app/server-ornatish/YORIQNOMA.md`.

## 9. Server allaqachon o'rnatilgan bo'lsa — yangilash

Backend va ilova bir xil versiyada bo'lishi kerak: ilovalar o'zi yangilanadi (hozir 2.60.0), server esa faqat shu buyruqlar bilan. Ma'lumot, parollar va sozlamalar saqlanadi. **3-qadamni (bazani joylash) qayta bajarmang** — u foydalanuvchilarni boshlang'ich holatga qaytaradi.

```
tar -czf /root/avtotech-zaxira-$(date +%F-%H%M).tgz -C /opt/avtotech data
cd /root/avtotech-baza && git pull
bash /root/avtotech-baza/ornatish/ornatish.sh
bash /opt/avtotech/app/server-ornatish/tekshir.sh
curl -s http://127.0.0.1:8790/health
```

Oxirgi buyruq `"version":"2.60.0"` ni ko'rsatishi kerak. So'ng 7-qadamdagi buyruqlarni qayta bering — ilovalarning yangilanish fayli ham yangi serverga tushadi.

### Avtomatik yangilanish (har 4 soatda)

Bir marta yoqiladi, keyin server yangi versiyani o'zi tekshiradi va o'rnatadi (Toshkent vaqti bilan 02:30, 06:30, 10:30, 14:30, 18:30, 22:30):

```
bash /root/avtotech-baza/ornatish/avto-yangilash.sh yoqish
bash /root/avtotech-baza/ornatish/avto-yangilash.sh --quruq
```

Ikkinchi buyruq faqat tekshiradi (hech narsani o'zgartirmaydi) va nima qilinishini aytadi.

Har safar skript shu omborni yangilaydi. Backend yangi bo'lsa — avval ma'lumot nusxasini oladi (`/root/avtotech-yangilash-zaxira`, oxirgi 7 tasi), so'ng yangilaydi; yangi versiya ishga tushmasa, eskisiga o'zi qaytadi. Keyin ilova yangilanishini (o'rnatuvchi) ko'chiradi — faqat backend o'sha versiyaga yetgan bo'lsa, fayl SHA-512 bilan tekshiriladi. Yangilanish paytida server bir necha soniya qayta ishga tushadi: ilovalar bu vaqtda amallarni navbatga yozib, keyin o'zi yuboradi.

- Holat va jurnal: `bash /root/avtotech-baza/ornatish/avto-yangilash.sh holat`
- Hozir yangilash: `bash /root/avtotech-baza/ornatish/avto-yangilash.sh`
- O'chirish: `bash /root/avtotech-baza/ornatish/avto-yangilash.sh ochirish`

Ilovadagi **Saqlangan serverlar** ro'yxati har kompyuterning o'zida turadi — yangi server unga o'zi qo'shilmaydi. Direktor uni 6-qadamdagidek nomi va manzili bilan qo'shadi.

## Nosozlik bo'lsa

- `systemctl status avtotech` · `journalctl -u avtotech -n 50 --no-pager`
- `bash /opt/avtotech/app/server-ornatish/tekshir.sh`
- Qayerda nima: kod — `/opt/avtotech/app`; ma'lumot — `/opt/avtotech/data`; zaxiralar — `/opt/avtotech/backups`; sozlama — `/opt/avtotech/app/server/.env`; kalitlar — `/etc/avtotech/`.
- `/etc/avtotech/data.key` ni saqlab qo'ying: usiz ma'lumot fayllari ochilmaydi.
