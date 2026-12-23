# Configura a assinatura fixa do APK (chave de upload da Play Store).
# A chave e as senhas vêm dos segredos do GitHub; nada fica gravado no repositório.
# Sem os segredos, o APK continua sendo assinado com a chave de testes (debug).
import base64, os, re, sys

b64 = os.environ.get("ANDROID_KEYSTORE_BASE64", "").strip()
if not b64:
    print("Segredos de assinatura não configurados: APK com chave de testes.")
    sys.exit(0)

for nome in ["ANDROID_KEYSTORE_PASSWORD", "ANDROID_KEY_ALIAS", "ANDROID_KEY_PASSWORD"]:
    if not os.environ.get(nome):
        print(f"::error::Falta o segredo {nome} no GitHub")
        sys.exit(1)

with open("android/app/upload.jks", "wb") as f:
    f.write(base64.b64decode(b64))

g = "android/app/build.gradle.kts"
s = open(g, encoding="utf-8").read()
bloco = '''    signingConfigs {
        create("release") {
            storeFile = file("upload.jks")
            storePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
            keyAlias = System.getenv("ANDROID_KEY_ALIAS")
            keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
        }
    }

    buildTypes {'''
if 'create("release")' not in s:
    s, n = re.subn(r"    buildTypes \{", bloco, s, count=1)
    if n != 1:
        print("::error::Não encontrei buildTypes no build.gradle.kts")
        sys.exit(1)
s, n = re.subn(r'signingConfig = signingConfigs\.getByName\("debug"\)',
               'signingConfig = signingConfigs.getByName("release")', s)
if n < 1:
    print("::error::Não encontrei a assinatura de testes para trocar")
    sys.exit(1)
open(g, "w", encoding="utf-8").write(s)
print("Assinatura fixa configurada.")
