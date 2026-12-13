#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

pkg update -y
pkg install -y x11-repo
pkg install -y \
  python git curl \
  xorg-server-xvfb xorg-xauth xorg-xdpyinfo xorg-setxkbmap \
  xorg-xrdb xorg-xsetroot xkeyboard-config \
  openbox aterm \
  libx11 libxext libxcomposite libxdamage libxfixes libxrandr \
  libxtst libxi libxres libxkbfile libxcursor \
  glib gtk3 xorgproto pygobject lz4 xxhash \
  python-pillow python-cryptography
