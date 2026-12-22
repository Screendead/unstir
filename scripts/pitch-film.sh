#!/bin/bash
# Copyright © 2026 Jack Lusher. All rights reserved.
# Usage: scripts/pitch-film.sh [--join]   Films the Apple Arcade pitch film's takes and joins them into
# shots/film/pitch-film.mp4: 1920 x 1080, the tank beside a line of words, over the game's own whirlpool bed. --join
# only joins takes already filmed. Takes the simulator scripts/film.sh takes (UNSTIR_SIM). The words need Pillow.
set -euo pipefail
cd "$(dirname "$0")/.."
export FILM_CONFIG=Release FILM_FULL=1
if [[ "${1:-}" != --join ]]; then
  for take in 'editors-[wmlep]' 'clean-plughole-05$' 'maelstrom-30-solve$' 'charybdis-01$' 'frost-thaw$'; do scripts/film.sh "$take"; done
  PROBES=YES scripts/film.sh 'rings-tour$'
fi

# take | seconds in from its strike | seconds of it kept, to just past the solve | how many times faster | tank, disc (the
# glass alone, for a level on paper) or screen | heading | line
segments=(
  "clean-plughole-05|0.6|11.9|1|tank|A picture, stirred.|Turn the rods back in the right order and it snaps clean."
  "editors-whirlpool-03|3.9|8.8|1|tank|The clue is the picture.|Where two rings cross, the newer stir runs unbroken over the older."
  "editors-maelstrom-01|3.2|10.4|1|tank|Knobs seize.|Turn the whole tank to reach the seam."
  "charybdis-01|2.4|11.8|1|tank|Knobs lock.|One turns only while its key points at the notch."
  "maelstrom-30-solve|2.4|104|12|tank|It goes deep.|36 moves, at twelve times the speed."
  "editors-lens-03|0.6|9.6|1|tank|Pack one: Lens|Some rods zoom instead of turning."
  "editors-escapement-02|0.4|9|1|disc|Pack two: Escapement|Clocks tick with every move."
  "editors-prism-01|1.2|9|1|tank|Pack three: Prism|Each rod stirs only some of the colours."
  "frost-thaw|1.5|10|2|tank|A new tank every day.|Some days, two knobs freeze."
  "rings-tour|3.0|5.7|1|screen|150 free levels. Three packs of 90.|A daily, and an endless mode."
)
work=build/pitch-film
mkdir -p "$work"
python3 scripts/pitch-words.py --disc "$work/disc.png"

segment() {  # number, its line: one shot beside its words, as a file of its own
  local i=$1 name from keep speed frame head line strike start long cut x=20 y=20 over
  IFS='|' read -r name from keep speed frame head line <<< "$2"
  strike=$(scripts/strike.sh "shots/film/$name.mp4")
  [[ -n "$strike" ]] || { echo "$name: no picture struck in its take" >&2; return 1; }
  python3 scripts/pitch-words.py "$head" "$line" "$work/words-$i.png"
  start=$(awk -v a="$strike" -v b="$from" 'BEGIN { print a + b }')
  long=$(awk -v k="$keep" -v s="$speed" 'BEGIN { print k / s }')
  # The tank's square on a Pro Max's 1320 x 2868 screen, a turn's count at its side with it, or the screen whole.
  cut="crop=1320:1320:0:760,scale=1040:1040"
  [[ "$frame" == screen ]] && cut="scale=-2:1080" x=291 y=0
  over="[b][t]overlay=$x:$y[c];[c][1:v]overlay"
  [[ "$frame" == disc ]] && over="[b][t]overlay=$x:$y[d];[d][2:v]overlay=$x:$y[c];[c][1:v]overlay"
  ffmpeg -nostdin -loglevel error -y -fflags +igndts -i "shots/film/$name.mp4" -i "$work/words-$i.png" -i "$work/disc.png" -filter_complex \
    "[0:v]trim=start=$start:duration=$keep,setpts=(PTS-STARTPTS)/$speed,fps=60,$cut,setsar=1[t];color=black:s=1920x1080:r=60:d=$long[b];$over,format=yuv420p,fade=t=in:d=0.25,fade=t=out:st=$(awk -v l="$long" 'BEGIN { print l - 0.25 }'):d=0.25[v]" \
    -map "[v]" -t "$long" -c:v libx264 -crf 18 -preset fast "$work/part-$i.mp4"
  echo "$name: $long s from $start s"
}
pids=()
for i in "${!segments[@]}"; do
  segment "$i" "${segments[i]}" &
  pids+=($!)
done
for pid in "${pids[@]}"; do wait "$pid"; done
for i in "${!segments[@]}"; do echo "file part-$i.mp4"; done > "$work/parts.txt"
ffmpeg -loglevel error -y -f concat -i "$work/parts.txt" -c copy "$work/silent.mp4"
total=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$work/silent.mp4")
ffmpeg -loglevel error -y -i "$work/silent.mp4" -stream_loop -1 -i Sounds/glass/whirlpool.m4a -filter_complex \
  "[1:a]atrim=0:$total,afade=t=in:d=1,afade=t=out:st=$(awk -v t="$total" 'BEGIN { print t - 3 }'):d=3,loudnorm=I=-16:TP=-1.5[a]" \
  -map 0:v -map "[a]" -t "$total" -c:v copy -c:a aac -b:a 256k -ar 48000 -movflags +faststart shots/film/pitch-film.mp4
echo "joined shots/film/pitch-film.mp4: $total s"
