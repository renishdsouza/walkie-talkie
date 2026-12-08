
#!/data/data/com.termux/files/usr/bin/bash

set -Eeuo pipefail

# ==========================================
# Walkie-Talkie Termux Installer
# https://github.com/renishdsouza/walkie-talkie
# ==========================================

APP_NAME="Walkie-Talkie"
REPO="renishdsouza/walkie-talkie"

# Current published release
RELEASE_TAG="v0.1.0"
JAR_NAME="walkie-server-0.1.0.jar"

DOWNLOAD_URL="https://github.com/${REPO}/releases/download/${RELEASE_TAG}/${JAR_NAME}"
INSTALLER_URL="https://raw.githubusercontent.com/${REPO}/main/scripts/install.sh"

APP_DIR="$HOME/.walkie-talkie"
JAR="$APP_DIR/walkie-server.jar"
INSTALLER="$APP_DIR/install.sh"

log() {
    printf '\033[1;32m[WALKIE]\033[0m %s\n' "$1"
}

error() {
    printf '\033[1;31m[ERROR]\033[0m %s\n' "$1" >&2
    exit 1
}

# Verify Termux environment
if [[ -z "${PREFIX:-}" || ! -d "$PREFIX" ]]; then
    error "This installer is intended for Termux."
fi

LAUNCHER="$PREFIX/bin/walkie-talkie"

mkdir -p "$APP_DIR"

TEMP_JAR="$JAR.tmp"
TEMP_INSTALLER="$INSTALLER.tmp"

trap 'rm -f "$TEMP_JAR" "$TEMP_INSTALLER"' EXIT

# Install dependencies
log "Updating package repositories..."
pkg update -y

log "Installing dependencies..."
pkg install -y openjdk-25 curl

# Verify Java
command -v java >/dev/null || error "Java installation failed."

log "Java version:"
java -version

# Download executable
log "Downloading Walkie-Talkie ${RELEASE_TAG}..."

curl --fail --location \
     --silent --show-error \
     --retry 3 \
     "$DOWNLOAD_URL" \
     --output "$TEMP_JAR" \
    || error "Download failed. Check the GitHub release and internet connection."

# Validate downloaded JAR
if ! jar tf "$TEMP_JAR" >/dev/null 2>&1; then
    error "Downloaded file is not a valid JAR."
fi

# Replace existing installation only after validation
mv "$TEMP_JAR" "$JAR"

log "Executable installed successfully."

# Save the latest installer for future updates
log "Saving installer..."

if curl --fail --location \
        --silent --show-error \
        --retry 3 \
        "$INSTALLER_URL" \
        --output "$TEMP_INSTALLER"; then

    chmod +x "$TEMP_INSTALLER"
    mv "$TEMP_INSTALLER" "$INSTALLER"
    log "Update installer saved."
else
    log "WARNING: Could not save update installer."
fi

# Create permanent launcher
cat > "$LAUNCHER" <<'LAUNCHER_EOF'
#!/data/data/com.termux/files/usr/bin/bash

set -Eeuo pipefail

APP_DIR="$HOME/.walkie-talkie"
JAR="$APP_DIR/walkie-server.jar"
INSTALLER="$APP_DIR/install.sh"

case "${1:-}" in
    update)
        if [[ ! -f "$INSTALLER" ]]; then
            echo "Installer missing. Run the installation command again."
            exit 1
        fi

        exec bash "$INSTALLER" --no-launch
        ;;

    help|--help|-h)
        echo "Walkie-Talkie"
        echo
        echo "Usage:"
        echo "  walkie-talkie          Start server"
        echo "  walkie-talkie update   Update server"
        echo "  walkie-talkie help     Show help"
        exit 0
        ;;
esac

if [[ ! -f "$JAR" ]]; then
    echo "Server JAR missing. Run the installer again."
    exit 1
fi

exec java -jar "$JAR" "$@"
LAUNCHER_EOF

chmod +x "$LAUNCHER"

log "Installation complete!"

# Launch unless explicitly disabled
if [[ "${1:-}" != "--no-launch" ]]; then
    echo
    log "Starting $APP_NAME..."
    exec "$LAUNCHER"
fi

