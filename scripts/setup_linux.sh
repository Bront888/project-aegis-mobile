#!/usr/bin/env bash
set -Eeuo pipefail

# =====================================================
# Project Aegis Linux Setup
# Ubuntu (No sudo required)
# =====================================================

FLUTTER_VERSION="stable"
ANDROID_API="36"
JDK_VERSION="21"

DEV_DIR="$HOME/development"
PROJECT_DIR="$DEV_DIR/projects"
FLUTTER_DIR="$DEV_DIR/flutter"
SDK_DIR="$DEV_DIR/android-sdk"
JDK_DIR="$DEV_DIR/jdk"

log() {
    echo ""
    echo "=================================================="
    echo "$1"
    echo "=================================================="
}

append_if_missing() {
    grep -qxF "$1" ~/.zshrc || echo "$1" >> ~/.zshrc
}

reload_shell() {
    source ~/.zshrc
}

install_flutter() {

    log "Installing Flutter"

    mkdir -p "$DEV_DIR"

    if [ ! -d "$FLUTTER_DIR" ]; then
        git clone https://github.com/flutter/flutter.git -b "$FLUTTER_VERSION" "$FLUTTER_DIR"
    else
        echo "Flutter already installed."
    fi

    append_if_missing 'export PATH="$HOME/development/flutter/bin:$PATH"'

    reload_shell

    flutter --version
}

install_platform_tools() {

    log "Installing Android Platform Tools"

    mkdir -p "$SDK_DIR"

    if [ ! -d "$SDK_DIR/platform-tools" ]; then
        cd "$SDK_DIR"

        wget https://dl.google.com/android/repository/platform-tools-latest-linux.zip

        unzip -o platform-tools-latest-linux.zip
    else
        echo "Platform Tools already installed."
    fi

    append_if_missing 'export PATH="$HOME/development/android-sdk/platform-tools:$PATH"'

    reload_shell

    adb version
}

install_jdk() {

    log "Installing JDK"

    mkdir -p "$JDK_DIR"

    if ! command -v java >/dev/null 2>&1; then

        cd "$JDK_DIR"

        wget -O OpenJDK21.tar.gz \
        "https://api.adoptium.net/v3/binary/latest/21/ga/linux/x64/jdk/hotspot/normal/eclipse"

        tar -xzf OpenJDK21.tar.gz

        JDK_FOLDER=$(find . -maxdepth 1 -type d -name "jdk-21*" | head -n1)

        append_if_missing "export JAVA_HOME=\"$JDK_DIR/${JDK_FOLDER#./}\""
        append_if_missing 'export PATH="$JAVA_HOME/bin:$PATH"'

        reload_shell

    else
        echo "Java already installed."
    fi

    java --version
}

clone_project() {

    log "Cloning Project Aegis"

    mkdir -p "$PROJECT_DIR"

    cd "$PROJECT_DIR"

    if [ ! -d project-aegis-mobile ]; then
        git clone git@github.com:Bront888/project-aegis-mobile.git
    else
        echo "Repository already exists."
    fi

    cd project-aegis-mobile

    if [ ! -f pubspec.yaml ]; then
        flutter create .
    fi
}

verify_environment() {

    log "Verification"

    flutter doctor

    flutter devices

    adb devices
}

main() {

    install_flutter

    install_platform_tools

    install_jdk

    clone_project

    verify_environment

    echo ""
    echo "✅ Project Aegis environment ready."
}

main