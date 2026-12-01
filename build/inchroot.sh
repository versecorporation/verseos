#!/bin/bash
# Runs inside the extracted Linux Mint live filesystem.
set -ex
export DEBIAN_FRONTEND=noninteractive
B=/tmp/verseos
apt-get update
# light for 4 GB RAM: drop heavy extras (ignore if absent)
for p in thunderbird hexchat pidgin transmission-gtk rhythmbox libreoffice-common celluloid drawing warpinator; do
  apt-get purge -y "$p"'*' || true
done
dpkg --add-architecture i386 || true
apt-get update
apt-get install -y --no-install-recommends wine wine64 libwine fonts-wine winbind cabextract || true
apt-get install -y wine32:i386 || true
apt-get install -y plymouth plymouth-themes git || true
# icon theme: Win11 (Fluent-inspired, GPL-3) as base for VerseOS icons
apt-get install -y imagemagick || true
apt-get install -y librsvg2-bin fonts-dejavu-core || true
convert -version | head -1
git clone --depth 1 https://github.com/yeyushengfan258/Win11-icon-theme /tmp/w11
(cd /tmp/w11 && ./install.sh -a -t default)
# branding
A=$B/branding/assets
mkdir -p /usr/share/backgrounds/verseos /usr/share/verseos
cp $A/wallpaper-*.png /usr/share/backgrounds/verseos/
cp $A/verseos-mark.png $A/verseos-logo-transparent.png $A/login-background.png /usr/share/verseos/
for s in 256 128 64 48 32 22 16; do mkdir -p /usr/share/icons/hicolor/${s}x${s}/apps; cp $A/verseos-icon-$s.png /usr/share/icons/hicolor/${s}x${s}/apps/verseos.png; done
cp -r $B/branding/gtk/VerseOS /usr/share/themes/
cp -r $B/branding/icons/VerseOS /usr/share/icons/
for n in start-here distributor-logo verseos; do
  for s in 48 32 22; do mkdir -p /usr/share/icons/VerseOS/${s}x${s}/places; cp $A/verseos-icon-$s.png /usr/share/icons/VerseOS/${s}x${s}/places/$n.png; done
  mkdir -p /usr/share/icons/VerseOS/scalable/places; cp $A/verseos-icon-256.png /usr/share/icons/VerseOS/scalable/places/$n.png
done
gtk-update-icon-cache -f /usr/share/icons/VerseOS || true
# flat system icons override standard names (Win11 theme entries removed so hicolor wins)
declare -A M=( [files]="system-file-manager org.xfce.thunar thunar org.xfce.filemanager" [settings]="org.xfce.settings.manager xfce4-settings-manager preferences-system preferences-desktop" [terminal]="org.xfce.terminal xfce4-terminal utilities-terminal" [monitor]="utilities-system-monitor org.xfce.taskmanager" [wine]="wine wine-winecfg application-x-ms-dos-executable" [install]="ubiquity system-software-install" [thispc]="computer" )
for k in "${!M[@]}"; do for nm in ${M[$k]}; do
  find /usr/share/icons -path '*/icons/hicolor' -prune -o \( -name "$nm.png" -o -name "$nm.svg" \) -print 2>/dev/null | xargs -r rm -f
  for sz in 16 24 32 48 64 128 256; do mkdir -p /usr/share/icons/hicolor/${sz}x${sz}/apps; convert $B/branding/sys-icons/$k.png -resize ${sz}x${sz} /usr/share/icons/hicolor/${sz}x${sz}/apps/$nm.png; done
done; done
bash $B/branding/gen-icon-theme.sh $B/branding/sys-icons || true
bash $B/branding/gen-icon-theme2.sh $B/branding/sys-icons || true
for t in /usr/share/icons/Win11*; do gtk-update-icon-cache -f $t 2>/dev/null || true; done
# thunar icon + live user name
for sz in 16 24 32 48 64 128 256; do convert $B/branding/sys-icons/files.png -resize ${sz}x${sz} /usr/share/icons/hicolor/${sz}x${sz}/apps/verse-files.png; done
cp $B/branding/sys-icons/files.svg /usr/share/icons/hicolor/scalable/apps/verse-files.svg
sed -i 's/^Icon=.*/Icon=verse-files/' /usr/share/applications/thunar.desktop /usr/share/applications/thunar-settings.desktop 2>/dev/null || true
grep -rl "Icon=org.xfce.thunar\|Icon=system-file-manager" /usr/share/applications /etc/xdg 2>/dev/null | xargs -r sed -i 's/^Icon=\(org.xfce.thunar\|system-file-manager\)$/Icon=verse-files/'
[ -f /etc/casper.conf ] && sed -i 's/^export USERNAME=.*/export USERNAME="verse"/; s/^export USERFULLNAME=.*/export USERFULLNAME="VerseOS live user"/; s/^export HOST=.*/export HOST="verseos"/' /etc/casper.conf
grep -n "USERNAME\|USERFULLNAME\|HOST" /etc/casper.conf 2>/dev/null || true
grep -rl "autologin-user=mint" /etc/lightdm 2>/dev/null | xargs -r sed -i 's/autologin-user=mint/autologin-user=verse/'
gtk-update-icon-cache -f /usr/share/icons/hicolor || true
# identity
cat > /etc/os-release <<OS
NAME="VerseOS"
VERSION="MKI 0.0.1 Insider Program"
ID=verseos
ID_LIKE="ubuntu debian"
PRETTY_NAME="VerseOS MKI 0.0.1 Insider Program"
VERSION_ID="0.0.1"
HOME_URL="https://versecorporation.github.io"
VERSION_CODENAME=noble
UBUNTU_CODENAME=noble
OS
printf 'DISTRIB_ID=VerseOS\nDISTRIB_RELEASE=0.0.1\nDISTRIB_CODENAME=noble\nDISTRIB_DESCRIPTION="VerseOS MKI 0.0.1 Insider Program by Verse Corporation"\n' > /etc/lsb-release
echo "VerseOS MKI 0.0.1 Insider Program \\n \\l" > /etc/issue; echo "VerseOS MKI 0.0.1 Insider Program" > /etc/issue.net
echo verseos > /etc/hostname
# plymouth
mkdir -p /usr/share/plymouth/themes/verseos
cp $B/branding/plymouth/* /usr/share/plymouth/themes/verseos/
cp $A/boot-background.png $A/plymouth-logo.png $A/progress-box.png $A/progress-bar.png /usr/share/plymouth/themes/verseos/
update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth /usr/share/plymouth/themes/verseos/verseos.plymouth 300
update-alternatives --set default.plymouth /usr/share/plymouth/themes/verseos/verseos.plymouth
# login screen
mkdir -p /etc/lightdm
cat > /etc/lightdm/slick-greeter.conf <<L
[Greeter]
background=/usr/share/verseos/login-background.png
draw-user-backgrounds=false
logo=/usr/share/verseos/verseos-mark.png
theme-name=VerseOS
icon-theme-name=VerseOS
L
# new-user defaults (live user and installed users)
mkdir -p /etc/skel/.config
cp -r $B/overlay/skel/xfce4 /etc/skel/.config/
cp $B/overlay/etc/xdg/mimeapps.list /etc/xdg/mimeapps.list
cp $B/overlay/etc/xdg/mimeapps.list /etc/xdg/xfce-mimeapps.list
cp $B/overlay/etc/xdg/mimeapps.list /etc/skel/.config/mimeapps.list
# Mint ships system-wide Xfce defaults that beat skel: override them too
mkdir -p /etc/xdg/xfce4/xfconf/xfce-perchannel-xml /etc/xdg/xfce4/panel
cp $B/overlay/skel/xfce4/xfconf/xfce-perchannel-xml/*.xml /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/
cp $B/overlay/skel/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml /etc/xdg/xfce4/panel/default.xml 2>/dev/null || true
cp -r $B/overlay/skel/xfce4/panel/* /etc/xdg/xfce4/panel/ 2>/dev/null || true
# Mint copies its own Xfce settings from mint-artwork at first login: override those sources too
for d in $(find /usr/share/mint-artwork /usr/share -type d -name xfce-perchannel-xml 2>/dev/null | sort -u); do
  case "$d" in /usr/share/mint-artwork/*|/usr/share/mintsystem/*|/usr/share/mint*) cp $B/overlay/skel/xfce4/xfconf/xfce-perchannel-xml/*.xml "$d"/; echo "overrode $d";; esac
done
find /usr/share/mint-artwork -maxdepth 4 > /usr/share/verseos/mint-artwork-listing.txt 2>/dev/null || true
grep -rIl "Install Linux Mint" /usr /etc 2>/dev/null | xargs -r sed -i 's/Install Linux Mint/Install VerseOS/g' || true
# file-roller must not claim Windows executables
sed -i 's#application/x-ms-dos-executable;##; s#application/x-msdownload;##' /usr/share/applications/org.gnome.FileRoller.desktop || true
# installer and desktop launcher names
grep -rl "Linux Mint" /usr/share/applications 2>/dev/null | xargs -r sed -i 's/Install Linux Mint/Install VerseOS/g; s/Linux Mint/VerseOS/g' || true
sed -i 's/Linux Mint/VerseOS/g' /usr/share/ubiquity/*.py 2>/dev/null || true
for f in $(grep -rIl -i -E "ubiquity|oem-config|install" /usr/share/applications /etc/skel /usr/share/ubiquity/*.desktop 2>/dev/null | grep '\.desktop$'); do
  if grep -q -i -E "^Exec=.*(ubiquity|ubiquity-launcher)" $f; then sed -i '/^Name\[/d; s/^Name=.*/Name=Install VerseOS/' $f; echo "renamed $f" >> /usr/share/verseos/rename.txt; fi
done
grep -rn "^Name" /usr/share/applications/ubiquity*.desktop >> /usr/share/verseos/rename.txt 2>/dev/null || true
update-desktop-database /usr/share/applications || true

# ---- v5: desktop layout, sounds, compositor, apps ----
apt-get install -y --no-install-recommends picom xdotool xfce4-genmon-plugin xfce4-pulseaudio-plugin xfce4-power-manager-plugins gettext imagemagick || true
cp $B/overlay/usr/local/bin/verse-monitor $B/overlay/usr/local/bin/verse-welcome /usr/local/bin/; chmod +x /usr/local/bin/verse-monitor /usr/local/bin/verse-welcome
cp $B/overlay/usr/share/applications/*.desktop /usr/share/applications/
cp $B/branding/assets/verseos-mark.png /usr/share/verseos/verseos-mark.png
convert $B/branding/assets/verseos-mark.png -background none -resize 16x16 /usr/share/verseos/verseos-mark-16.png
cp $B/overlay/usr/share/verseos/topbar-title.sh $B/overlay/usr/share/verseos/picom.conf /usr/share/verseos/; chmod +x /usr/share/verseos/topbar-title.sh
cp $B/overlay/etc/xdg/autostart/verseos-picom.desktop $B/overlay/etc/xdg/autostart/verse-welcome.desktop /etc/xdg/autostart/
rm -f /etc/xdg/autostart/mintwelcome.desktop
mkdir -p /usr/share/sounds; rm -rf /usr/share/sounds/VerseOS; cp -r $B/branding/sounds/VerseOS /usr/share/sounds/VerseOS
for n in Yaru freedesktop ubuntu LinuxMint; do [ -d /usr/share/sounds/$n ] && cp -r /usr/share/sounds/VerseOS/stereo/. /usr/share/sounds/$n/stereo/ 2>/dev/null; done
# Plymouth/shutdown + login sound
ls /usr/share/plymouth/themes > /usr/share/verseos/plymouth-themes.txt 2>&1 || true

# ---- Global Mint de-branding sweep (text + logos) ----
SWEEP="/usr/share/applications /usr/share/desktop-directories /usr/share/xfce4 /usr/share/polkit-1 /usr/share/metainfo /usr/share/gnome /etc/lightdm /usr/share/slick-greeter /usr/share/mint-artwork /etc/issue /etc/issue.net /etc/motd /usr/share/plymouth /usr/share/backgrounds /usr/share/ubiquity /usr/share/ubiquity-slideshow /usr/share/mintwelcome /usr/lib/linuxmint/mintWelcome"
grep -rIl -E "Linux Mint|LINUX MINT" $SWEEP 2>/dev/null | grep -v -E '\.(py|mo|so)$' | xargs -r sed -i 's/Linux Mint/VerseOS/g; s/LINUX MINT/VERSEOS/g' || true
# remove Mint-branded apps from menus/desktop (welcome screen, mint artwork browsers keep working but hidden)
for d in mintwelcome mintwelcome-autostart; do for f in /usr/share/applications/$d.desktop /etc/xdg/autostart/$d.desktop; do [ -f $f ] && { sed -i 's/^Name=.*/Name=Welcome to VerseOS/; /^Name\[/d; /^Comment\[/d; s/^Icon=.*/Icon=verseos-icon/' $f; }; done; done
# every icon file or pixmap that carries a Mint/Linux logo name gets the VerseOS logo at the same size
for img in $(find /usr/share/icons /usr/share/pixmaps /usr/share/mint-artwork /usr/share/slick-greeter /usr/share/plymouth /usr/share/mintwelcome /usr/lib/linuxmint -type f \( -iname '*mint*' -o -iname 'distributor-logo*' -o -iname 'start-here*' -o -iname 'tux*' -o -iname 'debian-logo*' -o -iname 'ubuntu-logo*' -o -iname 'logo*' \) \( -iname '*.png' -o -iname '*.jpg' \) 2>/dev/null); do
  sz=$(identify -format '%wx%h' "$img" 2>/dev/null) || continue
  case "$sz" in 0x0|"") continue;; esac
  case "$img" in */backgrounds/*|*wallpaper*) continue;; esac
  convert $B/branding/assets/verseos-logo-transparent.png -background none -resize "$sz" -gravity center -extent "$sz" "$img" 2>/dev/null || true
done
for svg in $(find /usr/share/icons /usr/share/pixmaps /usr/share/mint-artwork /usr/share/slick-greeter -type f \( -iname '*mint*' -o -iname 'distributor-logo*' -o -iname 'start-here*' \) -iname '*.svg' 2>/dev/null); do
  python3 - "$svg" "$B/branding/assets/verseos-mark.png" <<'PY' || true
import sys,base64
svg,png=sys.argv[1],sys.argv[2]
b=base64.b64encode(open(png,'rb').read()).decode()
open(svg,'w').write('<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="256" height="256" viewBox="0 0 256 256"><image width="256" height="256" xlink:href="data:image/png;base64,'+b+'"/></svg>')
PY
done
# login screen: logo + background
mkdir -p /etc/lightdm
cat > /etc/lightdm/slick-greeter.conf <<'GEOF'
[Greeter]
background=/usr/share/backgrounds/verseos/login-background.png
logo=/usr/share/verseos/verseos-logo.png
draw-user-backgrounds=false
show-hostname=false
GEOF
mkdir -p /usr/share/backgrounds/verseos /usr/share/verseos
cp $B/branding/assets/login-background.png /usr/share/backgrounds/verseos/login-background.png
cp $B/branding/assets/verseos-logo-transparent.png /usr/share/verseos/verseos-logo.png
for t in hicolor; do for sz in 16 22 32 48 64 128 256; do mkdir -p /usr/share/icons/$t/${sz}x${sz}/apps; cp $B/branding/assets/verseos-icon-$sz.png /usr/share/icons/$t/${sz}x${sz}/apps/verseos-icon.png 2>/dev/null; done; done
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true
{ echo "== remaining Mint refs in text"; grep -rIl -i "linux mint" /usr/share /etc 2>/dev/null | grep -v -E '/(locale|doc|man|zoneinfo)/|\.(py|mo|so|pyc)$' | head -60; } >> /usr/share/verseos/ubiquity-listing.txt 2>&1

mkdir -p /etc/skel/.config/gtk-3.0; cp $B/overlay/skel/gtk-3.0/gtk.css /etc/skel/.config/gtk-3.0/gtk.css
# This PC desktop launcher
mkdir -p /etc/skel/Desktop; cp $B/overlay/skel/Desktop/this-pc.desktop /etc/skel/Desktop/; chmod +x /etc/skel/Desktop/this-pc.desktop
# ---- Installer (ubiquity) full branding ----
apt-get install -y --no-install-recommends imagemagick gettext || true
UBI_DIRS="/usr/share/ubiquity /usr/share/ubiquity-slideshow /usr/lib/ubiquity /usr/share/applications /usr/share/glib-2.0/schemas /etc/ubiquity"
{ echo "== mint refs before"; grep -rIl -i "mint" $UBI_DIRS 2>/dev/null | head -80; echo "== mint-named images"; find $UBI_DIRS /usr/share/pixmaps /usr/share/icons/hicolor -iname '*mint*' 2>/dev/null | head -60; echo "== ubiquity images"; find /usr/share/ubiquity /usr/share/ubiquity-slideshow* -iname '*.png' -o -iname '*.svg' -o -iname '*.jpg' 2>/dev/null | head -80; } > /usr/share/verseos/ubiquity-listing.txt 2>&1
# text replacements (strings, slideshow html, po-derived text, desktop files)
grep -rIl -i "linux mint" $UBI_DIRS /usr/share/locale 2>/dev/null | grep -v '\.mo$' | xargs -r sed -i 's/Linux Mint/VerseOS/g; s/linux mint/VerseOS/g; s/LINUX MINT/VERSEOS/g' || true
grep -rIl "Mint" /usr/share/ubiquity /usr/share/ubiquity-slideshow* /etc/ubiquity 2>/dev/null | xargs -r sed -i 's/\bMint\b/VerseOS/g' || true
# translated installer strings live in .mo files: patch the English-ish ones by rewriting with msgunfmt if available
for mo in $(find /usr/share/locale -path '*LC_MESSAGES/ubiquity.mo' 2>/dev/null); do
  if command -v msgunfmt >/dev/null && command -v msgfmt >/dev/null; then msgunfmt "$mo" | sed 's/Linux Mint/VerseOS/g; s/Mint/VerseOS/g' | msgfmt -o "$mo" - 2>/dev/null || true; fi
done
# logo images: overwrite any mint/logo/distro images used by the installer with the VerseOS logo (same size)
for img in $(find /usr/share/ubiquity /usr/share/ubiquity-slideshow* /usr/share/pixmaps -type f \( -iname '*mint*' -o -iname '*logo*' -o -iname 'distro*' -o -iname 'ubuntu*' -o -iname 'welcome*' \) \( -iname '*.png' -o -iname '*.jpg' \) 2>/dev/null); do
  sz=$(identify -format '%wx%h' "$img" 2>/dev/null) || continue
  case "$img" in *.png) convert $B/branding/assets/verseos-logo-transparent.png -background none -resize "$sz" -gravity center -extent "$sz" "$img" 2>/dev/null && echo "logo $img $sz" >> /usr/share/verseos/rename.txt;; esac
done
for svg in $(find /usr/share/ubiquity /usr/share/ubiquity-slideshow* /usr/share/pixmaps -type f -iname '*mint*.svg' 2>/dev/null); do cp $B/branding/assets/verseos-icon-256.png "${svg%.svg}.png" 2>/dev/null; done
# ubiquity headline / window title / slideshow background colour tweaks
sed -i 's/#87a556/#0a84ff/Ig; s/#8fa876/#0a84ff/Ig' $(grep -rIl -i -E '#87a556|#8fa876' /usr/share/ubiquity* 2>/dev/null) 2>/dev/null || true
{ echo "== mint refs after"; grep -rIl -i "mint" $UBI_DIRS 2>/dev/null | head -40; } >> /usr/share/verseos/ubiquity-listing.txt 2>&1
cp $B/overlay/usr/share/verseos/selftest.sh /usr/share/verseos/selftest.sh; chmod +x /usr/share/verseos/selftest.sh
cp $B/overlay/etc/xdg/autostart/verseos-selftest.desktop /etc/xdg/autostart/
ls -R /etc/xdg/xfce4 > /usr/share/verseos/xdg-listing.txt
# Wine first-run: silence mono/gecko prompts, create prefix on first launch
echo 'WINEDLLOVERRIDES=mscoree,mshtml=' > /etc/environment.d-wine 2>/dev/null || true
update-initramfs -u -k all
apt-get clean

# installed-system GRUB: hidden menu, quiet graphical boot
sed -i 's/^GRUB_TIMEOUT_STYLE=.*/GRUB_TIMEOUT_STYLE=hidden/; s/^GRUB_CMDLINE_LINUX_DEFAULT=.*/GRUB_CMDLINE_LINUX_DEFAULT="quiet splash loglevel=0 vt.global_cursor_default=0"/' /etc/default/grub 2>/dev/null || true
grep -q GRUB_GFXPAYLOAD_LINUX /etc/default/grub 2>/dev/null || echo 'GRUB_GFXPAYLOAD_LINUX=keep' >> /etc/default/grub
grep -q GRUB_TIMEOUT_STYLE /etc/default/grub 2>/dev/null || echo 'GRUB_TIMEOUT_STYLE=hidden' >> /etc/default/grub

# Verse app icons (browser, photos, video, sound) into the hicolor theme
for n in browser photos video sound; do
  for sz in 16 24 32 48 64 128 256; do mkdir -p /usr/share/icons/hicolor/${sz}x${sz}/apps; convert $B/branding/apps-icons/$n.png -resize ${sz}x${sz} /usr/share/icons/hicolor/${sz}x${sz}/apps/verse-$n.png; done
  mkdir -p /usr/share/icons/hicolor/scalable/apps; cp $B/branding/apps-icons/$n.svg /usr/share/icons/hicolor/scalable/apps/verse-$n.svg
done
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true
rm -rf /var/lib/apt/lists/* /tmp/w11 /tmp/verseos
