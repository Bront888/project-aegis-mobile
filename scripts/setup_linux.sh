FLUTTER_VERSION="stable"
JDK_VERSION="21"
ANDROID_API="36"

mkdir -p ~/development
cd ~/development
pwd
git clone https://github.com/flutter/flutter.git -b stable
ls
echo 'export PATH="$HOME/development/flutter/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
flutter --version
flutter devices
lsusb
adb --version
mkdir -p ~/development/android-sdk
cd ~/development/android-sdk
pwd
wget https://dl.google.com/android/repository/platform-tools-latest-linux.zip
unzip platform-tools-latest-linux.zip
echo 'export PATH="$HOME/development/android-sdk/platform-tools:$PATH"' >> ~/.zshrc
source ~/.zshrc
adb --version
adb devices
adb devices
flutter devices
mkdir -p ~/development/projects
cd ~/development/projects
git clone https://github.com/Bront888/project-aegis-mobile.git
cd project-aegis-mobile
if [ ! -f "pubspec.yaml" ]; then
    echo "Creating Flutter project..."
    flutter create .
else
    echo "Flutter project already exists. Skipping initialization."
fi
mkdir -p ~/development/jdk                           
cd ~/development/jdk
uname -m
wget -O OpenJDK21.tar.gz "https://api.adoptium.net/v3/binary/latest/21/ga/linux/x64/jdk/hotspot/normal/eclipse"
tar -xzf OpenJDK21.tar.gz
ls
if ! grep -q 'JAVA_HOME="$HOME/development/jdk/jdk-21.0.12+8"' ~/.zshrc; then
    echo 'export JAVA_HOME="$HOME/development/jdk/jdk-21.0.12+8"' >> ~/.zshrc
fi

if ! grep -q 'PATH="$JAVA_HOME/bin:$PATH"' ~/.zshrc; then
    echo 'export PATH="$JAVA_HOME/bin:$PATH"' >> ~/.zshrc
fi
source ~/.zshrc
cd ~/development/android-sdk
wget https://dl.google.com/android/repository/commandlinetools-linux-15859902_latest.zip