// Abertura do jogo (16:9): o templo do Oráculo visto do alto → o vigia no braseiro → os fogos acendem e os objetos dos quatro deuses despertam → preto.
// Feita a partir do comercial (comercial-labyrinth); renderizada por render.sh e tocada por scripts/intro.gd.
export const DUR = 14.4;
export const SHOTS = [
  { id: 'wide',   a: 0.0, b: 2.6, set: 'temple' },   // templo escuro, só o braseiro do Oráculo
  { id: 'oracle', a: 2.6, b: 6.0, set: 'temple' },   // o vigia de perto: observa o fogo e estende a mão
  { id: 'gods', a: 6.0,  b: 10.8, set: 'temple' },   // os quatro fogos acendem
  { id: 'end',  a: 10.8, b: 14.4, set: 'temple' },   // templo aceso, a câmera sobe e escurece
];
export const T = { fires: [6.0, 7.2, 8.4, 9.6], out: 13.2 };
export const shotAt = t => SHOTS.find(s => t >= s.a && t < s.b) || SHOTS[SHOTS.length - 1];
