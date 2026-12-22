#!/usr/bin/env bash
# Gera as pastas de plataforma (android/ios/web) que o Flutter precisa e ajusta
# nome do app, identificador (com.victorious.app) e permissões.
set -euo pipefail

if [ ! -d android ] || [ ! -d web ] || [ ! -d ios ]; then
  flutter create . --org com.victorious --project-name victorious --platforms=android,ios,web
  rm -f test/widget_test.dart
fi

# Android: identificador e nome
for f in android/app/build.gradle.kts android/app/build.gradle; do
  [ -f "$f" ] || continue
  sed -i -E 's/applicationId[ =]+"[^"]+"/applicationId = "com.victorious.app"/' "$f"
  if [[ "$f" == *.gradle ]]; then sed -i -E 's/applicationId = "com.victorious.app"/applicationId "com.victorious.app"/' "$f"; fi
done
MANIFEST=android/app/src/main/AndroidManifest.xml
sed -i -E 's/android:label="[^"]*"/android:label="Victorious"/' "$MANIFEST"
grep -q 'android.permission.INTERNET' "$MANIFEST" || \
  sed -i 's#<manifest xmlns:android="http://schemas.android.com/apk/res/android"[^>]*>#&\n    <uses-permission android:name="android.permission.INTERNET"/>#' "$MANIFEST"

# Android: link de volta do login com Google (com.victorious.app://login-callback)
grep -q 'login-callback' "$MANIFEST" || python3 - "$MANIFEST" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
f = '''            <intent-filter>
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="com.victorious.app" android:host="login-callback" />
            </intent-filter>
'''
i = s.index('</activity>')
s = s[:i] + f + '        ' + s[i:].lstrip()
open(p, 'w').write(s)
PY

# Android: player na tela de bloqueio (just_audio_background / audio_service)
grep -q 'com.ryanheise.audioservice.AudioService' "$MANIFEST" || python3 - "$MANIFEST" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
perms = ''.join(
    f'    <uses-permission android:name="android.permission.{x}"/>\n'
    for x in ['WAKE_LOCK', 'FOREGROUND_SERVICE', 'FOREGROUND_SERVICE_MEDIA_PLAYBACK', 'POST_NOTIFICATIONS']
    if f'android.permission.{x}"' not in s)
i = s.index('<application')
s = s[:i] + perms + '    ' + s[i:].lstrip()
comp = '''        <service android:name="com.ryanheise.audioservice.AudioService"
            android:foregroundServiceType="mediaPlayback"
            android:exported="true">
            <intent-filter>
                <action android:name="android.media.browse.MediaBrowserService" />
            </intent-filter>
        </service>
        <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MEDIA_BUTTON" />
            </intent-filter>
        </receiver>
'''
j = s.index('</application>')
s = s[:j] + comp + '    ' + s[j:].lstrip()
open(p, 'w').write(s)
PY
for f in $(find android/app/src/main -name 'MainActivity.kt' -o -name 'MainActivity.java'); do
  if [[ "$f" == *.kt ]]; then
    sed -i -E 's/import io\.flutter\.embedding\.android\.FlutterActivity/import com.ryanheise.audioservice.AudioServiceActivity/; s/: *FlutterActivity\(\)/: AudioServiceActivity()/' "$f"
  else
    sed -i -E 's/import io\.flutter\.embedding\.android\.FlutterActivity;/import com.ryanheise.audioservice.AudioServiceActivity;/; s/extends FlutterActivity/extends AudioServiceActivity/' "$f"
  fi
done

# Impede que a versão final apague os ícones do player (play, pausa) usados pela notificação
mkdir -p android/app/src/main/res/raw
cat > android/app/src/main/res/raw/keep.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<resources xmlns:tools="http://schemas.android.com/tools"
    tools:keep="@drawable/*" />
XML

# iOS: nome, identificador e textos de permissão da galeria de fotos
PLIST=ios/Runner/Info.plist
if [ -f "$PLIST" ]; then
  /usr/bin/env python3 - "$PLIST" <<'PY'
import sys, re
p = sys.argv[1]
s = open(p).read()
s = re.sub(r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*', r'\1Victorious', s)
def add(key, val):
    global s
    if key not in s:
        s = s.replace('<dict>', f'<dict>\n\t<key>{key}</key>\n\t<string>{val}</string>', 1)
add('NSPhotoLibraryUsageDescription', 'Usamos suas fotos apenas para você escolher a foto de perfil.')
add('NSCameraUsageDescription', 'Usamos a câmera apenas para você tirar a foto de perfil.')
if 'UIBackgroundModes' not in s:
    s = s.replace('<dict>', '<dict>\n\t<key>UIBackgroundModes</key>\n\t<array>\n\t\t<string>audio</string>\n\t</array>', 1)
if 'CFBundleURLSchemes' not in s:
    s = s.replace('<dict>', '''<dict>
\t<key>CFBundleURLTypes</key>
\t<array>
\t\t<dict>
\t\t\t<key>CFBundleURLSchemes</key>
\t\t\t<array>
\t\t\t\t<string>com.victorious.app</string>
\t\t\t</array>
\t\t</dict>
\t</array>''', 1)
open(p, 'w').write(s)
PY
  sed -i -E 's/PRODUCT_BUNDLE_IDENTIFIER = com\.victorious\.victorious;/PRODUCT_BUNDLE_IDENTIFIER = com.victorious.app;/' ios/Runner.xcodeproj/project.pbxproj || true
fi

# Web: título e cor
sed -i -E 's#<title>[^<]*</title>#<title>Victorious</title>#' web/index.html || true
if [ -f web/manifest.json ]; then
  python3 - <<'PY'
import json
p='web/manifest.json'
m=json.load(open(p))
m.update({"name":"Victorious","short_name":"Victorious","background_color":"#0A0A1A","theme_color":"#0A0A1A"})
json.dump(m, open(p,'w'), indent=2)
PY
fi
echo "Plataformas preparadas."
