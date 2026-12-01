#!/bin/bash
# Part 2: per-type folders, flat recolour of small icons, tiles for every other app, cursor theme.
S=$1; shopt -s nullglob
tile(){ # name svgbody
  printf '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256"><rect x="8" y="8" width="240" height="240" rx="56" fill="#111c33"/><g fill="none" stroke-width="14" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' "$2" > /tmp/g-$1.svg
  convert -background none -density 288 /tmp/g-$1.svg -resize 256x256 /tmp/g-$1.png
}
F='<path d="M56 96V80a12 12 0 0 1 12-12h40l18 22h62a12 12 0 0 1 12 12v8" stroke="#fff"/><rect x="56" y="100" width="144" height="92" rx="16" stroke="#fff"/>'
tile docs "$F"'<path d="M92 130H164M92 152H140" stroke="#0a7cff"/>'
tile pics "$F"'<path d="M86 176L114 140L136 164L152 148L172 176" stroke="#0a7cff"/>'
tile music "$F"'<path d="M122 170V128L162 120V162" stroke="#0a7cff"/><circle cx="112" cy="172" r="9" stroke="#0a7cff"/>'
tile vids "$F"'<path d="M118 128L158 148L118 168Z" stroke="#0a7cff"/>'
tile down "$F"'<path d="M128 122V164M108 146L128 166L148 146" stroke="#0a7cff"/>'
tile desk "$F"'<rect x="94" y="124" width="68" height="44" rx="8" stroke="#0a7cff"/>'
tile home "$F"'<path d="M96 156L128 124L160 156V176H96Z" stroke="#0a7cff"/>'
tile share "$F"'<circle cx="128" cy="150" r="20" stroke="#0a7cff"/>'
tile trash '<path d="M82 88H174M108 88V72H148V88M94 88L102 188H154L162 88" stroke="#fff"/><path d="M118 114V162M138 114V162" stroke="#0a7cff"/>'
tile globe '<circle cx="128" cy="128" r="60" stroke="#fff"/><ellipse cx="128" cy="128" rx="24" ry="60" stroke="#fff"/><path d="M68 128H188" stroke="#fff"/><path d="M128 68A60 60 0 0 1 188 128" stroke="#0a7cff"/>'
tile mail '<rect x="56" y="80" width="144" height="100" rx="16" stroke="#fff"/><path d="M60 92L128 140L196 92" stroke="#0a7cff"/>'
tile gear '<circle cx="128" cy="128" r="30" stroke="#0a7cff"/><circle cx="128" cy="128" r="62" stroke="#fff" stroke-dasharray="26 22"/>'
put(){ # tile-id name...
  t=$1; shift
  for nm in "$@"; do
    find /usr/share/icons -path '*/icons/hicolor' -prune -o \( -name "$nm.png" -o -name "$nm.svg" -o -name "$nm-symbolic.svg" -o -name "$nm-symbolic.png" \) -print 2>/dev/null | xargs -r rm -f
    for sz in 16 24 32 48 64 128 256; do mkdir -p /usr/share/icons/hicolor/${sz}x${sz}/apps; convert /tmp/g-$t.png -resize ${sz}x${sz} /usr/share/icons/hicolor/${sz}x${sz}/apps/$nm.png; done
    mkdir -p /usr/share/icons/hicolor/scalable/apps; cp /tmp/g-$t.svg /usr/share/icons/hicolor/scalable/apps/$nm.svg
  done
}
put docs folder-documents user-documents; put pics folder-pictures user-pictures; put music folder-music user-music; put vids folder-videos user-videos
put down folder-download user-download folder-downloads; put desk user-desktop; put home user-home folder-home; put share folder-publicshare folder-templates
put trash user-trash user-trash-full edit-delete; put globe firefox web-browser internet-web-browser applications-internet; put mail thunderbird internet-mail mail-client
put gear preferences-system org.xfce.settings.manager
# recolour remaining small icons (actions/status/panel/categories/emblems) to flat light stroke
for T in /usr/share/icons/Win11*; do
  find "$T" -type f -name '*.svg' | grep -E '/(actions|status|panel|emblems|categories|animations)/' | xargs -r sed -i -E 's/(fill|stroke)="#[0-9a-fA-F]{3,6}"/\1="#dbe6f5"/g; s/(fill|stroke):#[0-9a-fA-F]{3,6}/\1:#dbe6f5/g'
done
# every other app launcher: flat tile with initial letter, unless an icon above already covers it
for d in /usr/share/applications/*.desktop; do
  n=$(grep -m1 '^Icon=' "$d" | cut -d= -f2); [ -n "$n" ] || continue; case "$n" in /*|verse*|*/*) continue;; esac
  [ -f /usr/share/icons/hicolor/256x256/apps/$n.png ] && continue
  l=$(grep -m1 '^Name=' "$d" | cut -d= -f2 | cut -c1 | tr a-z A-Z)
  convert -size 256x256 xc:none -fill '#111c33' -draw 'roundrectangle 8,8,248,248,56,56' -fill white -font DejaVu-Sans-Bold -pointsize 130 -gravity center -annotate +0-6 "$l" -fill '#0a7cff' -draw 'circle 196,196 196,208' /tmp/g-l.png
  find /usr/share/icons -path '*/icons/hicolor' -prune -o \( -name "$n.png" -o -name "$n.svg" \) -print 2>/dev/null | xargs -r rm -f
  for sz in 16 24 32 48 64 128 256; do convert /tmp/g-l.png -resize ${sz}x${sz} /usr/share/icons/hicolor/${sz}x${sz}/apps/$n.png; done
done
# cursor theme (flat white arrow, dark outline); other shapes fall back to the arrow
C=/usr/share/icons/VerseOS-Cursors/cursors; mkdir -p $C; cd /tmp
mkcur(){ convert -size 32x32 xc:none -stroke '#0b1220' -strokewidth 2 -fill white -draw "$2" cur-$1.png; echo "32 $3 $4 cur-$1.png" > cur-$1.cfg; xcursorgen cur-$1.cfg $C/$1; }
mkcur left_ptr 'polygon 4,3 4,26 10,20 14,29 18,27 14,19 22,19' 4 3
mkcur text 'rectangle 14,4 17,27' 15 16
mkcur hand2 'polygon 4,3 4,26 10,20 14,29 18,27 14,19 22,19' 4 3
mkcur watch 'circle 16,16 16,27' 16 16
cd $C; for n in default arrow top_left_arrow right_ptr X_cursor xterm ibeam pointer hand1 left_ptr_watch wait progress crosshair cross move fleur sb_h_double_arrow sb_v_double_arrow size_all help question_arrow dnd-copy dnd-move dnd-none not-allowed grab grabbing; do
  case $n in xterm|ibeam) ln -sf text $n;; pointer|hand1) ln -sf hand2 $n;; wait|progress|left_ptr_watch) ln -sf watch $n;; *) ln -sf left_ptr $n;; esac; done
printf '[Icon Theme]\nName=VerseOS-Cursors\n' > /usr/share/icons/VerseOS-Cursors/index.theme
