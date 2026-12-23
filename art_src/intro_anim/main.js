// Abertura do jogo: o templo do Oráculo em 3D (three.js), 1920×1080, sem textos por cima
import * as THREE from 'three';
import { makePost } from './post_ts.js';
import { DUR, shotAt, T } from './story.js';
import { loadAll } from './assets.js';
import { buildTemple } from './temple.js';

const W = 1920, H = 1080;
const Q = new URLSearchParams(location.search), SS = +(Q.get('ss') ?? 2);
const renderer = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
renderer.setPixelRatio(1); renderer.setSize(W, H);
renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.15;
renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
document.getElementById('stage').appendChild(renderer.domElement);
const camera = new THREE.PerspectiveCamera(30, W / H, .3, 2000);   // deitado: campo vertical menor que o do comercial

const A = await loadAll();
const temple = buildTemple(A);
const post = makePost(renderer, temple.scene, camera, W, H, { ssaa: SS });
const V = post.vig.uniforms;
const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));

window.DUR = DUR;
window.render = async t => {
  const shot = shotAt(t);
  post.dof.scene = temple.scene; if (post.dof.ao) post.dof.ao.scene = temple.scene;
  V.amt.value = .62; V.warm.value = .1; V.contrast.value = .22; V.sat.value = 1.08;
  post.bloom.strength = .6; post.bloom.radius = .75; post.bloom.threshold = .85; renderer.toneMappingExposure = 1.15;
  temple.update(t, shot, camera, post, renderer); camera.updateMatrixWorld();
  temple.update(t, shot, camera, post, renderer);
  // entra do preto e volta ao preto no fim (a tela inicial do jogo aparece em seguida)
  V.fade.value = clamp(t / 1.2) * (1 - clamp((t - T.out) / (DUR - T.out)));
  post.dof.tiltAmt = shot.id === 'end' || shot.id === 'gods' ? 5 : 15; post.dof.tiltC = .5; post.dof.tiltW = .1; post.dof.tiltF = .3; post.dof.maxCoc = Math.max(post.dof.maxCoc, 22);
  post.composer.render();
};
window.READY = true;
