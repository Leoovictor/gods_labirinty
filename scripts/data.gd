extends RefCounted
## DADOS DO CAPÍTULO 1: fases, deuses aprisionados (falas de Story.swift) e heróis jogáveis.
## Cada fala é [quem, texto, expressão opcional]; quem = "narrador" (o Oráculo), "zeus" ou o id de um deus/herói.
##
## O NARRADOR É O ORÁCULO: uma figura encapuzada, sem rosto visível, que guarda o Templo do Oráculo, acima das nuvens,
## num lugar que não pertence a nenhum panteão. No poço de água parada do templo, ele vê todos os mundos.
## O juramento dele: ver tudo e nunca interferir, apenas contar. Quando a sombra rachou o céu entre o Olimpo e a terra
## dos Orixás, o poço mostrou tudo, e o Oráculo começou a narrar. Ele sabe mais do que diz (a quem a sombra obedece,
## por que nunca mostra o rosto): ganchos guardados para os próximos capítulos.

const PHASES := [
	{"name": "Labirinto de Pedra", "god": "xango", "boss_hp": 1.0, "torch": "#ff9a4a"},
	{"name": "Forja de Ferro", "god": "ogum", "boss_hp": 1.3, "torch": "#ff6a2a"},
	{"name": "Planície dos Ventos", "god": "iansa", "boss_hp": 1.6, "torch": "#8fd8ff"},
	{"name": "Templo da Paz", "god": "oxala", "boss_hp": 2.0, "torch": "#fff1c8"},
]

## FASE 0 · treino na Encruzilhada da Chegada (sem deus preso). Placas 1..8: [texto da placa, fala do Oráculo].
const TUTORIAL_PHASE := {"name": "Treino na Encruzilhada", "god": "", "boss_hp": 1.0, "torch": "#ffb86b"}
const TUTORIAL_SIGNS := {
	"1": ["A / D  ou  ← / →   andar", "Daqui do templo eu guio seus passos, Zeus. Primeiro, ande: A e D, ou as setas."],
	"2": ["Espaço   pular  ·  segure para ir mais alto", "Um degrau. Aperte Espaço para pular; segure o botão para pular mais alto."],
	"3": ["Pule antes da borda", "Buracos levam ao abismo. Pule antes da borda. Nos labirintos, cair custa uma das suas três vidas."],
	"4": ["L ou Shift   dash  (funciona no ar)", "Este é largo demais para um pulo só. Pule e, no ar, aperte L: um avanço rápido. Durante o dash nada te atinge."],
	"5": ["J   atacar  ·  K   raio de longe", "Bonecos de treino. Aperte J três vezes seguidas: o terceiro golpe é o mais forte. De longe, K lança um raio: mais fraco que o golpe, mas seguro."],
	"6": ["Q   especial  (barra amarela)", "A barra amarela é o especial: enche quando você acerta e derrota vilões. Desta vez eu a enchi para você. Aperte Q! E cuidado: o Obsessor atira de longe."],
	"7": ["Destrua o portal  ·  quebre vasos: cura", "Portais trazem vilões de outros mundos, em ondas. Destrua o portal para parar as ondas. A romã recupera vida, e vasos quebrados às vezes guardam gotas de cura."],
	"k": ["S ou ↓   abaixar  ·  abaixado + J   rasteira", "Segure S ou ↓ para abaixar: tiros e golpes altos passam por cima. Abaixado, J dá uma rasteira."],
	"9": ["F   aparar (parry): aperte quando o golpe chegar", "Este feiticeiro atira fogo. Aperte F no instante em que o tiro chegar: você apara e devolve o golpe! Aparar também atordoa quem ataca de perto."],
	"0": ["Relíquias liberam novos ataques  ·  B no mapa", "Um altar! Relíquias dos deuses estão espalhadas pelas fases. Cada uma libera um novo tipo de ataque. Você leva até três: troque no mapa, com B. Esta é a Queda do Martelo: pule, segure ↓ e ataque."],
	"8": ["E   falar  ·  Esc   pausa", "Nos labirintos, um deus estará preso no fim. Derrote o Guardião e aperte E para falar com ele. Agora entre no anel de luz."],
}
const TUTORIAL_END := [
	{"who": "narrador", "bg": "scene_oracle", "face": "happy", "text": "Muito bem. Você aprendeu tudo o que eu podia ensinar daqui do templo."},
	{"who": "narrador", "bg": "scene_oracle", "text": "Lembre-se: são três vidas. Se todas se forem, o poço escurece e você volta ao mapa. Os deuses libertados continuam livres."},
	{"who": "narrador", "bg": "freed", "text": "Agora siga pela estrada até o Labirinto de Pedra. Xangô espera."},
]

const NAMES := {
	"narrador": "Oráculo", "zeus": "Zeus", "xango": "Xangô", "ogum": "Ogum", "iansa": "Iansã", "oxala": "Oxalá",
}

## Retrato animado (4 quadros) de cada personagem nas telas de diálogo e seleção.
const PORTRAITS := {
	"zeus": "zeus_home_idle", "xango": "xango_home_idle", "ogum": "ogum_home_idle",
	"iansa": "god_iansa_idle", "oxala": "god_oxala_idle",
}

const GODS := {
	"xango": {
		"title": "Orixá da justiça e dos trovões",
		"cage": "xango_pf_idle",
		"plea": [
			["xango", "Um trovão estrangeiro? Quem é você?"],
			["zeus", "Sou Zeus, senhor dos trovões do Olimpo."],
			["xango", "Senhor dos trovões? Tire-me desta prisão... depois conversamos sobre isso.", "shout"],
		],
		"thanks": [
			["xango", "Livre! Você tem força, estrangeiro.", "happy"],
			["zeus", "Desde quando existe outro senhor dos trovões?"],
			["xango", "O céu não pertence a um único povo. Leve meus raios: vai precisar deles."],
			["narrador", "O poço me mostra o presente de Xangô: o raio de Zeus (K) agora recarrega duas vezes mais rápido e acerta mais forte. E Xangô também luta ao lado de Zeus: escolha-o no mapa.", "happy"],
		],
		"gift": "Raio de Xangô: recarga 2x e mais forte · Xangô jogável",
	},
	"ogum": {
		"title": "Orixá do ferro, abridor de caminhos",
		"cage": "ogum_pf_idle",
		"plea": [
			["ogum", "O ferro desta prisão não é deste mundo. Nem eu consigo quebrá-lo."],
			["ogum", "Abra o caminho até mim, Zeus. Daqui para a frente, eu abro o resto."],
		],
		"thanks": [
			["ogum", "Agora entendo: os dois mundos estão em perigo."],
			["ogum", "Os vilões que atravessam os portais vêm de terras geladas e de sombras antigas. Não são deste mundo nem do seu."],
			["ogum", "Onde houver um caminho fechado, conte comigo para abri-lo."],
			["narrador", "Vejo o ferro de Ogum reforçar Zeus: +20 de vida máxima. Ogum agora também pode ser escolhido no mapa.", "happy"],
		],
		"gift": "+20 de vida máxima · Ogum jogável",
	},
	"iansa": {
		"title": "Orixá dos ventos e das tempestades",
		"cage": "iansa_pf_idle",
		"plea": [
			["iansa", "Os ventos estão presos aqui comigo. Sinta como o ar parou."],
			["zeus", "Aguente firme! Já estou chegando."],
			["iansa", "Depressa. A tempestade não sabe esperar.", "shout"],
		],
		"thanks": [
			["iansa", "O vento voltou a soprar!", "happy"],
			["iansa", "Você não conhecia todas as forças deste mundo, não é, Zeus?"],
			["zeus", "...Estou começando a perceber."],
			["narrador", "Os ventos de Iansã sopram a favor: o especial carrega 50% mais rápido. Iansã agora também pode ser escolhida no mapa.", "happy"],
		],
		"gift": "Especial 50% mais rápido · Iansã jogável",
	},
	"oxala": {
		"title": "Orixá da criação e da paz",
		"cage": "oxala_pf_idle",
		"plea": [
			["oxala", "Calma, filho do Olimpo. Cada pedra tem o seu lugar."],
			["oxala", "Lute com paciência, e o caminho se mostrará."],
		],
		"thanks": [
			["oxala", "Obrigado, Zeus. Agora escute com atenção.", "happy"],
			["oxala", "O portal não surgiu por acaso. Alguém quer colocar os panteões uns contra os outros."],
			["zeus", "Então vamos descobrir quem. Juntos.", "happy"],
			["narrador", "Em todas as eras que vigiei este poço, nunca tinha visto isto: dois panteões lutando lado a lado.", "happy"],
			["narrador", "Mas a sombra fugiu por um novo portal... e do outro lado a água me mostra as terras do Brasil."],
			["narrador", "E a quem a sombra obedece? Isso eu ainda não posso contar. Ainda não. Capítulo 2 em breve.", "shout"],
		],
		"gift": "Oxalá jogável · Fim do Capítulo 1",
	},
}

## Heróis jogáveis. Só existem sprites de plataforma para Zeus, Xangô e Ogum (vindos do projeto em Swift).
const HEROES := {
	"zeus": {
		"name": "Zeus", "frames": "zeus_pf", "color": "#7ff8f0", "speed": 7.5, "damage": 1.0, "max_hp": 100,
		"special": "Tempestade do Olimpo", "special_desc": "Raios caem sobre todos os vilões à vista.",
		"passive": "Planar", "passive_desc": "Segure Espaço no ar para cair devagar, numa nuvem.",
	},
	"xango": {
		"name": "Xangô", "frames": "xango_pf", "color": "#ff7a3d", "speed": 6.9, "damage": 1.3, "max_hp": 115,
		"special": "Machado da Justiça", "special_desc": "Golpe no chão: onda de fogo e trovão ao redor.",
		"passive": "Salto do Trovão", "passive_desc": "Pulo duplo: o segundo pulo solta um estrondo que fere quem está perto.",
		"unlock": "Liberte Xangô no Labirinto de Pedra",
	},
	"ogum": {
		"name": "Ogum", "frames": "ogum_pf", "color": "#9dff7a", "speed": 8.4, "damage": 1.1, "max_hp": 100,
		"special": "Abre-Caminhos", "special_desc": "Avança como uma lança, atravessando os vilões.",
		"passive": "Pele de Ferro", "passive_desc": "Leva 25% menos dano e quase não é empurrado pelos golpes.",
		"unlock": "Liberte Ogum na Forja de Ferro",
	},
	"iansa": {
		"name": "Iansã", "frames": "iansa_pf", "color": "#ffb26b", "speed": 8.8, "damage": 0.95, "max_hp": 90,
		"special": "Vendaval", "special_desc": "Um tornado avança e arrasta os vilões pelo caminho.",
		"passive": "Ventania", "passive_desc": "Dois dashes no ar antes de tocar o chão.",
		"unlock": "Liberte Iansã na Planície dos Ventos",
	},
	"oxala": {
		"name": "Oxalá", "frames": "oxala_pf", "color": "#f4f8ff", "speed": 6.6, "damage": 1.15, "max_hp": 130,
		"special": "Luz da Criação", "special_desc": "Uma cúpula de luz cura o herói e fere os vilões ao redor.",
		"passive": "Paz Interior", "passive_desc": "Fora de perigo por 4 s, recupera vida aos poucos.",
		"unlock": "Liberte Oxalá no Templo da Paz",
	},
}
## Capítulos da história. A placa (art_src/logo/chapter_sheet) não tem texto: o título é escrito pelo jogo por cima.
const CHAPTERS := [
	{"num": 1, "title": "O Encontro dos Panteões", "land": "Terra dos Orixás", "art": "chapter_1", "color": "#ffd9a0"},
	{"num": 2, "title": "Terra Brasilis", "land": "Brasil", "art": "chapter_2", "color": "#d8ffb0"},
	{"num": 3, "title": "O Caminho do Olimpo", "land": "Rumo ao Olimpo", "art": "chapter_3", "color": "#c8f6ff"},
]
const CURRENT_CHAPTER := 1

const HERO_ORDER := ["zeus", "xango", "ogum", "iansa", "oxala"]

## Retratos de diálogo falando (gerados no ChatGPT, art_src/sprites): <id>_portrait_talk_01..03, _blink, _happy, _shout.
const TALK := {"narrador": "oracle_portrait", "zeus": "zeus_portrait", "xango": "xango_portrait", "ogum": "ogum_portrait", "iansa": "iansa_portrait", "oxala": "oxala_portrait"}

## Abertura do jogo, contada pelo Oráculo. "bg" troca a imagem de fundo; "face" é a expressão no fim da fala.
## Expressões do Oráculo: "happy" = visão (luz turquesa no capuz), "shout" = aviso (luz violeta).
const INTRO := [
	{"who": "narrador", "bg": "scene_oracle", "text": "Há eras eu guardo este templo, acima das nuvens, num lugar que não pertence a nenhum panteão."},
	{"who": "narrador", "bg": "scene_oracle", "text": "Não tenho nome. Ninguém vê meu rosto. Fiz um único juramento: ver tudo e nunca interferir. Apenas contar."},
	{"who": "narrador", "bg": "scene_vision", "face": "happy", "text": "Mas esta noite a água do poço tremeu... e me mostrou uma rachadura entre dois mundos."},
	{"who": "narrador", "bg": "scene_portal", "text": "No Monte Olimpo, um portal se abriu. Zeus, certo de que nada poderia ameaçá-lo, atravessou."},
	{"who": "narrador", "bg": "scene_world", "text": "Do outro lado ficava a terra dos Orixás. E o céu de lá já estava rachado."},
	{"who": "narrador", "bg": "scene_shadow", "face": "shout", "text": "Uma sombra atravessou junto com ele. Abriu portais para outros mundos, trouxe vilões de mitologias distantes e aprisionou os deuses daqui."},
	{"who": "zeus", "bg": "scene_shadow", "face": "shout", "text": "Draugrs, lobos de gelo, feiticeiras... nada disso pertence a esta terra."},
	{"who": "narrador", "bg": "scene_oracle", "text": "Eu não posso intervir. Mas posso narrar... e você, que me escuta, pode guiar os passos dele."},
	{"who": "narrador", "bg": "scene_alliance", "face": "happy", "text": "Atravesse os labirintos, destrua os portais e liberte os deuses. Estarei observando pelo poço."},
]

## {hero} vira o nome/id do herói que caiu; {art} vira a arte de fim de jogo (scripts/gameover.gd).
const GAME_OVER := [
	{"who": "narrador", "bg": "{art}", "face": "shout", "text": "A água do poço escureceu. {hero} caiu pela última vez, e a sombra fecha os labirintos..."},
	{"who": "{hero}", "bg": "{art}", "text": "Ainda não acabou. Eu vou me levantar."},
	{"who": "narrador", "bg": "scene_oracle", "text": "A água volta a clarear. Os deuses que você libertou continuam livres, e as vidas foram restauradas. Continue."},
]


## ---------------------------------------------------------------- RELÍQUIAS (builds)
## Encontradas em altares nas fases. Liberam novos ataques; o herói leva até 3 (tela de build no mapa, tecla B).
## Ícones gerados com o ChatGPT (art_src/relics).
const MAX_BUILD := 3
const RELIC_ORDER := ["martelo", "oxe", "brasa", "lanca", "semente", "leque", "corrente", "egide"]
const RELICS := {
	"martelo": {"name": "Queda do Martelo", "desc": "No ar, segure ↓ e ataque: mergulho que esmaga o chão em volta.", "color": "#d9c7a0"},
	"oxe": {"name": "Oxê de Xangô", "desc": "O 3º golpe do combo solta uma onda de trovão que atravessa os vilões.", "color": "#ff6a5a"},
	"brasa": {"name": "Brasa da Forja", "desc": "Seus golpes incendeiam: o vilão queima por 3 segundos.", "color": "#ff9a3c"},
	"lanca": {"name": "Lança de Ogum", "desc": "Ataque durante o dash: estocada de lança que atravessa tudo.", "color": "#7fd6a0"},
	"semente": {"name": "Semente do Iroko", "desc": "Cada vilão derrotado devolve 3 de vida.", "color": "#ff5a7a"},
	"leque": {"name": "Leque de Iansã", "desc": "O dash vira um corte de vento: fere quem você atravessa.", "color": "#ffc07a"},
	"corrente": {"name": "Raio em Cadeia", "desc": "O raio (K) salta para mais 2 vilões próximos.", "color": "#7ff8f0"},
	"egide": {"name": "Égide", "desc": "Aparar (F) solta uma onda de choque que fere todos por perto.", "color": "#44e6de"},
}
## Relíquias de cada fase (0 = treino). Cada uma aparece num altar até ser encontrada.
const PHASE_RELICS := {0: ["martelo"], 1: ["oxe", "brasa"], 2: ["lanca", "semente"], 3: ["leque", "corrente"], 4: ["egide"]}

## ---------------------------------------------------------------- PONTOS
const SCORE := {"flyer": 60, "brute": 90, "wolf": 80, "caster": 90, "draugr": 100, "portal": 250, "boss": 1500, "dummy": 10}
const SCORE_PARRY := 150
const SCORE_CLEAR := 2000
const SCORE_LIFE := 500
