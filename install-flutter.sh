#!/bin/bash
if [ ! -d "flutter" ]; then
  git clone https://github.com/flutter/flutter.git -b stable
fi

# pubspec.yaml richiede .env come asset; in produzione le chiavi arrivano via --dart-define
touch .env

./flutter/bin/flutter doctor
./flutter/bin/flutter config --enable-web
