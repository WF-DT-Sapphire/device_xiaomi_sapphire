# Titanium Browser (prebuilt)

Pasta organizada para o navegador Titanium no sapphire.

## Estrutura

| Arquivo | Funcao |
|---|---|
| `version.env` | Versao e URL do APK (unico lugar para atualizar) |
| `download.sh` | Baixa `Titanium.apk` se ainda nao existir (idempotente) |
| `Android.bp` | Define o modulo `android_app_import` |
| `Titanium.apk` |Gerado por `download.sh` (nao versionado) |

## Atualizar versao

Edite `VERSAO` em `version.env`, apague `Titanium.apk` e rode:

```bash
bash device/xiaomi/sapphire/prebuilt/titanium/download.sh
```

## Integracao

O patcher da DT (`vendorsetup.sh`, funcao `losmg_apply_titanium`) chama
`download.sh` e garante que `PRODUCT_PACKAGES += Titanium` existe em
`device.mk`. Nao e preciso rodar nada na mao.
