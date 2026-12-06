#!/bin/sh
# Writes the test MP3s in fixtures/ from a generated sweep (no recorded audio). Needs ffmpeg with
# libmp3lame. The sweep must match sweep() in mp3_stream_test.c.
set -eu
cd "$(dirname "$0")/fixtures"
S=1.5
sweep() { # rate channels
  ffmpeg -v error -f lavfi -i "aevalsrc=0.5*sin(2*PI*(200*t+1266.6666666666667*t*t)):s=$1:d=$S" -ac "$2" -f f32le -y sweep.raw
}
enc() { # rate channels out.mp3 encoder-options...
  rate=$1 ch=$2 out=$3; shift 3
  sweep "$rate" "$ch"
  ffmpeg -v error -f f32le -ar "$rate" -ac "$ch" -i sweep.raw -c:a libmp3lame "$@" -y "$out"
}
# LAME/Xing header (gapless), ID3v2 and ID3v1 tags, constant bitrate.
enc 44100 2 cbr-44k-stereo-tags.mp3 -b:a 128k -metadata title="Test sweep" -id3v2_version 3 -write_id3v1 1
# Variable bitrate, mono, 48 kHz.
enc 48000 1 vbr-48k-mono.mp3 -q:a 4 -id3v2_version 0
# Variable bitrate, stereo, 32 kHz.
enc 32000 2 vbr-32k-stereo.mp3 -q:a 2 -id3v2_version 0
# No Xing/LAME frame: the length is estimated and the encoder delay stays in.
enc 44100 2 cbr-44k-noxing.mp3 -b:a 128k -write_xing 0 -id3v2_version 0
# A mono stream followed by a stereo one (a channel change mid-stream).
enc 44100 1 part-mono.mp3 -b:a 64k -write_xing 0 -id3v2_version 0
cat part-mono.mp3 cbr-44k-noxing.mp3 > mono-then-stereo.mp3
rm part-mono.mp3 sweep.raw
ls -l
