# carinae-ambiente

O ambiente gráfico do **CarinaeOS** — Gravidade (janelas) + Aurora (barra, Dock, lançador, área de trabalho)
e os apps Carinae — para instalar **em qualquer distribuição Linux**, com as duas sessões: **X11** e **Wayland**.
É o mesmo ambiente do CarinaeOS: os ficheiros em `dados/` são cópias exatas do sistema de referência.

## Como é

| | |
|---|---|
| ![Área de trabalho](capturas/area.jpg) | ![Lançador](capturas/faixa.jpg) |
| ![Menu do lótus](capturas/menu.jpg) | ![Dock e leitor de música](capturas/musica.jpg) |

## Instalar

```bash
curl -fsSL https://raw.githubusercontent.com/leothemurphy/carinae-ambiente/main/instalar.sh | bash
```

Funciona em Debian 13, Ubuntu 25.10, Fedora, Arch/Manjaro e openSUSE Tumbleweed. Pede a senha de
administrador, instala o que falta, compila e instala. O ambiente que já tem fica onde está: no ecrã de entrada
passam a existir **CarinaeOS (Gravidade)** (X11) e **CarinaeOS Wayland**.

Em **Debian e Ubuntu** (64 bits) instala também as apps do CarinaeOS, já compiladas e com atualizações pelo apt:
**Carinae Planilha** (folhas de cálculo, abre e grava .xlsx), **Carinae Dossiê** (texto, .docx) e o navegador
**Avanti**. Para não as instalar: `CARINAE_SEM_APPS=1 bash instalar.sh`. Nas outras distribuições ficam de fora
(só existem em .deb).

## O que há aqui

| Pasta | O que é |
|---|---|
| `fonte/ambiente` | O código da sessão X11: Gravidade, Aurora, Carinae Terminal, senha, bloqueio, energia (C++/Qt 6) |
| `fonte/wayland` | O código da sessão Wayland: Gravidade-wl (wlroots 0.19), Aurora-wl, bloqueio, energia, captura, monitores |
| `dados/` | Os ficheiros do ambiente **tal como estão no PC de referência**: apps (QML/Python), lótus e ícones WhiteSur, temas, papéis de parede, sessões, tela de entrada |
| `ferramentas/dados.py` | Refaz `dados/` a partir do sistema de referência (a pasta `sistema/` do [carinae-iso](https://github.com/leothemurphy/carinae-iso)) |

## Testado

A cada mudança, o GitHub instala tudo em Debian 13, Ubuntu 25.10, Fedora, Arch e openSUSE e confirma que os
programas têm todas as bibliotecas, que o QML carrega e que **todos os ficheiros ficam iguais aos do CarinaeOS**
(separador *Actions*).
