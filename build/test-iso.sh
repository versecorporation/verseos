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
  qemu-system-x86_64 $KVM -m 4096 -smp 2 -cdrom verseos.iso -boot d -vga std -device qemu-xhci -device usb-tablet -display none -monitor unix:$MON,server,nowait -no-reboot "$@" >$W/qemu-$n.log 2>&1 &
  QP=$!
  sleep 15; shot $n-01-bootmenu
  key ret
  for t in 20 40 60 90; do sleep 20; shot $n-02-t$t; done
  # whisker menu, then close and open terminal
  echo "mouse_move 384 32070" | socat - UNIX-CONNECT:$MON >/dev/null; sleep 1; echo "mouse_button 1" | socat - UNIX-CONNECT:$MON >/dev/null; sleep 1; echo "mouse_button 0" | socat - UNIX-CONNECT:$MON >/dev/null; sleep 5; shot $n-03-startmenu
  key esc; sleep 2
  echo "mouse_move 2000 32070" | socat - UNIX-CONNECT:$MON >/dev/null; sleep 1; echo "mouse_button 1" | socat - UNIX-CONNECT:$MON >/dev/null; sleep 1; echo "mouse_button 0" | socat - UNIX-CONNECT:$MON >/dev/null; sleep 5; shot $n-04-filemanager
  kill $QP 2>/dev/null; sleep 2
}
boot bios
boot uefi -bios /usr/share/OVMF/OVMF_CODE_4M.fd 2>/dev/null || true
# filesystem checks
mkdir -p mnt sq; sudo mount -o loop,ro verseos.iso mnt
{ echo "== iso tree"; ls mnt mnt/boot/grub 2>&1; echo "== grub.cfg head"; sed -n 1,40p mnt/boot/grub/grub.cfg; echo "== isolinux cfg"; ls mnt/isolinux; grep -ri "mint" mnt/boot/grub/*.cfg mnt/isolinux/*.cfg | head -20; } > $W/shots/iso-info.txt 2>&1
sudo unsquashfs -d sq mnt/casper/filesystem.squashfs >/dev/null 2>&1
sudo mkdir -p sq/tmp/.X11-unix; sudo mount --bind /dev sq/dev; sudo mount -t proc proc sq/proc
{ echo "== os-release"; cat sq/etc/os-release; echo "== wine"; sudo chroot sq wine --version; sudo chroot sq bash -c 'xdg-mime query default application/x-ms-dos-executable; ls /usr/share/icons | head -30; ls /etc/skel/.config/xfce4/xfconf/xfce4-perchannel-xml'; echo "== wine run"; cat sq/usr/share/verseos/xdg-listing.txt | head -30; (xvfb-run -a bash -c 'sudo mount --bind /tmp/.X11-unix sq/tmp/.X11-unix 2>/dev/null; sudo chroot sq env DISPLAY=$DISPLAY HOME=/root WINEDLLOVERRIDES="mscoree,mshtml=" timeout 140 wine cmd /c "echo wine-works"' 2>&1 | tail -8); } > $W/shots/fs-checks.txt 2>&1
cp $W/qemu-*.log $W/shots/ 2>/dev/null
mkdir -p $GITHUB_WORKSPACE/out-shots; cp -r $W/shots/* $GITHUB_WORKSPACE/out-shots/
