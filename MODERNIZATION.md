# Termux Modern — форк rustyheadbear/termux-app

Форк upstream `termux/termux-app` (ветка upstream — `master`, работы — ветка
`modern/android16`). Цель: осовременить приложение под Android 15/16
(Android 16 — основная тестовая машина, Xiaomi).

## Что уже сделано (v1)

| Область | Было (upstream) | Стало (форк) |
|---|---|---|
| compileSdk | 36 | 36 (без изменений) |
| minSdk | 21 (Android 5) | 24 (Android 7) |
| AGP / Gradle / Java | 8.13.2 / 9.2.1 / 17 | без изменений |
| Зависимости | core 1.13.1, material 1.12.0, guava **24.1 (2018)** | core 1.15.0, material 1.13.0, guava 31.1-jre, annotation 1.9.1, desugar 2.1.5 |
| 16 KB page size | нет | `-Wl,-z,max-page-size=16384` во всех трёх нативных модулях + `useLegacyPackaging false` + `android:pageSizeCompat="enabled"` |
| Foreground service | без типа (сломается при target ≥ 34) | `foregroundServiceType="specialUse"` + `FOREGROUND_SERVICE_SPECIAL_USE` + трёхаргументный `startForeground()` на API 31+ |
| Predictive back | только `onBackPressed()` (на API 35+ не вызывается) | `OnBackPressedCallback` → тот же обработчик |
| Edge-to-edge | — | opt-out на время эксперимента (см. «дилемма targetSdk») |
| exec шелла | прямой `execvp()` | fallback: при неудаче — запуск через `/system/bin/linker64` |
| Версия | 0.118.0 (118) | 0.119.0 (119) |
| CI | upstream `debug_build.yml` | свой `build-modern.yml`: обе сборки + Release по тегу `modern-v*` |

## Дилемма targetSdk (главный риск)

Upstream держит `targetSdkVersion=28` не по лени: начиная с API 29 Android
запрещает `exec()` бинарей из домашнего каталога приложения, а Termux
запускает шелл именно из `$PREFIX/bin/`. Поднять цифру вслепую = риск
получить терминал, который не открывает шелл вообще.

Поэтому форк собирает **два APK** (GitHub Actions, матрица `target_sdk`):

- `termux-modern-target28_*.apk` — безопасная сборка, все правки выше включены, targetSdk как у upstream;
- `termux-modern-target35_*.apk` — **экспериментальная**, targetSdk 35 (Android 15), плюс linker-fallback в `termux.c`.

Ставить только arm64-v8a на нашем телефоне (Xiaomi 2311DRK48G, Android 16).

Решение по умолчанию принимать **после** проверки target35 на устройстве
(чек-лист ниже). Если шелл стартует и `pkg` работает — поднимаем targetSdk
в значения по умолчанию и идём к API 36. Если нет — target28 остаётся
дефолтом, а target35 остаётся лабораторной веткой.

## Установка: параллельно с официальным Termux

Начиная с ветки `modern/parallel-install` форк ставится **отдельным
приложением** рядом с официальным Termux и не требует его удаления:

- `applicationId` = `termux.mod`, префикс = `/data/data/termux.mod/files/usr`;
- Java-namespace и имена классов/компонентов остаются `com.termux.*`
  (их используют скрипты bootstrap и `am.apk`);
- при первом запуске официальный bootstrap побайтово патчится под префикс
  `termux.mod` (все замены равной длины, включая ELF-бинарники), а в APT
  устанавливается хук `libexec/termux-mod/repack-debs`: при установке
  пакетов из официального репозитория он перепаковывает `.deb` под
  `termux.mod`/`/data/data/termux.mod`.

Порядок:

1. Установить APK форка как обычное приложение (рядом с официальным Termux;
   старый `com.termux.modern` можно удалить).
2. Первый запуск: даст распаковать и пропатчить bootstrap.
3. `pkg update && pkg install htop` — должно работать без ручных правок.

Плагины Termux:API / Termux:Boot / Termux:Widget от официального Termux
не совместимы с форком (у них `sharedUserId="com.termux"` и другая подпись),
пока их не пересоберут с `termux.mod` и тем же ключом. Официальный Termux
и его данные при этом не затрагиваются.

## Чек-лист проверки target35 на Android 16

- [ ] Приложение открывается, появляется приглашение шелла (проверка exec)
- [ ] `pkg update && pkg install -y htop` — сеть, apt, запуск бинарей из `$PREFIX/bin`
- [ ] `ls ~/storage/shared` — доступ к хранилищу
- [ ] Кнопка «назад» при открытом drawer + поворот экрана (predictive back целиком: свайп-назад не должен мгновенно закрывать приложение)
- [ ] Уведомление «Termux» в шторке (typed FGS)
- [ ] `termux-battery-status` (Termux:API) — ожидается отказ из-за подписи, это известное ограничение v1, не баг target35

## TODO после v1

- Свой release-ключ в GitHub Secrets (стабильные обновления между сборками форка; всё равно не совместим с официальным ключом).
- Runtime-запрос `POST_NOTIFICATIONS` (на API 33+ без него уведомление может прятаться, FGS при этом работает).
- Настоящий edge-to-edge вместо opt-out.
- Пересборка `termux-api` (и при нужде Boot/Widget) тем же ключом — вернуть плагины.
- Форк `termux-packages` под pacman-зеркала/Turbo — отдельная задача.
- targetSdk 36 после успешной проверки 35.

## Синхронизация с upstream

```bash
git fetch upstream
git checkout modern/android16
git merge upstream/master   # или rebase — как удобнее; CI это не ломает
```
