#!/usr/bin/env bash
# Runs at image build time: menu entries, desktop icons and the default browser.
set -ex

shortcut() {
    cat > "/usr/share/applications/$1.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=$2
Comment=$3
Exec=$4
Icon=$5
Terminal=false
Categories=Graphics;3DGraphics;
DESKTOP
    cp "/usr/share/applications/$1.desktop" "$HOME/Desktop/"
    chmod +x "$HOME/Desktop/$1.desktop"
}

shortcut humanoit "Humanoit" "Shape, dress and animate 3D characters" \
    /opt/humanoit/scripts/humanoit.sh /opt/humanoit/scripts/humanoit.svg
shortcut figure-blender "Blender" "Animate, render or prepare a character for printing" \
    "/opt/figure/scripts/figure_blender.sh %f" /opt/figure/blender/blender.svg
echo "MimeType=application/x-blender;" | tee -a /usr/share/applications/figure-blender.desktop \
    >> "$HOME/Desktop/figure-blender.desktop"
shortcut claude-code "Claude Code" "Ask Claude to work on the character in Humanoit" \
    /opt/humanoit/scripts/claude_terminal.sh utilities-terminal
shortcut humanoit-motion "Set up text to motion" "Install the full motion model (optional, large)" \
    "xfce4-terminal --title=Motion -x /opt/humanoit/scripts/setup_motion.sh" media-playback-start

# Image viewer and editor
cp /usr/share/applications/org.nomacs.ImageLounge.desktop /usr/share/applications/gimp.desktop "$HOME/Desktop/"
chmod +x "$HOME/Desktop/org.nomacs.ImageLounge.desktop" "$HOME/Desktop/gimp.desktop"
# Skip its language prompt, which hides the first picture opened
mkdir -p "$HOME/.config/nomacs"
cat > "$HOME/.config/nomacs/Image Lounge.conf" <<'NOMACS'
[General]
firstTime=false

[AppSettings]
firstTime.nomacs.3=false
NOMACS

# Links Claude Code gives (such as sign-in) go to Chrome, images to nomacs
mkdir -p "$HOME/.config"
cat > "$HOME/.config/mimeapps.list" <<'MIME'
[Default Applications]
x-scheme-handler/http=google-chrome.desktop
x-scheme-handler/https=google-chrome.desktop
text/html=google-chrome.desktop
application/x-blender=figure-blender.desktop
image/png=org.nomacs.ImageLounge.desktop
image/jpeg=org.nomacs.ImageLounge.desktop
image/webp=org.nomacs.ImageLounge.desktop
image/gif=org.nomacs.ImageLounge.desktop
image/bmp=org.nomacs.ImageLounge.desktop
image/tiff=org.nomacs.ImageLounge.desktop
MIME
