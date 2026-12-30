#!/usr/bin/env python3
"""Ajustes do projeto iOS (roda no Linux e no Mac do Codemagic).

- nome VICTORIOUS embaixo do ícone; identificador br.com.victorious.app
- só iPhone (sem iPad, a Apple não pede prints de tablet)
- áudio com a tela bloqueada, textos de permissão de fotos/câmera
- link de volta do login com Google (com.victorious.app://login-callback)
- "Entrar com Apple" (entitlements)
"""
import os, re, sys

BUNDLE = "br.com.victorious.app"
plist = "ios/Runner/Info.plist"
pbx = "ios/Runner.xcodeproj/project.pbxproj"
if not os.path.exists(plist):
    print("Sem pasta ios, nada a fazer."); sys.exit(0)

s = open(plist).read()
s = re.sub(r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*', r'\1VICTORIOUS', s)
s = re.sub(r'(<key>CFBundleName</key>\s*<string>)[^<]*', r'\1VICTORIOUS', s)
def add(block, key):
    global s
    if f"<key>{key}</key>" not in s:
        s = s.replace("<dict>", "<dict>\n" + block, 1)
add("\t<key>NSPhotoLibraryUsageDescription</key>\n\t<string>Usamos suas fotos apenas para você escolher a foto de perfil.</string>", "NSPhotoLibraryUsageDescription")
add("\t<key>NSCameraUsageDescription</key>\n\t<string>Usamos a câmera apenas para você tirar a foto de perfil.</string>", "NSCameraUsageDescription")
add("\t<key>NSMicrophoneUsageDescription</key>\n\t<string>O VICTORIOUS não grava áudio. A permissão só é pedida pelo componente de câmera da foto de perfil.</string>", "NSMicrophoneUsageDescription")
add("\t<key>UIBackgroundModes</key>\n\t<array>\n\t\t<string>audio</string>\n\t</array>", "UIBackgroundModes")
add("\t<key>ITSAppUsesNonExemptEncryption</key>\n\t<false/>", "ITSAppUsesNonExemptEncryption")
add("""\t<key>CFBundleURLTypes</key>
\t<array>
\t\t<dict>
\t\t\t<key>CFBundleURLSchemes</key>
\t\t\t<array>
\t\t\t\t<string>com.victorious.app</string>
\t\t\t</array>
\t\t</dict>
\t</array>""", "CFBundleURLTypes")
# só iPhone: tira as orientações de iPad
s = re.sub(r'\s*<key>UISupportedInterfaceOrientations~ipad</key>\s*<array>.*?</array>', '', s, flags=re.S)
open(plist, "w").write(s)

ent = "ios/Runner/Runner.entitlements"
open(ent, "w").write("""<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
\t<key>com.apple.developer.applesignin</key>
\t<array>
\t\t<string>Default</string>
\t</array>
</dict>
</plist>
""")

p = open(pbx).read()
# identificador do app (o dos testes acompanha)
p = re.sub(r'PRODUCT_BUNDLE_IDENTIFIER = [\w.]+?\.RunnerTests;', f'PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE}.RunnerTests;', p)
p = re.sub(r'PRODUCT_BUNDLE_IDENTIFIER = (?![\w.]*RunnerTests)[\w.]+;', f'PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE};', p)
p = re.sub(r'TARGETED_DEVICE_FAMILY = "?[\d,]+"?;', 'TARGETED_DEVICE_FAMILY = 1;', p)
if "CODE_SIGN_ENTITLEMENTS" not in p:
    p = p.replace(f'PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE};',
                  f'CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;\n\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = {BUNDLE};')
open(pbx, "w").write(p)

# Versão mínima do iOS: a mesma que o Flutter definiu ao criar o projeto (nunca menor).
alvos = [float(v) for v in re.findall(r'IPHONEOS_DEPLOYMENT_TARGET = ([\d.]+);', p)]
minimo = max(alvos) if alvos else 13.0
pod = "ios/Podfile"
if os.path.exists(pod):
    t = open(pod).read()
    t = re.sub(r"^#?\s*platform :ios, '[\d.]+'", f"platform :ios, '{minimo:.1f}'", t, flags=re.M)
    open(pod, "w").write(t)
print("iOS mínimo:", minimo)
print("iOS preparado:", BUNDLE)
