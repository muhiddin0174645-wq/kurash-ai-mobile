# Kurash AI — Android APK (GitHub Actions orqali)

Ushbu loyiha kompyuterga Flutter yoki Android Studio o'rnatmasdan, **GitHub Actions** yordamida bulutda `app-arm64-v8a-release.apk` faylini yig'ish uchun tayyorlangan.

## Tezkor tartib
1. GitHub da yangi **Private** (shaxsiy) repozitoriy yarating.
2. Ushbu arxivdagi barcha fayl va papkalarni (jumladan `.github/workflows/build_apk.yml`) repozitoriyaga yuklang.
3. GitHub sahifasida **Actions** -> **Build Kurash AI APK** -> **Run workflow** tugmasini bosing.
4. Tugagach (odatda 5–8 daqiqa), **Artifacts** bo'limidan `kurash-ai-release-apk` arxivini yuklab oling.
5. Ichidagi `app-arm64-v8a-release.apk` faylini Samsung Galaxy S22 Ultra telefoningizga o'rnating.
6. Ilova ichida yuqori o'ngdagi bulut belgisidan **Online server sozlamalari** ekranini ochib, HTTPS URL va API Key kiriting.

## Muhim eslatma
- `build_apk.yml` dagi APK hozircha debug imzo bilan yig'iladi (shaxsiy sinov uchun qulay). Play Store ga chiqarishdan oldin release keystore va foydalanuvchi autentifikatsiyasi qo'shilishi kerak.
