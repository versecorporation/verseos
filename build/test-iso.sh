#!/bin/bash
# Boot the built ISO in QEMU (KVM if present), take screenshots, run Wine checks in the filesystem.
set -x
W=$HOME/t; mkdir -p $W/shots; cd $W
cat $GITHUB_WORKSPACE/in/verseos-1.0.iso.part* > verseos.iso
( cd $GITHUB_WORKSPACE/in 2>/dev/null && cat verseos-1.0.iso.sha256 ); sha256sum verseos.iso
sudo apt-get update -qq; sudo apt-get install -y -qq qemu-system-x86 ovmf socat imagemagick squashfs-tools xvfb xorriso
ls -la /dev/kvm; KVM=""; [ -e /dev/kvm ] && { sudo chmod 666 /dev/kvm; KVM="-enable-kvm -cpu host"; }
MON=$W/mon
shot(){ echo "screendump $W/s.ppm" | socat - UNIX-CONNECT:$MON >/dev/null 2>&1; sleep 1; convert $W/s.ppm $W/shots/$1.png 2>&1 | head -2; }
key(){ echo "sendkey $1" | socat - UNIX-CONNECT:$MON >/dev/null 2>&1; }
boot(){ # $1=name, rest: extra qemu args
  n=$1; shift
  rm -f $MON
  qemu-system-x86_64 $KVM -m 4096 -smp 2 -cdrom verseos.iso -boot d -vga std -device qemu-xhci -device usb-tablet -display none -monitor unix:$MON,server,nowait -serial file:$W/serial-$n.log -smbios type=11,value=verseos.selftest -no-reboot "$@" >$W/qemu-$n.log 2>&1 &
  QP=$!
  sleep 15; shot $n-01-bootmenu
  if [ "$n" = bios ]; then
    key tab; sleep 1
    for c in spc v e r s e o s dot s e l f t e s t; do key $c; done
    sleep 1; shot $n-01b-cmdline
    key ret
  else
    shot $n-01b-uefi; sleep 1; key e; sleep 1; for i in 1 2 3; do key down; done; key end; for c in spc v e r s e o s dot s e l f t e s t; do key $c; done; shot $n-01c-edit; key ctrl-x
  fi
  for t in 40 60 80 100 120 140 160 180 200 220 240 260 280 300 320 340 360 380 400 420 440 460 480; do sleep 20; shot $n-02-t$t; done
  kill $QP 2>/dev/null; sleep 2
}
boot bios
OV=$(ls /usr/share/ovmf/OVMF.fd /usr/share/OVMF/OVMF.fd /usr/share/qemu/OVMF.fd 2>/dev/null | head -1); echo OVMF=$OV; [ -n "$OV" ] && boot uefi -bios $OV
# filesystem checks
mkdir -p mnt sq; sudo mount -o loop,ro verseos.iso mnt
{ echo "== iso tree"; ls mnt mnt/boot/grub 2>&1; echo "== grub.cfg head"; sed -n 1,40p mnt/boot/grub/grub.cfg; echo "== isolinux cfg"; ls mnt/isolinux; grep -ri "mint" mnt/boot/grub/*.cfg mnt/isolinux/*.cfg | head -20; } > $W/shots/iso-info.txt 2>&1
sudo unsquashfs -d sq mnt/casper/filesystem.squashfs >/dev/null 2>&1
sudo mkdir -p sq/tmp/.X11-unix; sudo mount --bind /dev sq/dev; sudo mount -t proc proc sq/proc
{ echo "== find panel xml"; sudo find sq -name "xfce4-panel.xml" 2>/dev/null; sudo find sq -path "*home*" -maxdepth 3 2>/dev/null | head; echo "== install mint refs"; sudo grep -rl "Install Linux Mint" sq/etc sq/usr/share/applications sq/usr/share/ubiquity sq/usr/lib 2>/dev/null | head; sudo grep -rl "xfce4-panel" sq/etc sq/usr/lib/linuxmint sq/usr/bin 2>/dev/null | head; echo "== os-release"; cat sq/etc/os-release; echo "== wine"; sudo chroot sq wine --version; sudo chroot sq bash -c 'xdg-mime query default application/x-ms-dos-executable; ls /usr/share/icons | head -30; ls /etc/skel/.config/xfce4/xfconf/xfce4-perchannel-xml'; echo "== wine run"; cat sq/usr/share/verseos/rename.txt; cat sq/usr/share/verseos/xdg-listing.txt | head -30; echo "== mint-artwork"; cat sq/usr/share/verseos/mint-artwork-listing.txt | head -40; (xvfb-run -a bash -c 'sudo mount --bind /tmp/.X11-unix sq/tmp/.X11-unix 2>/dev/null; sudo chroot sq env DISPLAY=$DISPLAY HOME=/root WINEDLLOVERRIDES="mscoree,mshtml=" timeout 140 wine cmd /c "echo wine-works"' 2>&1 | tail -8); } > $W/shots/fs-checks.txt 2>&1
cp $W/qemu-*.log $W/serial-*.log $W/shots/ 2>/dev/null
mkdir -p $GITHUB_WORKSPACE/out-shots; cp -r $W/shots/* $GITHUB_WORKSPACE/out-shots/
