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
    sed 's#<rect x="8" y="8" width="240" height="240" rx="56" fill="\#111c33"/>##; s#viewBox="0 0 256 256"#viewBox="36 36 184 184"#' /tmp/g-$t.svg > /tmp/n-$t.svg; convert -background none -density 288 /tmp/n-$t.svg -resize 256x256 /tmp/n-$t.png
    for sz in 16 24 32 48 64 128 256; do mkdir -p /usr/share/icons/hicolor/${sz}x${sz}/apps; convert $([ $sz -le 32 ] && echo /tmp/n-$t.png || echo /tmp/g-$t.png) -resize ${sz}x${sz} /usr/share/icons/hicolor/${sz}x${sz}/apps/$nm.png; done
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
cat > /tmp/xcur.py <<'PY'
import sys,struct,subprocess
png,hx,hy,out=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]
raw=subprocess.check_output(['convert',png,'-depth','8','RGBA:-'])
px=b''
for i in range(0,len(raw),4):
    r,g,b,a=raw[i:i+4]; px+=struct.pack('<I',(a<<24)|((r*a//255)<<16)|((g*a//255)<<8)|(b*a//255))
w=h=32
chunk=struct.pack('<IIIIIIIII',36,0xfffd0002,w,1,w,h,hx,hy,0)+px
hdr=struct.pack('<4sIII',b'Xcur',16,0x10000,1)+struct.pack('<III',0xfffd0002,w,28)
open(out,'wb').write(hdr+chunk)
PY
# cursor theme: every type, flat white with dark outline and blue accent
C=/usr/share/icons/VerseOS-Cursors/cursors; mkdir -p $C; cd /tmp
O='-stroke #0b1220 -strokewidth 2'
mk(){ n=$1; hx=$2; hy=$3; shift 3; convert -size 32x32 xc:none $O -fill white "$@" cur-$n.png; echo "32 $hx $hy cur-$n.png" > cur-$n.cfg; python3 /tmp/xcur.py cur-$n.png $hx $hy $C/$n; }
ARROW='polygon 4,3 4,26 10,20 14,29 18,27 14,19 22,19'
mk left_ptr 4 3 -draw "$ARROW"
mk text 16 16 -draw 'rectangle 13,4 18,27' -draw 'rectangle 9,3 22,7' -draw 'rectangle 9,24 22,28'
mk hand2 11 4 -draw 'roundrectangle 8,3 15,18 3,3' -draw 'roundrectangle 8,14 25,28 5,5' -fill '#0a7cff' -draw 'circle 16,21 16,23'
mk watch 16 16 -fill none -strokewidth 8 -draw 'circle 16,16 16,26' -stroke white -strokewidth 4 -draw 'circle 16,16 16,26' -stroke '#0b1220' -strokewidth 2 -fill '#0a7cff' -draw 'circle 16,6 16,9'
mk left_ptr_watch 4 3 -draw "$ARROW" -fill none -strokewidth 6 -draw 'circle 24,24 24,29' -stroke white -strokewidth 3 -draw 'circle 24,24 24,29' -stroke '#0b1220' -strokewidth 2 -fill '#0a7cff' -draw 'circle 24,19 24,21'
mk crosshair 16 16 -draw 'rectangle 14,3 18,29' -draw 'rectangle 3,14 29,18' -fill '#0a7cff' -draw 'circle 16,16 16,18'
mk fleur 16 16 -draw 'rectangle 14,6 18,26' -draw 'rectangle 6,14 26,18' -fill '#0a7cff' -draw 'polygon 16,2 11,8 21,8' -draw 'polygon 16,30 11,24 21,24' -draw 'polygon 2,16 8,11 8,21' -draw 'polygon 30,16 24,11 24,21'
mk sb_h_double_arrow 16 16 -draw 'rectangle 6,14 26,18' -fill '#0a7cff' -draw 'polygon 2,16 9,10 9,22' -draw 'polygon 30,16 23,10 23,22'
mk sb_v_double_arrow 16 16 -draw 'rectangle 14,6 18,26' -fill '#0a7cff' -draw 'polygon 16,2 10,9 22,9' -draw 'polygon 16,30 10,23 22,23'
mk size_fdiag 16 16 -strokewidth 6 -draw 'line 8,8 24,24' -stroke white -strokewidth 3 -draw 'line 8,8 24,24' -stroke '#0b1220' -strokewidth 2 -fill '#0a7cff' -draw 'polygon 4,4 12,5 5,12' -draw 'polygon 28,28 20,27 27,20'
mk size_bdiag 16 16 -strokewidth 6 -draw 'line 24,8 8,24' -stroke white -strokewidth 3 -draw 'line 24,8 8,24' -stroke '#0b1220' -strokewidth 2 -fill '#0a7cff' -draw 'polygon 28,4 20,5 27,12' -draw 'polygon 4,28 12,27 5,20'
mk help 4 3 -draw "$ARROW" -fill '#0a7cff' -draw 'circle 25,10 25,16' -fill white -draw 'circle 25,10 25,12'
mk not-allowed 16 16 -fill none -strokewidth 9 -draw 'circle 16,16 16,27' -stroke white -strokewidth 5 -draw 'circle 16,16 16,27' -stroke '#0a7cff' -strokewidth 4 -draw 'line 9,9 23,23'
mk copy 4 3 -draw "$ARROW" -fill '#0a7cff' -draw 'roundrectangle 20,20 30,30 2,2'
mk alias 4 3 -draw "$ARROW" -fill '#0a7cff' -draw 'polygon 20,25 30,20 30,30'
mk grabbing 16 16 -draw 'roundrectangle 6,12 26,27 6,6' -fill '#0a7cff' -draw 'circle 16,20 16,22'
mk dnd-none 4 3 -draw "$ARROW" -fill none -strokewidth 6 -draw 'circle 24,24 24,29' -stroke white -strokewidth 3 -draw 'circle 24,24 24,29'
cd $C
al(){ t=$1; shift; for n in "$@"; do ln -sf $t $n; done; }
al left_ptr default arrow top_left_arrow right_ptr X_cursor center_ptr draft_large draft_small
al text xterm ibeam vertical-text
al hand2 pointer hand1 hand link pointing_hand openhand grab
al watch wait
al left_ptr_watch progress half-busy
al crosshair cross tcross cross_reverse plus target
al fleur move all-scroll size_all grabbing_placeholder
al sb_h_double_arrow h_double_arrow ew-resize col-resize left_side right_side e-resize w-resize split_h size_hor
al sb_v_double_arrow v_double_arrow ns-resize row-resize top_side bottom_side n-resize s-resize split_v size_ver
al size_fdiag nwse-resize top_left_corner bottom_right_corner nw-resize se-resize
al size_bdiag nesw-resize top_right_corner bottom_left_corner ne-resize sw-resize
al help question_arrow whats_this context-menu
al not-allowed crossed_circle no-drop forbidden circle
al copy dnd-copy
al alias dnd-link
al grabbing closedhand fist dnd-move
al dnd-none dnd-ask
printf '[Icon Theme]\nName=VerseOS-Cursors\n' > /usr/share/icons/VerseOS-Cursors/index.theme
