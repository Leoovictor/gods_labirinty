// Carrega os sprites do próprio jogo (pixel art, filtro "nearest") antes de READY
import * as THREE from 'three';
const BASE = new URL('./assets/', import.meta.url).href;
const loader = new THREE.TextureLoader();
function tex(name) {
  return new Promise((ok, bad) => loader.load(BASE + name + '.png', t => {
    t.magFilter = THREE.NearestFilter; t.minFilter = THREE.NearestFilter; t.generateMipmaps = false; t.colorSpace = THREE.SRGBColorSpace; ok(t);
  }, undefined, () => bad(new Error('faltou o sprite ' + name))));
}
export async function loadAll() {
  const A = {}, want = [];
  for (let i = 0; i < 8; i++) want.push(['oracle_' + i]);
  for (let i = 1; i <= 8; i++) want.push(['portal_idle_0' + i]);
  for (const k of ['idle', 'walk', 'run', 'jump']) for (let i = 1; i <= 4; i++) want.push([`zeus_pf_${k}_0${i}`]);
  for (const g of (new URLSearchParams(location.search).get('gods') || 'xango,ogum,iansa,oxala').split(',')) for (let i = 1; i <= 4; i++) want.push([`god_${g}_idle_0${i}`]);
  await Promise.all(want.map(async ([n]) => { A[n] = await tex(n); }));
  return A;
}
