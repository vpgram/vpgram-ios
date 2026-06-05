# Telegram iOS Build Commands

## 1) Команда для разработки и запуска на девайсе (dev signing)

Запускай эту команду перед работой в Xcode, чтобы проект был в dev-режиме.

```bash
python3 build-system/Make/Make.py \
  --overrideXcodeVersion \
  --cacheDir="$HOME/telegram-bazel-cache" \
  generateProject \
  --configurationPath=build-system/template_minimal_development_configuration.json \
  --xcodeManagedCodesigning
```

## 2) Команда для App Store IPA + загрузка dSYM в Crashlytics

```bash
BUILD_NUMBER=1 APP_VERSION=1.0.2 ./scripts/build_appstore_with_crashlytics.sh
```

После успешной сборки и загрузки символов:
- `build-output/Telegram.ipa`
- `build-output/Telegram.DSYMs.zip`

Если нужно загрузить dSYM отдельно для уже собранного архива:

```bash
./scripts/upload_crashlytics_dsyms.sh build-output
```
