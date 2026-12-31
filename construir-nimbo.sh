#!/bin/bash
# Nimbo 2027 Edition. Ejecutar en Debian 13 de 64 bits:  sudo bash construir-nimbo.sh
set -e
[ "$(id -u)" = 0 ] || { echo "Ejecútalo con sudo"; exit 1; }
. /etc/os-release
[ "$VERSION_CODENAME" = trixie ] && [ "$(dpkg --print-architecture)" = amd64 ] || { echo "Necesitas Debian 13 de 64 bits"; exit 1; }
SALIDA=$(pwd)
apt-get update
apt-get install -y live-build
mkdir -p /root/nimbo && cd /root/nimbo
lb clean --purge >/dev/null 2>&1 || true
rm -rf config
lb config --distribution trixie \
  --archive-areas "main contrib non-free non-free-firmware" \
  --iso-application "Nimbo 2027 Edition" --iso-volume NIMBO2027 \
  --bootappend-live "boot=live components quiet splash locales=es_ES.UTF-8 keyboard-layouts=es hostname=nimbo username=nimbo"
mkdir -p config/package-lists config/hooks/normal

printf '%s\n' xorg xfce4 xfce4-terminal xfce4-whiskermenu-plugin xfce4-pulseaudio-plugin \
  xfce4-screenshooter lightdm network-manager-gnome pipewire-audio pavucontrol \
  thunar-archive-plugin file-roller mousepad ristretto gvfs-backends sudo \
  plymouth plymouth-themes librsvg2-bin fonts-dejavu-core x11-xserver-utils xdg-user-dirs \
  locales keyboard-configuration console-setup wget gnupg ca-certificates \
  calamares calamares-settings-debian grub-efi-amd64-bin grub-pc-bin efibootmgr \
  firmware-linux firmware-iwlwifi firmware-realtek firmware-atheros firmware-sof-signed \
  > config/package-lists/nimbo.list.chroot

cat > config/hooks/normal/9000-nimbo.hook.chroot <<'HOOK'
#!/bin/sh
set -e
export DEBIAN_FRONTEND=noninteractive

# Navegadores, descargados de sus servidores oficiales
apt-get update
wget -qO /tmp/chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
apt-get install -y /tmp/chrome.deb
rm /tmp/chrome.deb
for k in microsoft microsoft-2025; do wget -qO- https://packages.microsoft.com/keys/$k.asc | gpg --dearmor; done > /usr/share/keyrings/tmp-edge.gpg
echo 'deb [arch=amd64 signed-by=/usr/share/keyrings/tmp-edge.gpg] https://packages.microsoft.com/repos/edge stable main' > /etc/apt/sources.list.d/tmp-edge.list
apt-get update && apt-get install -y microsoft-edge-stable || echo "AVISO: no se pudo instalar Edge"
rm -f /etc/apt/sources.list.d/tmp-edge.list /usr/share/keyrings/tmp-edge.gpg

# Identidad propia: logo, fondo y arranque
sed -i 's/^PRETTY_NAME=.*/PRETTY_NAME="Nimbo 2027 Edition"/' /usr/lib/os-release
MARCA='<defs><radialGradient id="o" cx=".35" cy=".3" r=".8"><stop stop-color="#8ff6ff"/><stop offset=".5" stop-color="#178be0"/><stop offset="1" stop-color="#0a2f86"/></radialGradient></defs><circle cx="200" cy="110" r="100" fill="url(#o)"/><path d="M165 145a28 28 0 0 1 2-56 42 42 0 0 1 80-6 31 31 0 0 1 2 62z" fill="#fff"/><path d="M100 145q100 75 200-60" fill="none" stroke="#7be066" stroke-width="12" stroke-linecap="round"/><text x="200" y="285" text-anchor="middle" font-family="DejaVu Sans" font-size="76" font-weight="bold" fill="#fff">Nimbo</text><text x="200" y="330" text-anchor="middle" font-family="DejaVu Sans" font-size="34" fill="#fff">2027 Edition</text>'
NS='xmlns="http://www.w3.org/2000/svg"'
W=/usr/share/nimbo
T=/usr/share/plymouth/themes/nimbo
mkdir -p $W $T /usr/share/backgrounds /usr/share/icons/hicolor/scalable/apps
echo "<svg $NS viewBox='0 0 400 345' width='360' height='310'>$MARCA</svg>" | rsvg-convert -o $T/logo.png
echo "<svg $NS viewBox='95 5 210 210'>$MARCA</svg>" > /usr/share/icons/hicolor/scalable/apps/nimbo.svg
echo "<svg $NS width='18' height='18'><circle cx='9' cy='9' r='8' fill='#9fe8ff'/></svg>" | rsvg-convert -o $T/dot.png
cat > $W/fondo.svg <<EOF
<svg $NS width="1920" height="1080">
<defs><linearGradient id="c" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#0a55c4"/><stop offset=".65" stop-color="#6ed6ff"/><stop offset="1" stop-color="#e6fdff"/></linearGradient>
<radialGradient id="b" cx=".3" cy=".3"><stop stop-color="#fff" stop-opacity=".9"/><stop offset=".45" stop-color="#fff" stop-opacity=".1"/><stop offset="1" stop-color="#fff" stop-opacity=".55"/></radialGradient></defs>
<rect width="1920" height="1080" fill="url(#c)"/>
<path d="M0 850Q480 700 960 850T1920 800V1080H0Z" fill="#43d17a" opacity=".8"/>
<path d="M0 950Q600 800 1200 960T1920 920V1080H0Z" fill="#0a9bd6" opacity=".9"/>
<g fill="url(#b)"><circle cx="1600" cy="230" r="120"/><circle cx="260" cy="700" r="80"/><circle cx="1750" cy="640" r="45"/><circle cx="420" cy="180" r="35"/></g>
<g transform="translate(760 200)">$MARCA</g>
</svg>
EOF
rsvg-convert $W/fondo.svg -o /usr/share/backgrounds/nimbo.png

cat > $T/nimbo.plymouth <<'EOF'
[Plymouth Theme]
Name=Nimbo
Description=Arranque de Nimbo 2027
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/nimbo
ScriptFile=/usr/share/plymouth/themes/nimbo/nimbo.script
EOF
cat > $T/nimbo.script <<'EOF'
Window.SetBackgroundTopColor(0.02, 0.07, 0.2);
Window.SetBackgroundBottomColor(0.03, 0.22, 0.48);
logo.img = Image("logo.png");
logo.sprite = Sprite(logo.img);
logo.sprite.SetX(Window.GetX() + Window.GetWidth() / 2 - logo.img.GetWidth() / 2);
logo.sprite.SetY(Window.GetY() + Window.GetHeight() / 2 - logo.img.GetHeight() / 2 - 40);
dot = Image("dot.png");
for (i = 0; i < 5; i++) {
  dots[i] = Sprite(dot);
  dots[i].SetX(Window.GetX() + Window.GetWidth() / 2 - 81 + i * 36);
  dots[i].SetY(Window.GetY() + Window.GetHeight() / 2 + logo.img.GetHeight() / 2);
}
t = 0;
fun refresh() {
  global.t++;
  for (i = 0; i < 5; i++) dots[i].SetOpacity(0.2 + 0.8 * Math.Abs(Math.Sin(global.t / 15 - i * 0.6)));
}
Plymouth.SetRefreshFunction(refresh);
EOF
plymouth-set-default-theme -R nimbo

# Escritorio: barra, menú y accesos directos
S=/etc/skel
X=$S/.config/xfce4/xfconf/xfce-perchannel-xml
mkdir -p $X $S/.config/autostart $S/Escritorio
cat > $X/xfce4-panel.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-panel" version="1.0">
 <property name="configver" type="int" value="2"/>
 <property name="panels" type="array">
  <value type="int" value="1"/>
  <property name="panel-1" type="empty">
   <property name="position" type="string" value="p=8;x=0;y=0"/>
   <property name="length" type="uint" value="100"/>
   <property name="position-locked" type="bool" value="true"/>
   <property name="size" type="uint" value="40"/>
   <property name="background-style" type="uint" value="1"/>
   <property name="background-rgba" type="array">
    <value type="double" value="0.03"/><value type="double" value="0.2"/><value type="double" value="0.45"/><value type="double" value="0.9"/>
   </property>
   <property name="plugin-ids" type="array">
    <value type="int" value="1"/><value type="int" value="2"/><value type="int" value="3"/><value type="int" value="4"/><value type="int" value="5"/><value type="int" value="6"/>
   </property>
  </property>
 </property>
 <property name="plugins" type="empty">
  <property name="plugin-1" type="string" value="whiskermenu">
   <property name="button-title" type="string" value="Menú"/>
   <property name="show-button-title" type="bool" value="true"/>
   <property name="button-icon" type="string" value="nimbo"/>
  </property>
  <property name="plugin-2" type="string" value="tasklist"/>
  <property name="plugin-3" type="string" value="separator">
   <property name="expand" type="bool" value="true"/>
   <property name="style" type="uint" value="0"/>
  </property>
  <property name="plugin-4" type="string" value="systray"/>
  <property name="plugin-5" type="string" value="pulseaudio"/>
  <property name="plugin-6" type="string" value="clock"/>
 </property>
</channel>
EOF
echo 'XDG_DESKTOP_DIR="$HOME/Escritorio"' > $S/.config/user-dirs.dirs
lanzador() { printf '[Desktop Entry]\nType=Application\nName=%s\nExec=%s\nIcon=%s\n' "$1" "$2" "$3" > "$4"; }
lanzador 'Microsoft 365' 'google-chrome-stable --app=https://www.office.com' applications-office $S/Escritorio/microsoft365.desktop
lanzador Ajustes xfce4-settings-manager preferences-system $S/Escritorio/ajustes.desktop
cp /usr/share/applications/google-chrome.desktop $S/Escritorio/
[ ! -f /usr/share/applications/microsoft-edge.desktop ] || cp /usr/share/applications/microsoft-edge.desktop $S/Escritorio/
chmod +x $S/Escritorio/*.desktop

# Pone el fondo la primera vez; después se puede cambiar libremente
cat > /usr/local/bin/nimbo-fondo <<'EOF'
#!/bin/sh
[ -e "$HOME/.config/nimbo-fondo" ] && exit 0
sleep 5
for m in $(xrandr | awk '/ connected/{print $1}'); do
  xfconf-query -c xfce4-desktop -p "/backdrop/screen0/monitor$m/workspace0/last-image" -n -t string -s /usr/share/backgrounds/nimbo.png
done
touch "$HOME/.config/nimbo-fondo"
EOF
chmod +x /usr/local/bin/nimbo-fondo
lanzador 'Fondo Nimbo' /usr/local/bin/nimbo-fondo preferences-desktop-wallpaper $S/.config/autostart/nimbo-fondo.desktop
HOOK
chmod +x config/hooks/normal/9000-nimbo.hook.chroot

lb build
[ -f live-image-amd64.hybrid.iso ] || { echo "La construcción ha fallado"; exit 1; }
[ -d chroot/opt/microsoft/msedge ] || echo "AVISO: la ISO no incluye Edge"
cp live-image-amd64.hybrid.iso "$SALIDA/nimbo-2027.iso"
echo "Lista: $SALIDA/nimbo-2027.iso"
