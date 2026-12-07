if [[ -n ${DBUS_SESSION_BUS_ADDRESS:-} && -n ${WAYLAND_DISPLAY:-${DISPLAY:-}} ]] &&
    command -v gsettings >/dev/null 2>&1 &&
    [[ $(gsettings get org.gtk.gtk4.Settings.FileChooser show-hidden 2>/dev/null) == false ]]; then
    gsettings set org.gtk.gtk4.Settings.FileChooser show-hidden true
fi
