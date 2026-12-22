#!/usr/bin/env python3
"""Garante que identificador publico e credencial de assinatura nao entrem no repositorio."""

from __future__ import annotations

import re
import sys
from pathlib import Path

APP_ID = "__APP_ID__"
COMPANY = "__COMPANY__"

# sufixo e aceito: bundle de extensao e filho do bundle do app
_OK_APP_ID = re.compile(rf"^{re.escape(APP_ID)}(\.[A-Za-z0-9_-]+)*$")

# (sufixo do caminho, regex com o valor no grupo 1, nome do campo, trecho que o
# caminho precisa conter -- "" quando vale para qualquer caminho)
CAMPOS = (
    ("build.gradle", re.compile(r'(?m)^\s*applicationId\s+"([^"]+)"'), "applicationId", ""),
    ("build.gradle", re.compile(r'(?m)^\s*namespace\s+"([^"]+)"'), "namespace", ""),
    ("AndroidManifest.xml", re.compile(r'package\s*=\s*"([^"]+)"'), "package", ""),
    # so o app iOS: o projeto macOS carrega o identificador do upstream
    ("project.pbxproj", re.compile(r'PRODUCT_BUNDLE_IDENTIFIER\s*=\s*"?([^";]+)"?;'),
     "PRODUCT_BUNDLE_IDENTIFIER", "flutter/ios/"),
    ("Appfile", re.compile(r'package_name\(\s*"([^"]+)"'), "package_name", ""),
    ("Appfile", re.compile(r'app_identifier\(\s*"([^"]+)"'), "app_identifier", ""),
    ("Cargo.toml", re.compile(r'(?m)^\s*identifier\s*=\s*"([^"]+)"'), "identifier", ""),
    # so os fontes do app: outros modulos tem pacote proprio (ex.: `package ffi`)
    (".kt", re.compile(r"(?m)^\s*package\s+([\w.]+)\s*$"), "package", "/kotlin/app/"),
)

TEAM_ID = re.compile(r'DEVELOPMENT_TEAM\s*=\s*"?([A-Z0-9]{10})"?\s*;')
ASSINATURA = (".pbxproj", ".plist", ".xcconfig", ".gradle", ".properties")


def confere(caminho: Path) -> list[str]:
    try:
        texto = caminho.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError):
        return []
    nome = caminho.name
    problemas = []

    caminho_posix = caminho.as_posix()
    for sufixo, padrao, campo, exige in CAMPOS:
        if not (nome == sufixo or nome.endswith(sufixo)):
            continue
        if exige and exige not in caminho_posix:
            continue
        for achado in padrao.finditer(texto):
            valor = achado.group(1).strip()
            if _OK_APP_ID.match(valor):
                continue
            linha = texto[: achado.start()].count("\n") + 1
            problemas.append(
                f"{caminho}:{linha}: {campo} esta literal ({valor!r}); use {APP_ID}"
            )

    if caminho.suffix in ASSINATURA and TEAM_ID.search(texto):
        linha = texto[: TEAM_ID.search(texto).start()].count("\n") + 1
        problemas.append(
            f"{caminho}:{linha}: DEVELOPMENT_TEAM preenchido; deixe \"\" (o build injeta)"
        )
    return problemas


def main(argv: list[str]) -> int:
    problemas = [p for a in argv for p in confere(Path(a))]
    if not problemas:
        return 0
    print("Identidade nao pode ser gravada neste repositorio:\n", file=sys.stderr)
    for p in problemas:
        print(f"  {p}", file=sys.stderr)
    print(
        f"\nOs valores reais entram no build, que resolve {APP_ID} e {COMPANY}.\n"
        "Nao contorne com --no-verify.",
        file=sys.stderr,
    )
    return 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
