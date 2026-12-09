# Remember

App Android de lembretes e listas (mercado, farmácia, viagem...), feita em Flutter.

## Atualizar o telemóvel pela internet

A cada `git push` na `main`, o GitHub Actions ([release.yml](.github/workflows/release.yml)):

1. corre os testes;
2. compila o APK com o número de build `10000 + nº da execução`;
3. publica uma **Release** com o `remember.apk` e a mensagem do commit como notas.

Ao abrir, a app consulta a última Release ([updater.dart](lib/updater.dart)). Se for mais
nova do que a instalada, mostra **"Nova versão disponível → Atualizar"** na tela inicial.
O APK é descarregado e o Android pede para confirmar a instalação. Os dados são mantidos.

### Configuração (uma vez)

O APK tem de ser assinado sempre com a mesma chave, senão o Android recusa instalar por
cima. O workflow usa a chave de debug do PC (`~/.android/debug.keystore`), guardada no
secret **`ANDROID_DEBUG_KEYSTORE_BASE64`** (Settings → Secrets and variables → Actions):

```sh
base64 -w0 ~/.android/debug.keystore
```

No telemóvel, na primeira atualização, permita ao navegador "instalar apps desconhecidas".

### Observações

- O repositório tem de ser público (a app consulta a API do GitHub sem login).
- Builds feitos no PC usam o número do `pubspec.yaml` (ex.: 2, ou 2000+ com `--split-per-abi`), mais baixo que os do
  GitHub (10001+). Depois de instalar uma versão do GitHub, para instalar uma do PC é
  preciso desinstalar antes, ou usar `--build-number` maior.
