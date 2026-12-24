<p align="center">
  <img src="res/icon.png" width="128" alt="ConnectEaseDesktop"><br>
  <b>ConnectEaseDesktop</b><br>
  Acesso remoto — Android, iOS e Windows
</p>

> Baseado no [RustDesk](https://github.com/rustdesk/rustdesk) © Purslane Tech Pte. Ltd. e contribuidores.
> Licenciado sob [AGPL-3.0](LICENCE). Não é afiliado à equipe do RustDesk. Veja [NOTICE](NOTICE).

## Diferenças em relação ao RustDesk

- Nome, ícones e tema branco/laranja (`#FF6A00`).
- Servidor e chave pública embutidos no build via variáveis de ambiente (nunca no código).
- Chamada de voz e visualização de câmera desativadas (`src/brand.rs`, `flutter/lib/consts.dart`).
- No iPhone, aba para compartilhar a tela, somente visualização ([docs/IOS-VER-TELA.md](docs/IOS-VER-TELA.md)).
- Na tela "Sobre" do celular, o link do código-fonte tem linha própria ([docs/TELA-SOBRE.md](docs/TELA-SOBRE.md)).
- Build conduzido pelo ambiente de build, fora deste repositório.

O README original do RustDesk está em [docs/README-RustDesk.md](docs/README-RustDesk.md), com instruções detalhadas de compilação.

## Assinatura e publicação

O repositório **não guarda credencial nem configuração de ambiente**: sem keystore,
sem `.p12`, sem provisioning profile, sem Team ID e sem a lista de variáveis que o
build consome. Tudo isso é injetado por quem compila.

Os identificadores públicos são placeholders, resolvidos no momento do build:
`__APP_ID__` (bundle id / `applicationId`) e `__COMPANY__`.

Para que isso não se perca por descuido, o repositório tem `pre-commit` com `gitleaks` e
uma checagem que recusa commit onde esses campos voltem a ser literais ou onde
`DEVELOPMENT_TEAM` apareça preenchido:

```bash
pip install pre-commit && pre-commit install
```

Falso positivo do `gitleaks` se resolve com allowlist em `.gitleaks.toml`, nunca com
`--no-verify`.

## Licença

AGPL-3.0 — ver [LICENCE](LICENCE). Quem distribuir o app (inclusive pelas lojas) deve disponibilizar o código-fonte correspondente; o link está na tela "Sobre" e deve constar na descrição da loja.
