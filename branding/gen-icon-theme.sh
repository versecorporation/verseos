#!/bin/bash
# Replace Win11-theme places/devices/mimetypes icons with flat VerseOS ones, keeping all names.
S=$1; shopt -s nullglob
nt(){ sed 's#<rect x="8" y="8" width="240" height="240" rx="56" fill="\#111c33"/>##; s#viewBox="0 0 256 256"#viewBox="36 36 184 184"#' "$1" > /tmp/nt-$2.svg; convert -background none -density 288 /tmp/nt-$2.svg -resize 256x256 /tmp/nt-$2.png; }
for k in folder drive file thispc; do nt "$S/$k.svg" $k; done
for T in /usr/share/icons/Win11*; do
  find "$T" -type f \( -name '*.png' -o -name '*.svg' \) | grep -E '/(places|devices|mimetypes)/' | while read -r f; do
    b=$(basename "$f"); base=${b%.*}; d=$(dirname "$f")
    case "$d" in *mimetypes*) k=file;; *devices*) case "$base" in computer*|*laptop*|*desktop*) k=thispc;; *) k=drive;; esac;; *) case "$base" in start-here*|distributor*|verseos*) continue;; esac; k=folder;; esac
    case "$b" in *.svg) cp "$S/$k.svg" "$f";; *) w=$(identify -format %w "$f" 2>/dev/null|head -1); [ -n "$w" ] || continue; if [ "$w" -le 32 ]; then convert /tmp/nt-$k.png -resize ${w}x${w} "$f"; else convert "$S/$k.png" -resize ${w}x${w} "$f"; fi;; esac
  done
done
for sz in 16 24 32 48 64 128 256; do for k in folder:folder-default folder:inode-directory drive:drive-harddisk drive:drive-removable-media thispc:computer; do convert $([ $sz -le 32 ] && echo /tmp/nt-${k%%:*}.png || echo $S/${k%%:*}.png) -resize ${sz}x${sz} /usr/share/icons/hicolor/${sz}x${sz}/apps/${k##*:}.png 2>/dev/null; done; done
