#!/bin/bash
set -e

# Default file associations on Windows. Counterpart of macos/setup/tweak/duti.sh.
# Windows manages associations through `ftype` and `assoc`, and via DISM's
# DefaultAssociations.xml. For GUI apps, the first launch or Settings > Apps >
# Default apps is the canonical route. This tweak sets common associations via
# registry for apps that the winget phase installed.

# Set VLC as default for video files (when installed)
if command -v vlc &>/dev/null || [ -f "/c/Program Files/VideoLAN/VLC/vlc.exe" ]; then
    VLC="/c/Program Files/VideoLAN/VLC/vlc.exe"
    for ext in .mp4 .mkv .avi .mov .webm .flv .wmv .m4v .mpg .mpeg .3gp .ts .vob .ogv .m2ts; do
        # Create ProgId for VLC if not present
        reg add "HKCR\Applications\vlc.exe\SupportedTypes" /v "$ext" /f >/dev/null 2>&1 || true
    done
    echo "✅ default-apps: VLC registered for common video types."
fi

# Set Mozilla Thunderbird as default for mailto: (when installed)
if [ -f "/c/Program Files/Mozilla Thunderbird/thunderbird.exe" ]; then
    reg add "HKCU\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\mailto\UserChoice" \
        /v ProgId /t REG_SZ /d "Thunderbird.Url.mailto" /f >/dev/null 2>&1 || true
    echo "✅ default-apps: Thunderbird registered for mailto:."
fi

# Set Vivaldi as default browser (when installed)
if [ -f "$LOCALAPPDATA/Vivaldi/Application/vivaldi.exe" ] || [ -f "/c/Program Files/Vivaldi/Application/vivaldi.exe" ]; then
    # Vivaldi registers its own ProgIds during install; this just sets the user choice.
    reg add "HKCU\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\http\UserChoice" \
        /v ProgId /t REG_SZ /d "VivaldiHTM" /f >/dev/null 2>&1 || true
    reg add "HKCU\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\https\UserChoice" \
        /v ProgId /t REG_SZ /d "VivaldiHTM" /f >/dev/null 2>&1 || true
    echo "✅ default-apps: Vivaldi registered for http/https."
fi

echo "✅ default-apps: file associations set."