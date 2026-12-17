# AVTO TECH — boshlang'ich baza (faqat foydalanuvchilar)

Yangi AVTO TECH serveri uchun tayyor baza. Ichida faqat dasturga kiradigan foydalanuvchilar va ular bog'langan narsalar bor.

## Ichida nima bor

| Fayl | Ichida |
|---|---|
| `data/users.json` | 5 ta foydalanuvchi: Obidov (direktor), Kamoldin va Oybek (agent), Ombor va Kassir (omborchi) — login, ism, rol, ombor, hudud, ruxsatlar |
| `data/inventory.json` | Rollar (Direktor, Omborchi, Katta agent, Kichik agent, Kassir), 4 ta ombor (faqat nomi), 2 ta hudud, dasturning standart sozlamalari |

## Ichida nima yo'q

- Tovarlar, mijozlar, kirim, sotuv, qarzlar, to'lovlar, xodimlar, amallar tarixi — hammasi bo'sh.
- Haqiqiy parollar, ikki bosqichli kirish sirlari, telefon va email, server kalitlari.

Har bir foydalanuvchiga yangi vaqtinchalik parol berilgan. Parollar bu yerda yo'q — ular egasida alohida turadi.

## Serverga qo'yish

Bu baza **yangi (bo'sh) serverga** qo'yiladi. Ishlab turgan serverga qo'ysangiz, undagi ma'lumot o'chadi.

1. Serverga AVTO TECH backendini o'rnating (`server-ornatish/ORNATISH.md`, 1–2-qadamlar). Xizmatni hali **ishga tushirmang**.
2. Bazani serverga ko'chiring (o'z kompyuteringizdan):
   ```
   scp data/users.json data/inventory.json root@<server-ip>:/opt/avtotech/data/
   ```
3. Serverda:
   ```
   chown avtotech:avtotech /opt/avtotech/data/users.json /opt/avtotech/data/inventory.json
   chmod 600 /opt/avtotech/data/users.json /opt/avtotech/data/inventory.json
   systemctl start avtotech
   bash /opt/avtotech/app/server-ornatish/tekshir.sh
   ```
   Birinchi ishga tushishda server fayllarni o'zi shifrlaydi va PostgreSQL bazasini shu ma'lumot bilan to'ldiradi.
4. Ilovada server manzilini kiriting va direktor (`Obidov`) bilan vaqtinchalik parolda kiring.

## Kirgandan keyin

- Har bir foydalanuvchi o‘z parolini o‘zgartirsin: yuqori o‘ngdagi ism → **Parolni almashtirish**. Direktor ikki bosqichli kirishni qayta yoqsin.
- Xodimlar bo'limida telefon va emailni qayta kiriting (parolni email orqali tiklash uchun kerak).
- Mahsulotlar bo'limida dollar kursini kiriting; Omborlar bo'limida mas'ul shaxs va telefonni to'ldiring.
