extends RefCounted
## DADOS DOS CAPÍTULOS: fases, deuses aprisionados e heróis jogáveis.
## Ordem da história: 1 · Terra Brasilis (Tupã, Jaci, Iara, Curupira) → 2 · deuses nórdicos → 3 · Orixás, terminando no Olimpo.
## O capítulo 1 é o jogável; as fases dos Orixás (já prontas) ficam em CHAPTER3_PHASES, jogáveis com --chapter=3.
## Cada fala é [quem, texto, expressão opcional]; quem = "narrador" (o Oráculo), "zeus" ou o id de um deus/herói.
##
## O NARRADOR É O ORÁCULO: uma figura encapuzada que guarda o Templo do Oráculo, acima das nuvens, num lugar que não
## pertence a nenhum panteão. Pelo poço de água parada do templo ele observa todos os mundos e zela pelo equilíbrio entre
## eles. Quando uma fenda se abriu entre os universos (o Olimpo e as terras do Brasil), o poço mostrou tudo, e o Oráculo
## começou a narrar. Ele não deixa o templo e sabe mais do que diz (a quem a sombra obedece): gancho para os próximos capítulos.

## Capítulo 1 · Terra Brasilis. "gift" = presente ao libertar o deus (run_state.gd).
const CHAPTER1_PHASES := [
	{"name": "Mata dos Ecos", "god": "curupira", "boss": "jarl", "torch": "#ff8a3d", "gift": "hp"},
	{"name": "Rio Encantado", "god": "iara", "boss": "volva", "torch": "#5ff0d8", "gift": "special"},
	{"name": "Clareira da Lua", "god": "jaci", "boss": "hati", "torch": "#d8d0ff", "gift": "bolt"},
	{"name": "Morada do Trovão", "god": "tupa", "boss": "thrym", "torch": "#ffe36b", "gift": ""},
]
## Capítulo 3 · Terra dos Orixás (as primeiras fases feitas; a última abre o caminho do Olimpo).
const CHAPTER3_PHASES := [
	{"name": "Labirinto de Pedra", "god": "xango", "boss": "jarl", "torch": "#ff9a4a", "gift": "bolt"},
	{"name": "Forja de Ferro", "god": "ogum", "boss": "volva", "torch": "#ff6a2a", "gift": "hp"},
	{"name": "Planície dos Ventos", "god": "iansa", "boss": "hati", "torch": "#8fd8ff", "gift": "special"},
	{"name": "Templo da Paz", "god": "oxala", "boss": "thrym", "torch": "#fff1c8", "gift": ""},
]
## Capítulo em jogo: --chapter=3 joga as fases dos Orixás (teste); o normal é o capítulo 1.
static var CURRENT_CHAPTER: int = 3 if "--chapter=3" in OS.get_cmdline_user_args() else 1
static var PHASES: Array = CHAPTER3_PHASES if CURRENT_CHAPTER == 3 else CHAPTER1_PHASES
static var HERO_ORDER: Array = ["zeus", "xango", "ogum", "iansa", "oxala"] if CURRENT_CHAPTER == 3 \
	else ["zeus", "curupira", "iara", "jaci", "tupa"]

## CHEFES (scripts/boss.gd): um por fase, cada vez mais difícil. "second" = a forma com que ele volta (scripts/boss_reborn.gd). "tip" aparece quando os golpes batem na couraça.
const BOSSES := {
	"jarl": {"name": "Jarl Draugr", "title": "O senhor dos mortos do gelo", "hp": 320, "damage": 18, "contact": 9,
		"half": Vector2(0.8, 1.5), "fps": 6.0, "color": "#b89cff",
		"second": {"name": "Jarl, o Rei Sob a Névoa", "title": "Nem a morte o quis", "hp": 280, "damage": 21, "color": "#c06bff",
			"tip": "Agora são três espadadas: apare (F) as três! Se ele afundar na névoa, vire-se: ele surge nas suas costas."},
		"tip": "A couraça de sombra protege o Jarl! Apare (F) a espada, pule a onda do salto ou devolva o orbe."},
	"volva": {"name": "Völva do Gelo", "title": "A vidente que congelou o rio", "hp": 460, "damage": 18, "contact": 10,
		"half": Vector2(0.6, 1.45), "fps": 6.0, "color": "#7fe8ff",
		"second": {"name": "Völva, Raiz do Inverno", "title": "Três rostos, uma só verdade", "hp": 380, "damage": 21, "color": "#58d0ff",
			"tip": "Só a verdadeira ilumina o chão: devolva o orbe dela. Na cortina de gelo, corra para a brecha; depois ela fica exausta."},
		"tip": "Devolva o orbe (F ou J) para derrubar a Völva, ou sobreviva à chuva de gelo: depois dela, ela fica exausta."},
	"hati": {"name": "Hati", "title": "O lobo que caça a lua", "hp": 600, "damage": 22, "contact": 12,
		"half": Vector2(1.45, 1.05), "fps": 11.0, "color": "#cfd8ff",
		"second": {"name": "Hati, o que Engoliu a Lua", "title": "A noite tem dentes", "hp": 480, "damage": 25, "color": "#9fc4ff",
			"tip": "Saia de onde ele vai cair e pule as ondas: se errar os saltos, Hati fica tonto. As investidas agora são três."},
		"tip": "Pule ou atravesse a investida com o dash: Hati bate na parede e fica tonto. Aparar (F) a mordida também funciona."},
	"thrym": {"name": "Thrym", "title": "O gigante que roubou o trovão", "hp": 800, "damage": 26, "contact": 14,
		"half": Vector2(1.2, 2.0), "fps": 5.0, "color": "#ffe36b",
		"second": {"name": "Thrym, Coroa de Trovões", "title": "O trovão agora mora nele", "hp": 640, "damage": 29, "color": "#ffc93c",
			"tip": "Pule o martelo ou apare (F) no instante certo: ele volta contra Thrym. A pancada agora é dupla."},
		"tip": "Pule as ondas da pancada: o martelo fica preso no chão. Ou apare (F) o golpe; furioso, ele dá dois seguidos."},
}
## Vilões comuns ficam mais fortes a cada fase (1..4): vida, dano e ondas dos portais.
const FOE_HP := [1.0, 1.15, 1.3, 1.5]
const FOE_DAMAGE := [1.0, 1.1, 1.25, 1.4]
const PORTAL_WAVES := [3, 3, 4, 4]
## Quantos fossos têm um tentáculo escondido em cada fase (scripts/tentacle.gd).
const TENTACLES := [1, 2, 2, 3]

## FASE 0 · treino na Encruzilhada da Chegada (sem deus preso). Placas 1..8: [texto da placa, fala do Oráculo].
const TUTORIAL_PHASE := {"name": "Treino na Encruzilhada", "god": "", "torch": "#ffb86b"}
const TUTORIAL_SIGNS := {
	"1": ["A / D  ou  ← / →   andar", "Daqui do templo eu guio seus passos, Zeus. Primeiro, ande: A e D, ou as setas."],
	"2": ["Espaço   pular  ·  segure para ir mais alto", "Um degrau. Aperte Espaço para pular; segure o botão para pular mais alto."],
	"3": ["Pule antes da borda", "Buracos levam ao abismo. Pule antes da borda. Nos labirintos, cair custa uma das suas três vidas."],
	"4": ["L ou Shift   dash  (funciona no ar)", "Este é largo demais para um pulo só. Pule e, no ar, aperte L: um avanço rápido. Durante o dash nada te atinge."],
	"5": ["J   atacar  ·  K   raio de longe", "Bonecos de treino. Aperte J três vezes seguidas: o terceiro golpe é o mais forte. De longe, K lança um raio: mais fraco que o golpe, mas seguro."],
	"6": ["Q   especial  (barra amarela)", "A barra amarela é o especial: enche quando você acerta e derrota vilões. Desta vez eu a enchi para você. Aperte Q! E cuidado: o Obsessor atira de longe."],
	"7": ["Destrua o portal  ·  R   beber do frasco", "Portais trazem vilões de outros mundos, em ondas. Destrua o portal para parar as ondas. Se você se ferir, aperte R para beber do frasco de néctar: são poucas doses, escolha bem a hora. Portais, urnas e fontes como aquela ali devolvem doses."],
	"m": ["W ou ↑   subir a escada  ·  S ou ↓   descer", "Uma rampa e uma escada. Chegue perto da escada e segure W ou a seta para cima. Nas passarelas de madeira dá para passar por baixo; para descer delas, segure S e aperte Espaço."],
	"n": ["J   quebrar a porta", "Porta trancada? Nenhuma é mais forte que você. Golpeie até ela ceder: quem estiver do outro lado leva o susto."],
	"q": ["E   pegar a arma  ·  depois J ou K para escolher o espaço", "Uma arma antiga, guardada numa redoma. Aperte E e escolha: J ou K. Você leva duas armas de cada vez, e a que sair fica na redoma."],
	"k": ["S ou ↓   abaixar  ·  abaixado + J   rasteira", "Segure S ou ↓ para abaixar: tiros e golpes altos passam por cima. Abaixado, J dá uma rasteira."],
	"9": ["F   aparar (parry): aperte quando o golpe chegar", "Este feiticeiro atira fogo. Aperte F no instante em que o tiro chegar: você apara e devolve o golpe! Aparar também atordoa quem ataca de perto."],
	"0": ["Relíquias liberam novos ataques  ·  B no mapa", "Um altar! Relíquias dos deuses estão espalhadas pelas fases. Cada uma libera um novo tipo de ataque. Você leva até três: troque no mapa, com B. Esta é a Queda do Martelo: pule, segure ↓ e ataque."],
	"h": ["Espaço no ar, perto do gancho: prender  ·  Espaço de novo: soltar", "Um abismo largo demais até para você. Pule e, perto do gancho, aperte Espaço de novo: um laço de luz te prende. Balance com A e D e solte com Espaço quando estiver indo para a frente."],
	"8": ["E   falar  ·  Esc   pausa", "Nos labirintos, um deus estará preso no fim. Derrote o Guardião e aperte E para falar com ele. Agora entre no anel de luz."],
}
## Volta da fase 3D (Raízes do Mundo), antes do agradecimento do Curupira.
const DEEP_WON := [
	{"who": "curupira", "bg": "freed", "face": "shout", "text": "Você voltou! Aquele braço te puxou para as Raízes do Mundo. Nem eu desço lá sozinho."},
	{"who": "zeus", "bg": "freed", "text": "Há uma floresta inteira debaixo desta. E alguma coisa enorme se mexendo no fundo dela."},
	{"who": "narrador", "bg": "scene_oracle", "text": "Aquilo que o puxou não veio de portal nenhum. Já estava lá embaixo, esperando."},
]
const DEEP_LOST := [
	{"who": "curupira", "bg": "freed", "text": "As raízes cuspiram você de volta! Sorte a sua: elas não gostam de estrangeiros."},
]
const TUTORIAL_END := [
	{"who": "narrador", "bg": "scene_oracle", "face": "happy", "text": "Muito bem. Você aprendeu tudo o que eu podia ensinar daqui do templo."},
	{"who": "narrador", "bg": "scene_oracle", "text": "Lembre-se: são três vidas. Se todas se forem, o poço escurece e você volta ao mapa. Os deuses libertados continuam livres."},
	{"who": "narrador", "bg": "freed", "text": "Agora siga pela estrada até a Mata dos Ecos. O Curupira espera."},
]

const NAMES := {
	"narrador": "Oráculo", "zeus": "Zeus", "xango": "Xangô", "ogum": "Ogum", "iansa": "Iansã", "oxala": "Oxalá",
	"tupa": "Tupã", "jaci": "Jaci", "iara": "Iara", "curupira": "Curupira",
}

## Retrato animado (4 quadros) de cada personagem nas telas de diálogo e seleção.
const PORTRAITS := {
	"zeus": "zeus_home_idle", "xango": "xango_home_idle", "ogum": "ogum_home_idle",
	"iansa": "god_iansa_idle", "oxala": "god_oxala_idle",
	"tupa": "god_tupa_idle", "jaci": "god_jaci_idle", "iara": "god_iara_idle", "curupira": "god_curupira_idle",
}

const GODS := {
	# ------------------------------------------------ Capítulo 1 · Terra Brasilis
	"curupira": {
		"title": "Guardião da mata, de pés virados",
		"cage": "curupira_pf_idle",
		"plea": [
			["curupira", "Ei, você aí! Olha os meus pés... não, não estou indo embora. Estou preso mesmo!", "shout"],
			["zeus", "Seus pés... estão virados para trás?"],
			["curupira", "É para confundir quem invade a mata. Mas estes vilões de gelo não deixam rastro nenhum. Me tira daqui!"],
		],
		"thanks": [
			["curupira", "Livre! A mata inteira vai saber que um estrangeiro de barba branca me ajudou.", "happy"],
			["curupira", "Esses invasores derrubam árvores e assustam os bichos. Eu vou junto com você."],
			["zeus", "Então mostre o caminho... se eu conseguir seguir os seus passos."],
			["narrador", "O poço me mostra o presente do Curupira: a força da mata dá a Zeus +20 de vida máxima. O Curupira agora também pode ser escolhido no mapa.", "happy"],
		],
		"gift": "+20 de vida máxima · Curupira jogável",
	},
	"iara": {
		"title": "Senhora dos rios e das águas",
		"cage": "iara_pf_idle",
		"plea": [
			["iara", "O rio parou de correr. A sombra prendeu as águas comigo."],
			["zeus", "Aguente firme! Estou indo até você."],
			["iara", "Cuidado com o meu canto, estrangeiro. Ele confunde quem não sabe ouvir."],
		],
		"thanks": [
			["iara", "Ouça... as águas voltaram a correr.", "happy"],
			["iara", "Os vilões chegam por portais que brilham como a lua quando se abre. Alguém está chamando eles para cá."],
			["zeus", "Então alguém quer este mundo e o meu em guerra."],
			["narrador", "As águas de Iara correm a favor: o especial carrega 50% mais rápido. Iara agora também pode ser escolhida no mapa.", "happy"],
		],
		"gift": "Especial 50% mais rápido · Iara jogável",
	},
	"jaci": {
		"title": "Deusa da lua, guardiã da noite",
		"cage": "jaci_pf_idle",
		"plea": [
			["jaci", "A lua está presa nesta jaula, e a noite ficou escura demais."],
			["jaci", "Sem a minha luz, as plantas não crescem e os bichos se perdem. Por favor, depressa."],
		],
		"thanks": [
			["jaci", "A noite voltou a brilhar. Obrigada, filho do céu de outro mundo.", "happy"],
			["jaci", "Meu irmão Guaraci, o sol, não conseguiu enfrentar a sombra sozinho. Ela foi direto para a morada de Tupã."],
			["zeus", "Tupã... o senhor do trovão daqui."],
			["narrador", "A luz de Jaci afia o raio de Zeus (K): recarrega duas vezes mais rápido e acerta mais forte. Jaci agora também pode ser escolhida no mapa.", "happy"],
		],
		"gift": "Raio afiado pelo luar: recarga 2x e mais forte · Jaci jogável",
	},
	"tupa": {
		"title": "Senhor do trovão, criador do céu",
		"cage": "tupa_pf_idle",
		"plea": [
			["tupa", "Um trovão que não é meu? Quem é você?", "shout"],
			["zeus", "Sou Zeus, senhor dos trovões do Olimpo."],
			["tupa", "Senhor dos trovões? Primeiro me tire daqui. Depois decidimos qual trovão é mais forte."],
		],
		"thanks": [
			["tupa", "Livre! O céu do Brasil volta a ter dono.", "happy"],
			["zeus", "E eu achando que era o único senhor dos trovões."],
			["tupa", "O céu é grande, Zeus. Cabe mais de um trovão nele... desde que lutem do mesmo lado."],
			["narrador", "Em todas as eras que vigiei este poço, nunca tinha visto isto: dois senhores do trovão lutando lado a lado.", "happy"],
			["narrador", "Mas a sombra fugiu por um novo portal... e do outro lado a água congela. Vejo neve, lobos e um machado de gelo."],
			["narrador", "E a quem a sombra obedece? Isso eu ainda não posso contar. Ainda não. Capítulo 2 em breve.", "shout"],
		],
		"gift": "Tupã jogável · Fim do Capítulo 1",
	},
	# ------------------------------------------------ Capítulo 3 · Terra dos Orixás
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
			["narrador", "A sombra recua para o último portal... e do outro lado brilha o Monte Olimpo. O caminho de casa está aberto."],
			["narrador", "E a quem a sombra obedece? Lá em cima, Zeus vai descobrir.", "shout"],
		],
		"gift": "Oxalá jogável · O caminho do Olimpo",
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
		"passive": "Paz Interior", "passive_desc": "O frasco de néctar cura 70% (em vez de 50%) e ele bebe mais rápido.",
		"unlock": "Liberte Oxalá no Templo da Paz",
	},
	# ------------------------------------------------ Capítulo 1 · Terra Brasilis
	# "passive_kit"/"special_kit": de qual herói vêm a mecânica do passivo e do especial (player.gd); "fx": cor dos efeitos.
	"curupira": {
		"name": "Curupira", "frames": "curupira_pf", "color": "#ff6a3d", "speed": 9.2, "damage": 0.9, "max_hp": 90,
		"special": "Corrida da Mata", "special_desc": "Dispara como fogo pela mata, atravessando os vilões.",
		"passive": "Pés Virados", "passive_desc": "Dois dashes no ar: ninguém acompanha os rastros dele.",
		"passive_kit": "iansa", "special_kit": "ogum", "fx": "#ff6a3d",
		"unlock": "Liberte o Curupira na Mata dos Ecos",
	},
	"iara": {
		"name": "Iara", "frames": "iara_pf", "color": "#4fe8d0", "speed": 8.0, "damage": 1.0, "max_hp": 100,
		"special": "Onda Encantada", "special_desc": "Uma onda avança e arrasta os vilões pelo caminho.",
		"passive": "Águas que Curam", "passive_desc": "O frasco de néctar cura 70% (em vez de 50%) e ela bebe mais rápido.",
		"passive_kit": "oxala", "special_kit": "iansa", "fx": "#4fe8d0",
		"unlock": "Liberte Iara no Rio Encantado",
	},
	"jaci": {
		"name": "Jaci", "frames": "jaci_pf", "color": "#d8d0ff", "speed": 8.4, "damage": 1.05, "max_hp": 95,
		"special": "Lua Cheia", "special_desc": "Uma lua de luz cura a heroína e fere os vilões ao redor.",
		"passive": "Manto do Luar", "passive_desc": "Leva 25% menos dano e quase não é empurrada pelos golpes.",
		"passive_kit": "ogum", "special_kit": "oxala", "fx": "#d8d0ff",
		"unlock": "Liberte Jaci na Clareira da Lua",
	},
	"tupa": {
		"name": "Tupã", "frames": "tupa_pf", "color": "#ffe36b", "speed": 7.0, "damage": 1.3, "max_hp": 120,
		"special": "Fúria de Tupã", "special_desc": "A borduna bate no chão: onda de trovão ao redor.",
		"passive": "Salto do Trovão", "passive_desc": "Pulo duplo: o segundo pulo solta um estrondo que fere quem está perto.",
		"passive_kit": "xango", "special_kit": "xango", "fx": "#ffe36b",
		"unlock": "Liberte Tupã na Morada do Trovão",
	},
}
## Capítulos da história. A placa (art_src/logo/chapter_sheet) não tem texto: o título é escrito pelo jogo por cima.
const CHAPTERS := [
	{"num": 1, "title": "Terra Brasilis", "land": "Terra de Tupã", "art": "chapter_1", "color": "#d8ffb0"},
	{"num": 2, "title": "O Inverno dos Nove Mundos", "land": "Terras Nórdicas", "art": "chapter_2", "color": "#c8f6ff"},
	{"num": 3, "title": "O Caminho do Olimpo", "land": "Terra dos Orixás", "art": "chapter_3", "color": "#ffd9a0"},
]

## Retratos de diálogo falando (gerados no ChatGPT, art_src/sprites): <id>_portrait_talk_01..03, _blink, _happy, _shout.
const TALK := {"narrador": "oracle_portrait", "zeus": "zeus_portrait", "xango": "xango_portrait", "ogum": "ogum_portrait", "iansa": "iansa_portrait", "oxala": "oxala_portrait",
	"tupa": "tupa_portrait", "jaci": "jaci_portrait", "iara": "iara_portrait", "curupira": "curupira_portrait"}

## Abertura do jogo, contada pelo Oráculo. "bg" troca a imagem de fundo; "face" é a expressão no fim da fala.
## Expressões do Oráculo: "happy" = visão (luz turquesa no capuz), "shout" = aviso (luz violeta).
const INTRO := [
	{"who": "narrador", "bg": "scene_oracle", "text": "Há eras eu guardo este templo, acima das nuvens, num lugar que não pertence a nenhum panteão."},
	{"who": "narrador", "bg": "scene_oracle", "text": "Sou o Oráculo. Pelas águas deste poço observo todos os mundos e zelo para que cada um siga em equilíbrio, no seu próprio curso."},
	{"who": "narrador", "bg": "scene_vision", "face": "happy", "text": "Mas esta noite a água do poço tremeu... e me mostrou uma fenda se abrindo entre os universos."},
	{"who": "narrador", "bg": "scene_portal", "text": "No Monte Olimpo, um portal se abriu. Zeus, certo de que nada poderia ameaçá-lo, atravessou."},
	{"who": "narrador", "bg": "scene_brasil", "text": "Do outro lado ficava uma terra antiga de matas, rios e trovões: o Brasil de Tupã. E o céu de lá já estava rachado."},
	{"who": "narrador", "bg": "scene_shadow", "face": "shout", "text": "Uma sombra atravessou junto com ele. Abriu portais para outros mundos, trouxe vilões de mitologias distantes e aprisionou os deuses daqui."},
	{"who": "zeus", "bg": "scene_shadow", "face": "shout", "text": "Draugrs, lobos de gelo, feiticeiras... nada disso pertence a esta terra."},
	{"who": "narrador", "bg": "scene_oracle", "text": "Não posso deixar o templo. Mas posso guiar... e você, que me escuta, pode conduzir os passos dele."},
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
	"oxe": {"name": "Machado do Trovão", "desc": "O 3º golpe do combo solta uma onda de trovão que atravessa os vilões.", "color": "#ff6a5a"},
	"brasa": {"name": "Brasa da Forja", "desc": "Seus golpes incendeiam: o vilão queima por 3 segundos.", "color": "#ff9a3c"},
	"lanca": {"name": "Lança Abre-Caminho", "desc": "Ataque durante o dash: estocada de lança que atravessa tudo.", "color": "#7fd6a0"},
	"semente": {"name": "Semente da Samaúma", "desc": "A cada 6 vilões derrotados, o frasco de néctar ganha uma dose.", "color": "#ff5a7a"},
	"leque": {"name": "Leque dos Ventos", "desc": "O dash vira um corte de vento: fere quem você atravessa.", "color": "#ffc07a"},
	"corrente": {"name": "Raio em Cadeia", "desc": "O raio (K) salta para mais 2 vilões próximos.", "color": "#7ff8f0"},
	"egide": {"name": "Égide", "desc": "Aparar (F) solta uma onda de choque que fere todos por perto.", "color": "#44e6de"},
}
## ---------------------------------------------------------------- LOJA DO ORÁCULO
## Energia divina: cai dos vilões, portais e vasos. Gaste na loja do mapa (tecla L).
## cost: preço de cada nível (o tamanho da lista é o nível máximo). "stock": item que se gasta (compra várias vezes).
const SHOP := {
	"nectar": {"name": "Néctar Farto", "desc": "+1 dose no frasco de néctar (R). O frasco volta cheio em cada tentativa.", "cost": [70, 130, 200], "color": "#f4b537"},
	"coracao": {"name": "Coração de Hera", "desc": "+15 de vida máxima para todos os heróis.", "cost": [80, 120, 170], "color": "#ff5a7a"},
	"forja": {"name": "Forja de Hefesto", "desc": "Armas afiadas: +10% de dano em todos os golpes.", "cost": [90, 140, 190], "color": "#ff9a3c"},
	"fio": {"name": "Fio das Moiras", "desc": "+1 vida (coração) em cada tentativa de fase.", "cost": [120, 200], "color": "#44e6de"},
	"atena": {"name": "Bênção de Atena", "desc": "O primeiro golpe que você leva em cada fase é anulado.", "cost": [150], "color": "#9fc4ff"},
	"centelha": {"name": "Centelha Guardada", "desc": "Cada fase começa com a barra de especial pela metade.", "cost": [120], "color": "#7ff8f0"},
	"bau": {"name": "Baú do Oráculo", "desc": "Uma relíquia ainda não encontrada, escolhida pelo destino.", "cost": [160], "stock": 99, "color": "#b89cff"},
	"sandalias": {"name": "Sandálias de Hermes", "desc": "+8% de velocidade de corrida.", "cost": [100, 160], "color": "#ffe36b"},
}
const SHOP_ORDER := ["nectar", "coracao", "forja", "fio", "atena", "centelha", "bau", "sandalias"]
const FLASK_BASE := 2            # doses do frasco sem nenhuma compra
## Paisagem vista depois das esquinas, por capítulo (art_src/fases).
const VISTAS := {1: "vista_brasil", 3: "vista_savana"}

## Relíquias de cada fase (0 = treino). Cada uma aparece num altar até ser encontrada.
const PHASE_RELICS := {0: ["martelo"], 1: ["oxe", "brasa"], 2: ["lanca", "semente"], 3: ["leque", "corrente"], 4: ["egide"]}

## ---------------------------------------------------------------- PONTOS
const SCORE := {"flyer": 60, "brute": 90, "wolf": 80, "caster": 90, "draugr": 100, "portal": 250, "tentacle": 120, "boss": 1500, "dummy": 10}
const SCORE_PARRY := 150
const SCORE_CLEAR := 2000
const SCORE_LIFE := 500
