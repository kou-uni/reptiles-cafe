#!/bin/zsh
# Grok の動画（緑の背景）から背景を抜いて、透明つきの動画（HEVC＋アルファ .mov）にする。
#   tools/key-actor.sh <Grokの動画.mp4> <名前> [--loop]
#   例: tools/key-actor.sh torobi-idle.mp4 actor-bearded-idle --loop
# - 緑 #00FF00 を抜き、縁に残る緑みを消す（despill）。キャラに緑を使わない約束（grok-pack-5）が前提
# - --loop：往復（前に進んで、逆に戻る）で継ぎ目の無いループにする。待機（idle）・寝る・寒い・暑い用
# - 書く先：Resources/Video/<名前>.mov と、最初の1コマ Resources/Video/<名前>.png（動画が無い間の止め絵）
# - iPhone は HEVC のアルファをそのまま重ねて再生できる（iOS 13 以降）
set -e
cd "$(dirname "$0")/.."
src=$1; name=$2; loop=$3
[[ -f $src && -n $name ]] || { sed -n '2,8p' "$0"; exit 1; }
out=Resources/Video/$name.mov
key="crop=iw:ih-4:0:2,chromakey=0x00FF00:0.22:0.08,despill=type=green:mix=0.6:expand=0.1,format=bgra"
if [[ $loop == --loop ]]; then
  vf="[0:v]$key,split[a][b];[b]reverse[r];[a][r]concat=n=2:v=1:a=0,format=bgra[v]"
else
  vf="[0:v]$key[v]"
fi
ffmpeg -v error -y -i "$src" -filter_complex "$vf" -map "[v]" -an \
  -c:v hevc_videotoolbox -alpha_quality 0.85 -q:v 62 -tag:v hvc1 -pix_fmt bgra "$out"
ffmpeg -v error -y -i "$out" -frames:v 1 -vf format=rgba "Resources/Video/$name.png"
# 確かめる：アルファが入っているか、長さ
ffprobe -v error -select_streams v:0 -show_entries stream=codec_tag_string,width,height:stream_side_data= \
  -show_entries format=duration -of default=nw=1 "$out" | tr '\n' ' '
ffprobe -v error -show_entries stream_tags=alpha_mode -of default=nw=1 "$out" | tr '\n' ' '
echo "→ $out"
