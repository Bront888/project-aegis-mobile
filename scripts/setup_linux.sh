#!/usr/bin/env bash
set -Eeuo pipefail

# =====================================================
# Project Aegis Linux Setup
# Ubuntu (No sudo required)
# =====================================================

FLUTTER_VERSION="stable"
ANDROID_API="36"
ANDROID_BUILD_TOOLS="36.0.0"
JDK_VERSION="21"
ANDROID_CMDLINE_TOOLS_VERSION="14742923"

DEV_DIR="$HOME/development"
PROJECT_DIR="$DEV_DIR/projects"
FLUTTER_DIR="$DEV_DIR/flutter"
SDK_DIR="$DEV_DIR/android-sdk"
CMDLINE_TOOLS_DIR="$SDK_DIR/cmdline-tools/latest"
JDK_DIR="$DEV_DIR/jdk"

log() {
    echo ""
    echo "=================================================="
    echo "$1"
    echo "=================================================="
}

append_if_missing() {
    local line="$1"
    touch ~/.zshrc
    grep -qxF "$line" ~/.zshrc || echo "$line" >> ~/.zshrc
}

configure_android_environment() {
    export ANDROID_HOME="$SDK_DIR"
    export ANDROID_SDK_ROOT="$SDK_DIR"

    case ":$PATH:" in
        *":$CMDLINE_TOOLS_DIR/bin:"*) ;;
        *) export PATH="$CMDLINE_TOOLS_DIR/bin:$PATH" ;;
    esac

    case ":$PATH:" in
        *":$SDK_DIR/platform-tools:"*) ;;
        *) export PATH="$SDK_DIR/platform-tools:$PATH" ;;
    esac

    append_if_missing 'export ANDROID_HOME="$HOME/development/android-sdk"'
    append_if_missing 'export ANDROID_SDK_ROOT="$ANDROID_HOME"'
    append_if_missing 'export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"'
    append_if_missing 'export PATH="$ANDROID_HOME/platform-tools:$PATH"'
}

reload_shell() {
    set +u
    source ~/.zshrc
    set -u
    configure_android_environment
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

install_android_command_line_tools() {

    log "Installing Android SDK Command-Line Tools"

    mkdir -p "$SDK_DIR"

    if [ ! -x "$CMDLINE_TOOLS_DIR/bin/sdkmanager" ]; then

        TEMP_DIR=$(mktemp -d)
        trap 'rm -rf "$TEMP_DIR"' RETURN

        cd "$TEMP_DIR"

        wget -O command-line-tools.zip \
        "https://dl.google.com/android/repository/commandlinetools-linux-${ANDROID_CMDLINE_TOOLS_VERSION}_latest.zip"

        unzip -q command-line-tools.zip

        rm -rf "$CMDLINE_TOOLS_DIR"
        mkdir -p "$SDK_DIR/cmdline-tools"
        mv cmdline-tools "$CMDLINE_TOOLS_DIR"

        trap - RETURN
        rm -rf "$TEMP_DIR"
    else
        echo "Android SDK Command-Line Tools already installed."
    fi

    configure_android_environment
    reload_shell

    sdkmanager --version
}

install_android_sdk_packages() {

    log "Installing Android SDK Packages"

    configure_android_environment

    yes | sdkmanager --licenses >/dev/null || true

    sdkmanager --sdk_root="$SDK_DIR" \
        "platform-tools" \
        "platforms;android-${ANDROID_API}" \
        "build-tools;${ANDROID_BUILD_TOOLS}"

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

configure_flutter_android() {

    log "Configuring Flutter Android SDK"

    configure_android_environment

    flutter config --android-sdk "$SDK_DIR"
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

    configure_android_environment

    echo "ANDROID_HOME=$ANDROID_HOME"
    echo "ANDROID_SDK_ROOT=$ANDROID_SDK_ROOT"
    echo "sdkmanager=$(command -v sdkmanager)"
    echo "adb=$(command -v adb)"

    flutter doctor
    flutter devices
    adb devices
}

main() {

    install_flutter

    install_android_command_line_tools

    install_android_sdk_packages

    install_jdk

    configure_flutter_android

    clone_project

    verify_environment

    echo ""
    echo "✅ Project Aegis environment ready."
}

main
