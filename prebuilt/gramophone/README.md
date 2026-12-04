# packages_apps_Gramophone

Gramophone player prebuilt para sapphire (SM6225 / LOS 23.2).

Mesmo padrao do Titanium: o APK nao fica no repo, o `download.sh` busca sob demanda usando a URL em `version.env`. O APK tem ~12 MB, entao se quiser versionar e so colocar `Gramophone.apk` aqui.

| Arquivo | Funcao |
|---|---|
| `version.env` | URL do APK (unico lugar para atualizar) |
| `download.sh` | baixa `Gramophone.apk` se ausente (idempotente) |
| `Android.bp` | modulo `android_app_import` `Gramophone` |
| `.gitattributes` | prepara `*.apk` para Git LFS se quiser versionar |

Uso: clone em `device/xiaomi/sapphire/prebuilt/gramophone`, rode `bash download.sh` e adicione `PRODUCT_PACKAGES += Gramophone` ao `device.mk` da DT.
