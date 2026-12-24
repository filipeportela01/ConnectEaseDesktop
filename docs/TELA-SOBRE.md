# Tela "Sobre" no celular

Em Configurações → Sobre, a versão e o link do código-fonte ficam em linhas separadas (desde 24/12/2026), no iPhone e no Android. As duas saem de `flutter/lib/mobile/widgets/about_tiles.dart`.

## Por que o link tem linha própria

O link era o `value` da linha da versão. No iPhone, o `settings_ui` 2.0.2 desenha o `value` ao lado do título e não quebra o texto: o link passava da borda e a versão ficava espremida. No Android o `value` vai embaixo do título, por isso o defeito não aparecia lá.

**Texto longo em linha de configuração vai no `title`, nunca no `value`.**

## Tradução de "Version"

A chave de tradução é `Version`, sem dois-pontos. Até 24/12/2026 a tela pedia `"Version: "`, que não existe em `src/lang/`, e o texto saía em inglês em todos os idiomas. **Chave que não existe não dá erro: a tela mostra a própria chave.**

## Testes

`flutter/test/about_tiles_test.dart` cobre iOS e Android em 320 e 390 px, com letra normal e ampliada. O arquivo do widget não importa `common.dart` nem `consts.dart` de propósito: assim o teste roda sem o bridge do Rust.
