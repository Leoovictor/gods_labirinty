// Diorama 1 · o templo do Oráculo: corredor de pedra, braseiro central, quatro altares dos Orixás
import * as THREE from 'three';
import { PX, ramp, h2, fbm, texOf, cobbles, rock, billboard, glow, blob } from './px.js';
import { mat, mesh, box, fire } from './kit.js';
import { particles, flick } from './fx.js';
import { T } from './story.js';

const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
const seg = (t, a, b) => clamp((t - a) / (b - a));
const ss = x => { x = clamp(x); return x * x * (3 - 2 * x); };
const lerp = (a, b, k) => a + (b - a) * k;
const V3 = (x, y, z) => new THREE.Vector3(x, y, z);

export const SPX = 1 / 24;   // pixel dos sprites de personagem → metros
// Sprite do jogo como placa iluminada; troca de quadro mexendo só no mapa
export function sprite(A, first, spx = SPX, o = {}) {
  const t = A[first], w = t.image.width * spx, h = t.image.height * spx;
  const m = billboard(t, w, h, { shadow: o.shadow ?? true, ...o });
  m.userData.set = n => { const tx = A[n]; if (m.material.map !== tx) { m.material.map = tx; m.customDepthMaterial.map = tx; m.customDistanceMaterial.map = tx; m.material.needsUpdate = m.customDepthMaterial.needsUpdate = m.customDistanceMaterial.needsUpdate = true; } };
  return m;
}
export function face(m, cam) { const p = new THREE.Vector3(); m.updateWorldMatrix(true, false); m.getWorldPosition(p); m.rotation.y = Math.atan2(cam.position.x - p.x, cam.position.z - p.z); }

// Deuses nos altares: os do capítulo do jogo (?gods=tupa,jaci,iara,curupira); sem parâmetro, os Orixás do comercial.
const COLS = { xango: '#ff6a2a', ogum: '#4fd6a0', iansa: '#e070ff', oxala: '#bcc8ff',
               tupa: '#ffe36b', jaci: '#c8b8ff', iara: '#3fe0d0', curupira: '#ff6a3d' };
export const GOD_IDS = (new URLSearchParams(location.search).get('gods') || 'xango,ogum,iansa,oxala').split(',');
const SPOTS = [[-1.7, -1.0], [1.7, -1.0], [-2.75, -4.2], [2.75, -4.2]];
const GODS = GOD_IDS.map((k, i) => ({ k, col: COLS[k] || '#ffffff', x: SPOTS[i][0], z: SPOTS[i][1] }));

// Objeto sagrado em cubinhos (itens.json): gira devagar sobre o altar
function relic(d, height) {
  const g = new THREE.BufferGeometry(), c = new THREE.Color(), col = new Float32Array(d.col.length);
  for (let i = 0; i < d.col.length; i += 3) { c.setRGB(d.col[i] / 255, d.col[i + 1] / 255, d.col[i + 2] / 255, THREE.SRGBColorSpace); col[i] = c.r; col[i + 1] = c.g; col[i + 2] = c.b; }
  g.setAttribute('position', new THREE.Float32BufferAttribute(d.pos, 3)); g.setAttribute('color', new THREE.BufferAttribute(col, 3)); g.setIndex(d.idx);
  g.scale(height / d.h, height / d.h, height / d.h); g.computeVertexNormals();
  const m = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: .55, metalness: .05 });
  m.userData.k = { value: 0 };                      // luz própria nas cores do objeto quando o fogo acende
  m.onBeforeCompile = s => { s.uniforms.uK = m.userData.k; s.fragmentShader = 'uniform float uK;\n' + s.fragmentShader.replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\n totalEmissiveRadiance += vColor.rgb * uK;'); };
  const o = new THREE.Mesh(g, m); o.castShadow = o.receiveShadow = true; return o;
}

export function buildTemple(A) {
  const scene = new THREE.Scene();
  scene.background = new THREE.Color('#05060f'); scene.fog = new THREE.Fog('#070a1a', 14, 34);

  // —— materiais em pixel ——
  const floorM = mat(cobbles(144, 144, { seed: 21, cell: 8, cols: ['#0b0c1c', '#191d3a', '#262c52', '#353d6a', '#4a5584'] }));
  const wallM = mat(rock(96, 96, { seed: 9, cols: ['#090a16', '#141832', '#1f2546', '#2d355e', '#3e4876', '#515d8c'] }));
  const bronzeM = new THREE.MeshStandardMaterial({ color: '#8a5a2c', roughness: .45, metalness: .6 });
  const goldM = new THREE.MeshStandardMaterial({ color: '#e0a23a', roughness: .35, metalness: .8, emissive: '#3a2206', emissiveIntensity: .4 });

  // chão, degraus, paredes laterais, fundo com o grande portão do labirinto
  const floor = mesh(new THREE.BoxGeometry(14, .4, 26).translate(0, -.2, -3), floorM); scene.add(floor);
  for (let i = 0; i < 3; i++) { const st = box(14 - i * 2.4, .25, 2.2, wallM); st.position.set(0, i * .25, -9.2 - i * 1.0); scene.add(st); }
  for (const s of [-1, 1]) {
    const wl = box(1.2, 7, 26, wallM); wl.position.set(s * 6.6, 0, -3); scene.add(wl);
    for (let z = 3; z >= -8; z -= 3.6) {   // colunas com capitel dourado
      const c = mesh(new THREE.CylinderGeometry(.42, .5, 5.2, 10).translate(0, 2.6, 0), wallM); c.position.set(s * 4.6, 0, z); scene.add(c);
      const cap = box(1.2, .3, 1.2, wallM); cap.position.set(s * 4.6, 5.2, z); scene.add(cap);
      const ring = new THREE.Mesh(new THREE.TorusGeometry(.48, .06, 6, 16), goldM); ring.rotation.x = Math.PI / 2; ring.position.set(s * 4.6, 4.6, z); scene.add(ring);
    }
  }
  const back = box(14, 9, 1, wallM); back.position.set(0, 0, -12.6); scene.add(back);
  // portão do labirinto ao fundo: arco + espiral de glifos turquesa
  const P = new PX(64, 80), E = new PX(64, 80), R = ramp(['#06070f', '#0d1024', '#17203e']), G = ramp(['#0c3038', '#17636a', '#2f9c9a']);
  P.fill((x, y) => { const dx = (x - 32) / 26, dy = (y - 44) / 34; const inArch = y > 18 ? Math.abs(dx) < 1 : dx * dx + ((y - 18) / 16) ** 2 < 1; if (!inArch) return null; const r = Math.hypot(x - 32, y - 46), a = Math.atan2(y - 46, x - 32); const lab = (Math.floor(r / 5) % 2 === 0) && Math.abs(Math.sin(a * 2 + r * .25)) > .55 && r < 24; if (lab) { const c = G(.5 + (h2(x, y, 4) - .5) * .4, x, y); E.set(x, y, c); return c; } return R(.4 + fbm(x * .2, y * .2, 3) * .4, x, y); });
  const gateTex = texOf(P.done()), gateEm = texOf(E.done());
  const gateM = new THREE.MeshStandardMaterial({ map: gateTex, emissiveMap: gateEm, emissive: '#ffffff', emissiveIntensity: .35, transparent: true, alphaTest: .5 });
  const gate = new THREE.Mesh(new THREE.PlaneGeometry(5.6, 7).translate(0, 3.5, 0), gateM); gate.position.set(0, .75, -12.05); scene.add(gate);
  const gateL = new THREE.PointLight('#44e6de', 1.5, 9, 2); gateL.position.set(0, 3.2, -10.8); scene.add(gateL);

  // —— braseiro central do Oráculo ——
  const braz = new THREE.Group(); braz.position.set(.55, 0, 2.2); scene.add(braz);
  braz.add(mesh(new THREE.CylinderGeometry(.18, .32, .9, 8).translate(0, .45, 0), bronzeM));
  braz.add(mesh(new THREE.CylinderGeometry(.62, .3, .34, 12).translate(0, 1.05, 0), bronzeM));
  const bowlRim = new THREE.Mesh(new THREE.TorusGeometry(.6, .05, 6, 20), goldM); bowlRim.rotation.x = Math.PI / 2; bowlRim.position.y = 1.22; braz.add(bowlRim);
  const bFire = fire(.95, { i: 2.4, seed: 2 }); bFire.position.y = 1.12; braz.add(bFire);
  const bGlow = glow('#ff9a3a', 1.8, .55); bGlow.position.y = 1.7; braz.add(bGlow);
  const bLight = new THREE.PointLight('#ff9a48', 22, 16, 1.7); bLight.position.set(0, 1.9, 0); bLight.castShadow = true; bLight.shadow.mapSize.set(1024, 1024); bLight.shadow.bias = -.004; braz.add(bLight);

  // —— o Oráculo ——
  const oracle = sprite(A, 'oracle_0'); oracle.position.set(-.95, 0, 1.55); scene.add(oracle);
  const oLight = new THREE.PointLight('#ffb070', 5, 4.5, 1.6); oLight.position.set(-.5, 2.3, 3.6); scene.add(oLight);   // o vigia lê bem em todos os planos
  const oBlob = blob(.45, .55); oBlob.position.set(-.95, .01, 1.55); scene.add(oBlob);

  // —— quatro altares com os Orixás (presos na sombra até o fogo acender) ——
  const altars = GODS.map((g, i) => {
    const grp = new THREE.Group(); grp.position.set(g.x, 0, g.z); scene.add(grp);
    grp.add(box(1.5, .5, 1.5, wallM)); const top = box(1.2, .2, 1.2, wallM); top.position.y = .5; grp.add(top);
    const rim = box(1.26, .06, 1.26, goldM, { cast: false }); rim.position.y = .7; grp.add(rim);
    const pyreX = g.x < 0 ? .78 : -.78;   // pira de bronze do lado de dentro do corredor
    const pole = mesh(new THREE.CylinderGeometry(.07, .1, 1.6, 6).translate(0, .8, 0), bronzeM); pole.position.set(pyreX, .7, .55); grp.add(pole);
    const bowl = mesh(new THREE.CylinderGeometry(.3, .14, .2, 10).translate(0, 2.3, 0), bronzeM); bowl.position.set(pyreX, 0, .55); grp.add(bowl);
    const f = fire(.8, { i: 2.4, seed: 3 + i }); f.position.set(pyreX, 2.38, .55); grp.add(f);
    const gl = glow(g.col, 1.6, .5); gl.position.set(pyreX, 2.8, .55); grp.add(gl);
    const L = new THREE.PointLight(g.col, 0, 11, 1.6); L.position.set(pyreX, 2.9, .9); L.castShadow = true; L.shadow.mapSize.set(512, 512); L.shadow.bias = -.004; grp.add(L);
    const item = A.itens[g.k], god = item ? relic(item, 1.45) : sprite(A, `god_${g.k}_idle_01`, 1 / 40); god.position.set(0, .7, 0); grp.add(god);
    return { ...g, grp, f, gl, L, god, item, pyreX };
  });

  // —— ar do templo: brasas que sobem do braseiro e poeira suspensa; fumaça de sombra em volta dos deuses presos ——
  const embers = particles(70, (i, t, o) => { const s = h2(i, 1, 7), life = 2.6 + s * 2, u = ((t * .6 + s * 9) % life) / life; o.x = .55 + Math.sin(i * 3.1 + t * 1.3) * .35 * u; o.y = 1.4 + u * 4.2; o.z = 2.2 + Math.cos(i * 2.3 + t) * .3 * u; o.a = Math.sin(u * Math.PI) * (.7 + .3 * Math.sin(t * 9 + i)); o.s = .035; o.r = 1; o.g = .55 + .3 * s; o.b = .2; }); scene.add(embers);
  const dust = particles(160, (i, t, o) => { const a = h2(i, 2, 3), b = h2(i, 3, 3), c = h2(i, 4, 3); o.x = -5 + a * 10 + Math.sin(t * .2 + i) * .2; o.y = .3 + b * 5.5 + Math.sin(t * .3 + i * 2) * .15; o.z = -10 + c * 14; o.a = .22 + .15 * Math.sin(t + i); o.s = .022; o.r = .75; o.g = .8; o.b = 1; }); scene.add(dust);
  let lit = [0, 0, 0, 0];
  const shade = particles(120, (i, t, o) => { const g = altars[i % 4], s = h2(i, 5, 2), u = (t * .35 + s * 7) % 1; o.x = g.x + Math.sin(i * 1.7 + t * .8) * .8 * (1 - u * .4); o.y = .8 + u * 2.6; o.z = g.z + Math.cos(i * 2.1 + t * .7) * .5; o.a = Math.sin(u * Math.PI) * .55 * (1 - lit[i % 4]); o.s = .09; o.r = .38; o.g = .2; o.b = .62; }, { blend: THREE.NormalBlending, soft: 1 }); scene.add(shade);
  // faíscas quando cada fogo acende
  const burst = particles(4 * 40, (i, t, o) => { const k = Math.floor(i / 40), g = altars[k], dt = t - T.fires[k]; if (dt < 0 || dt > 1.6) { o.a = 0; return; } const a = h2(i, 6, 1) * 6.283, v = 1.2 + h2(i, 7, 1) * 2.4, up = 1.5 + h2(i, 8, 1) * 2.5; o.x = g.x + g.pyreX + Math.cos(a) * v * dt; o.z = g.z + .55 + Math.sin(a) * v * dt * .6; o.y = 2.4 + up * dt - 2.2 * dt * dt; const c = new THREE.Color(g.col); o.r = c.r; o.g = c.g; o.b = c.b; o.a = (1 - dt / 1.6); o.s = .05; }); scene.add(burst);

  const amb = new THREE.HemisphereLight('#3a4a8a', '#0a0612', .5); scene.add(amb);
  const fill = new THREE.DirectionalLight('#8aa0ff', .25); fill.position.set(2, 6, 10); scene.add(fill);   // preenchimento frontal frio

  const look = new THREE.Vector3();
  function update(t, shot, cam, post, renderer) {
    // —— estado das luzes: quantos fogos dos deuses já acenderam ——
    lit = T.fires.map(f => ss(seg(t, f, f + .35)));
    const endK = shot.id === 'end' ? 1 : 0;
    altars.forEach((g, i) => {
      const k = shot.id === 'gods' ? lit[i] : endK;
      lit[i] = k;
      g.f.userData.update(t, cam, k * (1 + .25 * Math.max(0, 1 - (t - T.fires[i]) * 2) * (shot.id === 'gods' ? 1 : 0)));
      g.gl.material.opacity = k; g.gl.visible = k > .01;
      g.L.intensity = k * 14 * flick(t, i * 1.7);
      if (g.item) {        // apagado: pousado no altar, na penumbra; aceso: sobe e balança (nunca fica de lado)
        g.god.material.color.setScalar(lerp(.35, .42, k)); g.god.material.userData.k.value = lerp(.015, .3, k);
        g.god.position.y = .78 + k * (.34 + Math.sin(t * 1.7 + i) * .06);
        g.god.rotation.y = (g.x < 0 ? .35 : -.35) + Math.sin(shot.id === 'gods' || shot.id === 'end' ? Math.max(0, t - T.fires[i]) * 1.5 : 0) * .8 * (g.x < 0 ? -1 : 1);
        return;
      }
      g.god.material.color.setScalar(lerp(.16, (g.k === 'oxala' || g.k === 'jaci') ? .78 : 1, k));
      g.god.userData.set(`god_${g.k}_idle_0${1 + Math.floor(t * 4 + i) % 4}`);
      face(g.god, cam);
    });
    const swell = 1;
    bFire.userData.update(t, cam, swell); bLight.intensity = 22 * flick(t) * swell * (shot.id === 'end' ? .8 : 1);
    bGlow.scale.setScalar(1.8 * swell);
    embers.userData.update(t); dust.userData.update(t); shade.userData.update(t); burst.userData.update(t);

    // Oráculo: parado → mão sobre o fogo (visão) → braços erguidos no final
    let f = 'oracle_' + (Math.floor(t * 1.6) % 2);
    if (shot.id === 'oracle' && t > shot.a + 1.5) f = 'oracle_4';     // estende a mão sobre o fogo
    if (shot.id === 'gods') f = 'oracle_2';                          // ajoelhado diante dos deuses
    if (shot.id === 'end') f = t > shot.a + .6 ? 'oracle_3' : 'oracle_2';  // levanta os braços
    oracle.userData.set(f); oracle.scale.x = 1; face(oracle, cam);

    // —— câmera ——
    if (shot.id === 'wide') {         // geral muito alto, push lento
      const k = ss(seg(t, shot.a, shot.b));
      cam.position.set(lerp(-1.2, -.6, k), lerp(19.5, 15.5, k), lerp(19, 14.6, k)); look.set(0, 0, lerp(-2.6, -1.8, k));
      post.dof.focus = cam.position.distanceTo(V3(0, 1, 2.2)); post.dof.aper = 120;
    } else if (shot.id === 'oracle') { // 3/4 médio-alto, quase parado
      const k = seg(t, shot.a, shot.b);
      cam.position.set(lerp(-.2, .2, k), lerp(3.0, 2.8, k), lerp(8.4, 7.8, k)); look.set(-.3, 1.0, 1.8);
      post.dof.focus = cam.position.distanceTo(V3(-.6, 1, 1.8)); post.dof.aper = 220;
    } else if (shot.id === 'gods') {   // puxada ascendente pelo corredor
      const k = ss(seg(t, shot.a, shot.b));
      cam.position.set(Math.sin(k * 1.2) * .5, lerp(5.0, 8.6, k), lerp(11.4, 13.6, k)); look.set(0, lerp(1.3, .7, k), lerp(-1.6, -1.6, k));
      post.dof.focus = cam.position.distanceTo(V3(0, 1.5, lerp(-1.8, -2.8, k))); post.dof.aper = lerp(150, 80, k);
    } else {                           // final: o plano 1 de novo, agora aceso
      const k = ss(seg(t, shot.a, shot.b));
      cam.position.set(lerp(-.3, 0, k), lerp(7.4, 9.6, k), lerp(12.4, 14.4, k)); look.set(0, .6, lerp(-1.2, -1.4, k));
      post.dof.focus = cam.position.distanceTo(V3(0, 1, .6)); post.dof.aper = 60;
    }
    cam.lookAt(look); post.dof.maxCoc = 20;
    // luz geral: o templo fica mais claro conforme os deuses voltam
    const warmth = shot.id === 'end' ? 1 : shot.id === 'gods' ? (lit[0] + lit[1] + lit[2] + lit[3]) / 4 : 0;
    amb.intensity = .5 + warmth * .3; gateL.intensity = 1.5 + warmth * 2; gateM.emissiveIntensity = .35 + warmth * .35;
    post.vig.uniforms.warm.value = .12 + warmth * .08;
    post.bloom.strength = .6 + warmth * .15;
    // flash do céu se partindo no fim do plano 2
  }
  return { scene, update };
}
