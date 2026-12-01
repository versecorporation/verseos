#!/bin/bash
# Remaster Linux Mint 22.3 Xfce into VerseOS. Meant for a GitHub Actions ubuntu-24.04 runner.
set -ex
REPO="$(cd "$(dirname "$0")/.." && pwd)"
W=$HOME/verseos-work; mkdir -p $W; cd $W
MIRROR=https://mirrors.kernel.org/linuxmint/stable/22.3
ISO=linuxmint-22.3-xfce-64bit.iso
SHA=45a835b5dddaf40e84d776549e0b19b3fbd49673b6cc6434ebddbfcd217df776
sudo apt-get update; sudo apt-get install -y squashfs-tools xorriso rsync aria2 imagemagick
aria2c -x8 -s8 -o $ISO $MIRROR/$ISO
echo "$SHA  $ISO" | sha256sum -c -
mkdir mnt iso; sudo mount -o loop,ro $ISO mnt
rsync -a --exclude=/casper/filesystem.squashfs mnt/ iso/
chmod -R u+w iso
sudo unsquashfs -d sq mnt/casper/filesystem.squashfs
sudo umount mnt; rm $ISO
# chroot
sudo mkdir -p sq/tmp/verseos; sudo cp -r $REPO/branding $REPO/overlay sq/tmp/verseos/
sudo cp $REPO/build/inchroot.sh sq/tmp/inchroot.sh
sudo mount --bind /dev sq/dev; sudo mount -t proc proc sq/proc; sudo mount -t sysfs sys sq/sys; sudo mount -t devpts devpts sq/dev/pts
sudo cp /etc/resolv.conf sq/etc/resolv.conf
sudo chroot sq bash /tmp/inchroot.sh
sleep 3; for m in sq/dev/pts sq/dev sq/proc sq/sys; do sudo umount -l $m || true; done; sleep 2
# new initrd with Plymouth theme (live boot uses casper/initrd.lz)
KV=$(ls sq/boot/vmlinuz-* | sort -V | tail -1 | sed 's|.*/vmlinuz-||')
ls -la iso/casper
sudo cp sq/boot/initrd.img-$KV iso/casper/initrd.lz
sudo cp sq/boot/vmlinuz-$KV iso/casper/vmlinuz
# squashfs
sudo chroot sq dpkg-query -W --showformat='${Package} ${Version}\n' | sudo tee iso/casper/filesystem.manifest >/dev/null
sudo du -sx --block-size=1 sq | cut -f1 | sudo tee iso/casper/filesystem.size >/dev/null
sudo mksquashfs sq iso/casper/filesystem.squashfs -comp xz -b 1M -noappend
sudo rm -rf sq
# boot menus: rename + images
cd iso
find . -maxdepth 3 -type f \( -name '*.cfg' -o -name '*.txt' \) -not -path './casper/*' -exec sed -i 's/Linux Mint [0-9.]* /VerseOS MKI 0.0.1 Insider Program /g; s/Linux Mint/VerseOS/g' {} + || true
find . -maxdepth 4 -type f \( -iname 'background*.png' -o -iname 'splash*.png' -o -iname 'grub*.png' \) -print | while read f; do
  echo "replacing $f"; dim=$(identify -format "%wx%h" "$f" 2>/dev/null || echo 1920x1080); convert $REPO/branding/assets/grub-background.png -resize "${dim}!" "$f" || cp $REPO/branding/assets/grub-background.png "$f"; done
# quiet graphical boot: hide kernel/boot text behind the splash
for f in boot/grub/grub.cfg boot/grub/loopback.cfg isolinux/isolinux.cfg isolinux/txt.cfg isolinux/grub.cfg; do
  [ -f "$f" ] || continue
  chmod u+w "$f"
  sed -i -E '/(vmlinuz|linux )/ { /quiet/! s#(vmlinuz[^ ]*)#\1 quiet#; /splash/! s#quiet#quiet splash#; s#quiet splash#quiet splash loglevel=0 vt.global_cursor_default=0 plymouth.ignore-serial-consoles#; s# splash splash# splash#g; }' "$f"
done
echo "== cmdlines"; grep -rhE 'vmlinuz' boot/grub/grub.cfg isolinux/*.cfg 2>/dev/null | head -8 || true
find . -type f -not -name md5sum.txt -not -path './isolinux/*' -not -path './boot/grub/*' -print0 | xargs -0 md5sum > md5sum.txt || true
cd ..
# rebuild ISO reusing original boot records
aria2c -x8 -s8 -o orig.iso $MIRROR/$ISO
xorriso -indev orig.iso -outdev verseos-1.0.iso -boot_image any replay -overwrite on \
  -map iso/casper /casper -map iso/md5sum.txt /md5sum.txt -map iso/boot /boot -map iso/isolinux /isolinux -commit
rm orig.iso
sha256sum verseos-1.0.iso | tee verseos-1.0.iso.sha256
ls -la verseos-1.0.iso
mkdir -p $REPO/out; cp verseos-1.0.iso.sha256 $REPO/out/
split -b 1900M -d verseos-1.0.iso $REPO/out/verseos-1.0.iso.part
ls -la $REPO/out
