# VerseOS
VerseOS 1.0: Linux Mint 22.3 Xfce remastered with VerseOS branding (boot splash, GRUB, login, theme, Windows-11-style centered taskbar, Win11-inspired icons) and Wine preinstalled so .exe files open on double click.

Build: Actions tab, "Build VerseOS ISO", Run workflow. Output: ISO in parts (verseos-1.0.iso.part00, part01...) in the run artifacts. Join: `cat verseos-1.0.iso.part* > verseos-1.0.iso`, check with the .sha256 file, write to USB with balenaEtcher or Rufus.

Status: first version, never booted by a human.
