#!/bin/bash
# Only runs when the kernel command line contains verseos.selftest (CI boot test). Does nothing otherwise.
grep -q verseos.selftest /proc/cmdline || exit 0
S(){ sudo tee /dev/ttyS0 >/dev/null; }
sleep 20
{ echo "==panel"; xfconf-query -c xfce4-panel -lv 2>&1 | head -40; echo "==xfconf dirs"; ls -la ~/.config/xfce4 ~/.config/xfce4/xfconf/xfce-perchannel-xml ~/.config/xfce4/panel 2>&1; echo "==mime"; xdg-mime query default application/x-ms-dos-executable; echo "==procs"; ps aux | grep -E 'xfce4-panel|xfconf' | head -5; echo "==desktop files"; ls ~/Desktop /usr/share/applications | grep -i -E "ubiquity|install"; grep -ril "Linux Mint" ~/Desktop /usr/share/applications 2>/dev/null | head; } 2>&1 | S
xfce4-popup-whiskermenu 2>&1 | S &
sleep 25
xfce4-popup-whiskermenu 2>&1 | S
sleep 2
thunar >/dev/null 2>&1 &
sleep 25
cat > /tmp/w.sh <<'W'
echo "wine test:"; wine --version; WINEDLLOVERRIDES="mscoree,mshtml=" timeout 100 wine cmd /c "echo wine-works-on-verseos" 2>&1 | tail -5; sleep 60
W
xfce4-terminal -e "bash /tmp/w.sh" >/dev/null 2>&1 &
sleep 90
{ echo "==wine ps"; ps aux | grep -i wine | head -5; } | S
