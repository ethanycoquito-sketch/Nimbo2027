#!/bin/bash
# Nimbo 2027 Edition v2. Ejecutar en Debian 13 amd64 o desde el workflow de GitHub: sudo bash construir-nimbo.sh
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
  --bootappend-live "boot=live components quiet splash locales=es_ES.UTF-8 keyboard-layouts=es hostname=nimbo username=nimbo user-fullname=Nimbo"
mkdir -p config/package-lists config/hooks/normal

printf '%s\n' xorg xfce4 xfce4-terminal xfce4-whiskermenu-plugin xfce4-pulseaudio-plugin \
  xfce4-screenshooter lightdm network-manager-gnome pipewire-audio pavucontrol \
  thunar-archive-plugin file-roller mousepad ristretto evince mpv gvfs-backends sudo \
  plymouth plymouth-themes librsvg2-bin fonts-inter fonts-dejavu-core papirus-icon-theme \
  x11-xserver-utils xdg-user-dirs plank zram-tools earlyoom \
  locales keyboard-configuration console-setup wget gnupg ca-certificates \
  calamares calamares-settings-debian grub-efi-amd64-bin grub-pc-bin efibootmgr \
  firmware-linux firmware-iwlwifi firmware-realtek firmware-atheros firmware-sof-signed \
  > config/package-lists/nimbo.list.chroot

cat > config/hooks/normal/9000-nimbo.hook.chroot <<'HOOK'
#!/bin/sh
set -e
export DEBIAN_FRONTEND=noninteractive

# Navegadores: Chrome desde Google; Edge desde Microsoft (si falla, la ISO sale sin Edge)
apt-get update
wget -qO /tmp/chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
apt-get install -y /tmp/chrome.deb
rm -f /tmp/chrome.deb
for k in microsoft microsoft-2025; do wget -qO- https://packages.microsoft.com/keys/$k.asc | gpg --dearmor; done > /usr/share/keyrings/nimbo-edge.gpg || true
echo 'deb [arch=amd64 signed-by=/usr/share/keyrings/nimbo-edge.gpg] https://packages.microsoft.com/repos/edge stable main' > /etc/apt/sources.list.d/nimbo-edge.list
apt-get update && apt-get install -y microsoft-edge-stable || echo "AVISO: no se pudo instalar Edge"
rm -f /etc/apt/sources.list.d/nimbo-edge.list

# Nombres: Nimbo en vez de Debian (sistema, instalador y accesos)
sed -i 's/^PRETTY_NAME=.*/PRETTY_NAME="Nimbo 2027 Edition"/' /usr/lib/os-release
grep -rl "Instalar Debian" /usr/share/applications /etc/skel /etc/calamares 2>/dev/null | xargs -r sed -i 's/Instalar Debian/Instalar Nimbo/g' || true
for f in /etc/calamares/branding/*/branding.desc /usr/share/calamares/branding/*/branding.desc; do
  [ -f "$f" ] && sed -i 's/Debian/Nimbo/g' "$f"
done || true

# Identidad: icono, logo, fondo Aurora y arranque animado
W=/usr/share/nimbo
T=/usr/share/plymouth/themes/nimbo
mkdir -p $W $T /usr/share/backgrounds /usr/share/icons/hicolor/scalable/apps
NS='xmlns="http://www.w3.org/2000/svg"'
MARCA='<defs><radialGradient id="o" cx=".35" cy=".3" r=".8"><stop stop-color="#8ff6ff"/><stop offset=".5" stop-color="#178be0"/><stop offset="1" stop-color="#0a2f86"/></radialGradient></defs><circle cx="200" cy="110" r="100" fill="url(#o)"/><path d="M165 145a28 28 0 0 1 2-56 42 42 0 0 1 80-6 31 31 0 0 1 2 62z" fill="#fff"/><path d="M100 145q100 75 200-60" fill="none" stroke="#7be066" stroke-width="12" stroke-linecap="round"/><text x="200" y="285" text-anchor="middle" font-family="Inter, DejaVu Sans" font-size="76" font-weight="bold" fill="#fff">Nimbo</text><text x="200" y="330" text-anchor="middle" font-family="Inter, DejaVu Sans" font-size="34" fill="#fff">2027 Edition</text>'
echo "<svg $NS viewBox='0 0 400 345' width='360' height='310'>$MARCA</svg>" | rsvg-convert -o $T/logo.png
echo "<svg $NS viewBox='95 5 210 210'>$MARCA</svg>" > /usr/share/icons/hicolor/scalable/apps/nimbo.svg
gtk-update-icon-cache -q /usr/share/icons/hicolor 2>/dev/null || true
echo "<svg $NS width='120' height='120'><defs><radialGradient id='g' cx='.35' cy='.3' r='.7'><stop offset='0' stop-color='#fff' stop-opacity='.95'/><stop offset='.6' stop-color='#bff4ff' stop-opacity='.25'/><stop offset='1' stop-color='#7fd4ff' stop-opacity='.7'/></radialGradient></defs><circle cx='60' cy='60' r='56' fill='url(#g)'/></svg>" | rsvg-convert -o $T/bubble.png
echo "<svg $NS width='18' height='18'><circle cx='9' cy='9' r='8' fill='#9fe8ff'/></svg>" | rsvg-convert -o $T/dot.png
cat > $W/fondo.svg <<EOF
<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="1080" viewBox="0 0 1920 1080">
<defs>
<linearGradient id="c" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#050b24"/><stop offset=".55" stop-color="#1c1a6e"/><stop offset="1" stop-color="#0b6fa8"/></linearGradient>
<linearGradient id="au" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#5fffd0" stop-opacity="0"/><stop offset=".5" stop-color="#5fffd0" stop-opacity=".75"/><stop offset="1" stop-color="#8ab4ff" stop-opacity="0"/></linearGradient>
<filter id="bl" x="-20%" y="-50%" width="140%" height="200%"><feGaussianBlur stdDeviation="26"/></filter>
<radialGradient id="glass" cx=".3" cy=".3" r=".8"><stop offset="0" stop-color="#fff" stop-opacity=".85"/><stop offset=".5" stop-color="#fff" stop-opacity=".08"/><stop offset="1" stop-color="#fff" stop-opacity=".35"/></radialGradient>
</defs>
<rect width="1920" height="1080" fill="url(#c)"/>
<g filter="url(#bl)">
<path d="M-100 640C300 430 600 780 980 570S1600 400 2020 580V720C1600 560 1320 860 960 700S360 720-100 860Z" fill="url(#au)"/>
<path d="M-100 820C420 620 760 920 1120 720S1700 580 2020 780V880C1700 740 1400 1000 1040 860S380 900-100 1000Z" fill="#7be066" opacity=".3"/>
</g>
<g fill="url(#glass)"><circle cx="1600" cy="230" r="120"/><circle cx="300" cy="740" r="90"/><circle cx="1760" cy="700" r="50"/><circle cx="430" cy="190" r="36"/></g>
<g transform="translate(760 200)">$MARCA</g>
</svg>
EOF
rsvg-convert $W/fondo.svg -o /usr/share/backgrounds/nimbo.png

cat > $T/nimbo.plymouth <<'EOF'
[Plymouth Theme]
Name=Nimbo
Description=Arranque animado de Nimbo 2027
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/nimbo
ScriptFile=/usr/share/plymouth/themes/nimbo/nimbo.script
EOF
cat > $T/nimbo.script <<'EOF'
Window.SetBackgroundTopColor(0.02, 0.05, 0.16);
Window.SetBackgroundBottomColor(0.04, 0.3, 0.55);
W = Window.GetWidth();
H = Window.GetHeight();
logo.img = Image("logo.png");
logo.sprite = Sprite(logo.img);
logo.x = Window.GetX() + W / 2 - logo.img.GetWidth() / 2;
logo.y = Window.GetY() + H / 2 - logo.img.GetHeight() / 2 - 40;
logo.sprite.SetX(logo.x);
logo.sprite.SetOpacity(0);
bub = Image("bubble.png");
for (i = 0; i < 10; i++) {
  bubbles[i] = Sprite(bub);
}
dot = Image("dot.png");
for (i = 0; i < 5; i++) {
  dots[i] = Sprite(dot);
  dots[i].SetX(Window.GetX() + W / 2 - 81 + i * 36);
  dots[i].SetY(Window.GetY() + H / 2 + logo.img.GetHeight() / 2);
}
t = 0;
fun refresh() {
  global.t++;
  a = global.t / 70;
  if (a > 1) a = 1;
  logo.sprite.SetOpacity(a);
  logo.sprite.SetY(logo.y + (1 - a) * 40 + Math.Sin(global.t / 40) * 5);
  for (i = 0; i < 10; i++) {
    bubbles[i].SetX(Window.GetX() + W * (i + 0.5) / 10 + Math.Sin(global.t / 45 + i) * 26);
    bubbles[i].SetY(Window.GetY() + H * (0.5 + 0.38 * Math.Sin(i * 2.3)) + Math.Cos(global.t / 38 + i) * 20);
    bubbles[i].SetOpacity((0.12 + 0.3 * Math.Abs(Math.Sin(global.t / 60 + i))) * a);
  }
  for (i = 0; i < 5; i++) {
    dots[i].SetOpacity(0.2 + 0.8 * Math.Abs(Math.Sin(global.t / 15 - i * 0.6)));
  }
}
Plymouth.SetRefreshFunction(refresh);
EOF
plymouth-set-default-theme -R nimbo

# Escritorio: tipografía, iconos, compositor, dock animado y accesos
S=/etc/skel
X=$S/.config/xfce4/xfconf/xfce-perchannel-xml
mkdir -p $X $S/.config/autostart $S/.config/plank/dock1/launchers $S/Escritorio
echo 'XDG_DESKTOP_DIR="$HOME/Escritorio"' > $S/.config/user-dirs.dirs
cat > $X/xsettings.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xsettings" version="1.0">
 <property name="Net" type="empty">
  <property name="ThemeName" type="string" value="Adwaita-dark"/>
  <property name="IconThemeName" type="string" value="Papirus-Dark"/>
 </property>
 <property name="Gtk" type="empty">
  <property name="FontName" type="string" value="Inter 10"/>
 </property>
</channel>
EOF
cat > $X/xfwm4.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfwm4" version="1.0">
 <property name="general" type="empty">
  <property name="use_compositing" type="bool" value="true"/>
  <property name="show_frame_shadow" type="bool" value="true"/>
  <property name="show_popup_shadow" type="bool" value="true"/>
 </property>
</channel>
EOF
cat > $X/xfce4-desktop.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-desktop" version="1.0">
 <property name="desktop-icons" type="empty">
  <property name="icon-size" type="uint" value="56"/>
 </property>
</channel>
EOF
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
    <value type="double" value="0.04"/><value type="double" value="0.08"/><value type="double" value="0.2"/><value type="double" value="0.72"/>
   </property>
   <property name="plugin-ids" type="array">
    <value type="int" value="1"/><value type="int" value="2"/><value type="int" value="3"/><value type="int" value="4"/><value type="int" value="5"/><value type="int" value="6"/>
   </property>
  </property>
 </property>
 <property name="plugins" type="empty">
  <property name="plugin-1" type="string" value="whiskermenu">
   <property name="button-icon" type="string" value="/usr/share/icons/hicolor/scalable/apps/nimbo.svg"/>
   <property name="show-button-title" type="bool" value="false"/>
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

lanzador() { printf '[Desktop Entry]\nType=Application\nName=%s\nExec=%s\nIcon=%s\nTerminal=false\n' "$1" "$2" "$3" > "$4"; }
lanzador 'Microsoft 365' 'google-chrome-stable --app=https://www.office.com' applications-office /usr/share/applications/nimbo-microsoft365.desktop
lanzador Ajustes xfce4-settings-manager preferences-system /usr/share/applications/nimbo-ajustes.desktop
cp /usr/share/applications/nimbo-*.desktop $S/Escritorio/
cp /usr/share/applications/google-chrome.desktop $S/Escritorio/
[ ! -f /usr/share/applications/microsoft-edge.desktop ] || cp /usr/share/applications/microsoft-edge.desktop $S/Escritorio/
chmod +x $S/Escritorio/*.desktop

i=0
for a in google-chrome microsoft-edge thunar nimbo-microsoft365 nimbo-ajustes; do
  i=$((i+1))
  if [ -f /usr/share/applications/$a.desktop ]; then
    printf '[PlankDockItemPreferences]\nLauncher=file:///usr/share/applications/%s.desktop\n' "$a" > $S/.config/plank/dock1/launchers/$i-$a.dockitem
  fi
done
printf '[Desktop Entry]\nType=Application\nName=Dock Nimbo\nExec=plank\nX-GNOME-Autostart-enabled=true\n' > $S/.config/autostart/plank.desktop

cat > /usr/local/bin/nimbo-fondo <<'EOF'
#!/bin/sh
[ -e "$HOME/.config/nimbo-fondo" ] && exit 0
for i in $(seq 1 30); do pgrep -x xfdesktop >/dev/null && break; sleep 0.5; done
sleep 1
for m in $(xrandr | awk '/ connected/{print $1}'); do
  xfconf-query -c xfce4-desktop -p "/backdrop/screen0/monitor$m/workspace0/last-image" -n -t string -s /usr/share/backgrounds/nimbo.png
  xfconf-query -c xfce4-desktop -p "/backdrop/screen0/monitor$m/workspace0/image-style" -n -t int -s 5
done
touch "$HOME/.config/nimbo-fondo"
EOF
chmod +x /usr/local/bin/nimbo-fondo
lanzador 'Fondo Nimbo' /usr/local/bin/nimbo-fondo preferences-desktop-wallpaper $S/.config/autostart/nimbo-fondo.desktop

# Segunda vida: memoria comprimida y protección frente a bloqueos por falta de RAM
printf 'ALGO=lz4\nPERCENT=50\n' > /etc/default/zramswap
HOOK
chmod +x config/hooks/normal/9000-nimbo.hook.chroot

cat > config/hooks/normal/9500-nimbo.hook.binary <<'HOOK'
#!/bin/sh
# Cambia el texto de Debian en los menús de arranque de la ISO
for f in binary/boot/grub/*.cfg binary/isolinux/*.cfg binary/isolinux/*.txt; do
  [ -f "$f" ] && sed -i 's/Debian GNU\/Linux/Nimbo 2027 Edition/g; s/Debian Live/Nimbo Live/g' "$f"
done
exit 0
HOOK
chmod +x config/hooks/normal/9500-nimbo.hook.binary

lb build
[ -f live-image-amd64.hybrid.iso ] || { echo "La construcción ha fallado"; exit 1; }
cp live-image-amd64.hybrid.iso "$SALIDA/nimbo-2027.iso"
echo "Lista: $SALIDA/nimbo-2027.iso"
