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

## 2) Команда для App Store IPA в `build-output`

Замени `BUILD_NUMBER` на нужный номер билда.

```bash
python3 build-system/Make/Make.py \
  --overrideXcodeVersion \
  --cacheDir="$HOME/telegram-bazel-cache" \
  build \
  --configurationPath=build-system/appstore-configuration.json \
  --codesigningInformationPath=build-input/codesigning \
  --buildNumber=1 \
  --appVersion=1.0.1 \
  --configuration=release_arm64 \
  --target=//Telegram:Telegram \
  --outputBuildArtifactsPath=build-output
```

После успешной сборки файлы будут здесь:
- `build-output/Telegram.ipa`
- `build-output/Telegram.DSYMs.zip`
