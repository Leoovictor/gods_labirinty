#!/bin/bash
# Abertura do jogo: renderiza o templo (three.js, Lemo-Opuscar), monta a música e grava assets/intro.ogv pelo Godot.
# Uso: art_src/intro_anim/render.sh [tupa,jaci,iara,curupira]
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"; GAME="$(cd "$HERE/../.." && pwd)"
GODS="${1:-tupa,jaci,iara,curupira}"
# a trilha vem do comercial: art_src/intro_anim/music/score.wav (fora do git; copie de ~/comercial-labyrinth/music) ou SCORE=<arquivo>
~/lemo-opuscar/.venv/bin/python "$HERE/../intro_itens/make_itens.py"
for g in ${GODS//,/ }; do cp "$GAME"/assets/god_${g}_idle_0[1-4].png "$HERE/assets/"; done
mkdir -p "$HERE/out"; rm -rf "$HERE/out/frames"; mkdir -p "$HERE/out/frames"
(cd ~/lemo-opuscar && node core/render/video.mjs "$HERE" --fps 30 --size 1280x720 --q "gods=$GODS" --out "$HERE/out/intro.mp4")
ffmpeg -loglevel error -y -i "$HERE/out/intro.mp4" -q:v 2 "$HERE/out/frames/%04d.jpg"
# música: o começo da trilha do comercial (templo escuro) emendado no trecho dos fogos acendendo, sumindo no fim
ffmpeg -loglevel error -y -i "${SCORE:-$HERE/music/score.wav}" -filter_complex \
  "[0]atrim=0:6.4,asetpts=N/SR/TB[a];[0]atrim=38.0:46.4,asetpts=N/SR/TB[b];[a][b]acrossfade=d=0.8,afade=t=in:d=0.6,afade=t=out:st=11.4:d=3.0,atrim=0:14.4" \
  -ar 44100 -ac 2 "$HERE/out/intro.wav"
N=$(ls "$HERE/out/frames" | wc -l | tr -d ' ')
cd "$GAME" && godot --path . --resolution 1280x720 --fixed-fps 30 --write-movie assets/intro.ogv --quit-after $((N + 2)) \
  res://tools/encode_intro.tscn -- --frames="$HERE/out/frames"
ls -la "$GAME/assets/intro.ogv"
