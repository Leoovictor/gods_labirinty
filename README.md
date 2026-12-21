# Labyrinth of the Gods — protótipo HD-2D (Godot 4)

Roguelite de ação em plataforma com visual HD-2D, na história de "O Encontro dos Panteões"
(Capítulo 1: a terra dos Orixás). Zeus atravessa um labirinto sorteado, enfrenta as criaturas
da sombra e liberta Xangô, que dá o Raio de presente para as próximas tentativas.

## Como abrir

1. Instale o Godot 4 (versão padrão, não a .NET).
2. Abra o Godot → **Importar** → escolha `project.godot` desta pasta.
3. Aperte **F5** (Executar projeto).

## Controles

| Ação | Teclado | Controle |
| --- | --- | --- |
| Mover | A/D ou ←/→ | Analógico / D-pad |
| Pular (segure para ir mais alto) | Espaço, W ou ↑ | A |
| Atacar (combo de 3) | J ou Z | X |
| Dash (invencível) | L, Shift ou C | B / RB |
| Raio de Xangô | K ou X | Y |
| Pular fala | Enter | Select |
| Nova tentativa | R | Start |

## Onde está cada coisa

| Arquivo | O que faz |
| --- | --- |
| `scripts/main.gd` | Monta o mundo: ambiente HD-2D, labirinto, câmera, golpes, hit-stop, prisão de Xangô e falas |
| `scripts/player.gd` | Zeus: corrida, pulo com coyote time e buffer, dash, combo, raio, dano |
| `scripts/enemy.gd` | Vilões (Draugr, Lobo de gelo, Obsessor, Feiticeira), Guardião da Sombra e portais |
| `scripts/rooms.gd` | Salas em texto e o sorteio de cada tentativa (edite aqui para criar salas novas) |
| `scripts/art.gd` | Carrega as artes de `assets/` (sprites de 18 px por unidade, pés na base do quadro) |
| `scripts/pixel_art.gd` | Texturas de pedra e mármore geradas por código |
| `scripts/autoplay.gd` | Piloto automático para testes |
| `scripts/fx.gd` | Brilhos, faíscas, arcos de golpe, números de dano |
| `scripts/hud.gd` | Vida, dracmas, barra do chefe, diálogos com retrato |
| `scripts/run_state.gd` | O que sobrevive entre tentativas (raio liberado, dracmas) e os controles |

## Fluxo do jogo

Tela inicial (`title.tscn`) → abertura em diálogo (`dialogue.tscn`) → mapa da terra dos Orixás (`map.tscn`) → fase (`main.tscn`).
Ao derrotar o Guardião da Sombra, o deus da fase é libertado; chegue perto e aperte **E** para falar com ele.
O diálogo leva de volta ao mapa, com a próxima fase liberada.

- **4 fases:** Labirinto de Pedra (Xangô), Forja de Ferro (Ogum), Planície dos Ventos (Iansã), Templo da Paz (Oxalá).
- **3 vidas:** ao cair, a fase recomeça com outro labirinto; sem vidas, volta ao mapa (os deuses libertados continuam livres).
- **Especial (Q):** a barra enche acertando e derrotando vilões. Zeus: Tempestade do Olimpo; Xangô: Machado da Justiça; Ogum: Abre-Caminhos.
- **Heróis:** Xangô, Ogum, Iansã e Oxalá ficam jogáveis quando libertados. No mapa, **Tab** abre a seleção.
- O progresso fica salvo (`user://save.json`); "Continuar" na tela inicial.
- Falas, fases e heróis ficam em `scripts/data.gd`.

## O Oráculo (narrador) e a Fase 0

- O narrador é o **Oráculo**: uma figura encapuzada, sem rosto, que vigia todos os mundos pelo poço do seu templo
  e jurou nunca interferir, apenas contar. A arte (retrato falando, templo e visão no poço) está em `art_src/oracle/`.
- **Fase 0 · Treino na Encruzilhada:** no mapa, o ponto de partida. O Oráculo ensina andar, pular, dash, combo,
  especial, portais e romã. No treino não se perde vida.

## Combate: parry, abaixar e pontos

- **F · aparar (parry):** aperte no instante do golpe. Tiros voltam para quem atirou (dano dobrado); quem ataca de perto
  fica tonto e leva +50% de dano. Ondas no chão do Guardião não dá para aparar: pule.
- **S / ↓ · abaixar:** a área atingível fica menor e tiros altos passam por cima. Abaixado, **J** dá uma rasteira.
- **Pontos:** cada vilão vale pontos, multiplicados pelo combo (+5% por acerto seguido, até x3; levar dano zera).
  No fim da fase: bônus de fase, de tempo e de vidas. O recorde de cada fase aparece no mapa.

## Poderes passivos dos heróis

| Herói | Passivo | Efeito |
|---|---|---|
| Zeus | Planar | Segure Espaço no ar para cair devagar, numa nuvem |
| Xangô | Salto do Trovão | Pulo duplo; o segundo pulo solta um estrondo que fere quem está perto |
| Ogum | Pele de Ferro | 25% menos dano e quase não é empurrado |
| Iansã | Ventania | Dois dashes no ar |
| Oxalá | Paz Interior | Fora de perigo por 4 s, recupera vida aos poucos |

Pulo e queda soltam poeira (mais forte em quedas altas). Ao entrar na arena do Guardião, um portão de ferro cai
atrás do herói e não deixa voltar. O fundo tem objetos 3D sem interação: arcos, estátuas, braseiros, estandartes,
correntes e escadas quebradas.

## Editar o cenário

As salas são mapas de letras em `scripts/rooms.gd` (a legenda está no topo do arquivo). Troque as letras e aperte Play
no Godot. Além do que está no mapa, o jogo espalha sozinho decoração (12 objetos do ChatGPT em `art_src/decor/`),
vasos quebráveis e os altares das relíquias.

## Vasos, cura e fim de jogo

- Vasos, ânforas, caixas e urnas amaldiçoadas espalhados pelas fases quebram com golpes (explodem em pixels) e soltam
  gotas de cura (+10 / +30) ou moedas. Vilões às vezes soltam gotas de cura (mais quando a vida está baixa); portais e o
  chefe sempre soltam uma grande. Arte do ChatGPT em `art_src/props/`.
- **Fim de jogo:** ao perder as 3 vidas, uma tela com arte do ChatGPT (`art_src/gameover/`): Zeus caído no labirinto,
  ou o poço do Oráculo escurecendo para os outros heróis, com pontos e tempo da tentativa; depois o Oráculo fala e volta ao mapa.

## Relíquias (builds)

Altares nas fases guardam relíquias que liberam novos ataques. Leve até 3; troque no mapa com **B**.
Ícones gerados com o ChatGPT (`art_src/relics/`).

| Relíquia | Onde | Efeito |
|---|---|---|
| Queda do Martelo | Treino | no ar, ↓ + atacar: mergulho que esmaga o chão |
| Oxê de Xangô | Fase 1 | 3º golpe solta uma onda de trovão |
| Brasa da Forja | Fase 1 | golpes incendeiam (3 s) |
| Lança de Ogum | Fase 2 | atacar durante o dash: estocada |
| Semente do Iroko | Fase 2 | cada vilão derrotado cura 3 |
| Leque de Iansã | Fase 3 | o dash corta quem você atravessa |
| Raio em Cadeia | Fase 3 | o raio salta para mais 2 vilões |
| Égide | Fase 4 | aparar solta uma onda de choque |

Quadros novos dos 5 heróis (abaixar, rasteira, parry, mergulho): `art_src/sprites/<heroi>_combat_sheet.png`.
Os testes com `--autoplay` gravam em `user://save_test.json`, sem mexer no save de quem joga.

## História e vilões

Os vilões vêm de outras mitologias e atravessaram os **portais da sombra** para a terra dos Orixás:
Draugr e Lobo de gelo (nórdicos), Obsessor (espírito da sombra), Feiticeira-maldição e o Guardião da Sombra (chefe).
Ataques à distância: o Obsessor paira e atira orbes de sombra, a Feiticeira lança fogo, o Draugr arremessa machados de gelo
e o Guardião solta um leque de orbes. Os voadores colidem com o cenário.
Quando Zeus chega perto de um portal, ele solta ondas de vilões (até 3 ondas, no máximo 3 vivos por vez).
Destrua o portal para parar as ondas. A romã recupera 25 de vida.

## Artes

- `assets/` tem as artes do jogo em Swift (`MyApp/Assets.xcassets`): Zeus, Xangô, vilões, portal, pedra, romã e o céu do Olimpo.
- As molduras das barras de vida foram geradas com o ChatGPT (ferramenta de imagem do Codex CLI).
  O pedido está em `art_src/hud/prompts.py` e o recorte em `art_src/hud/cut_healthbars.py`:

```bash
~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py art_src/hud healthbar_sheet
python3 art_src/hud/cut_healthbars.py
```

- Arte da tela inicial: `art_src/title/` (ChatGPT). Mapa: `art_src/ui/` (só a terra dos Orixás).
- Animações novas (andar, dash, dano, golpe final, especial; Iansã e Oxalá completas) e retratos falando:
  `art_src/sprites/prompts.py`, recortados por `art_src/sprites/cut_sprites.py`.

Capítulos: 1 · terra dos Orixás (este) · 2 · Brasil · último · o caminho para o Olimpo.

## Testes automáticos

```bash
godot --path . -- --autoplay --god --seed=2
```

`--autoplay` joga sozinho (o fluxo inteiro, da tela inicial ao fim), `--level --phase=N --hero=xango` vai direto para uma fase, `--god` deixa Zeus invencível, `--boss` começa perto do chefe,
`--seed=N` repete o mesmo labirinto e `--debug` imprime o estado no terminal.

## O que faz o visual parecer HD-2D

- Sprites em pixel art (`Sprite3D`, filtro *nearest*) dentro de um cenário 3D de blocos.
- Texturas de pedra com *normal map*: a luz das tochas raspa no relevo.
- Tochas com luz dinâmica, sombras, brasas e névoa volumétrica.
- Bloom (brilho em HDR) nos golpes, no raio e nas chamas.
- Profundidade de campo: escombros na frente e colunas ao fundo ficam desfocados.
- Vinheta escura nas bordas.

## Próximos passos sugeridos

- Biomas para Ogum, Iansã e Oxalá, cada um com chefe e presente próprios.
- Armas e poderes sorteados durante a tentativa e uma loja de dracmas entre tentativas.
