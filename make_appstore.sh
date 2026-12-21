#!/bin/bash
# Gera SnapLens.pkg para a Mac App Store e, com UPLOAD=1, envia direto (sem o app Transporter).
#
# Pré-requisitos (developer.apple.com → Certificates, Identifiers & Profiles):
#   1. Certificado "Apple Distribution" (ou "3rd Party Mac Developer Application") no Keychain
#   2. Certificado "Mac Installer Distribution" (ou "3rd Party Mac Developer Installer") no Keychain
#   3. App ID com.jjunior.snaplens + perfil "Mac App Store Connect" salvo como SnapLens.provisionprofile
#   4. App criado no App Store Connect com o mesmo Bundle ID
#
# Envio (UPLOAD=1) usa uma chave da API do App Store Connect (Usuários e acesso → Integrações):
#   - o arquivo AuthKey_<KEY_ID>.p8 em ~/.appstoreconnect/private_keys/
#   - ASC_KEY_ID e ASC_ISSUER_ID no ambiente ou em ~/.snaplens-signing/appstore-api.env
#
# Uso: ./make_appstore.sh                 (só gera o .pkg)
#      UPLOAD=1 ./make_appstore.sh        (gera, valida e envia)
#      UPLOAD=1 WAIT=1 ./make_appstore.sh (e espera a Apple terminar de processar)
set -euo pipefail
cd "$(dirname "$0")"
APP=SnapLens.app
PROFILE=SnapLens.provisionprofile
UPLOAD="${UPLOAD:-0}"

if [ "$UPLOAD" = 1 ]; then
  ENVFILE="$HOME/.snaplens-signing/appstore-api.env"
  # shellcheck disable=SC1090
  [ -f "$ENVFILE" ] && . "$ENVFILE"
  : "${ASC_KEY_ID:?Defina ASC_KEY_ID (ID da chave da API) no ambiente ou em $ENVFILE}"
  : "${ASC_ISSUER_ID:?Defina ASC_ISSUER_ID (ID do emissor) no ambiente ou em $ENVFILE}"
  P8="$HOME/.appstoreconnect/private_keys/AuthKey_$ASC_KEY_ID.p8"
  [ -f "$P8" ] || { echo "Falta $P8 (baixe a chave .p8 no App Store Connect)"; exit 1; }
  # Falha cedo, antes do build, se o altool não estiver disponível (precisa do Xcode).
  DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}" xcrun --find altool >/dev/null
fi

[ -f "$PROFILE" ] || { echo "Falta $PROFILE (perfil Mac App Store do App ID com.jjunior.snaplens)"; exit 1; }
# sed -E: o sed do macOS não entende \| (alternativa) em expressão básica.
APP_ID="$(security find-identity -v -p codesigning | sed -En 's/.*"((Apple Distribution|3rd Party Mac Developer Application):[^"]*)".*/\1/p' | head -1)"
PKG_ID="$(security find-identity -v | sed -En 's/.*"((Mac Installer Distribution|3rd Party Mac Developer Installer):[^"]*)".*/\1/p' | head -1)"
[ -n "$APP_ID" ] || { echo "Certificado Apple Distribution não encontrado no Keychain"; exit 1; }
[ -n "$PKG_ID" ] || { echo "Certificado Mac Installer Distribution não encontrado no Keychain"; exit 1; }

APPSTORE=1 ./build.sh
cp "$PROFILE" "$APP/Contents/embedded.provisionprofile"
# O perfil baixado do portal vem 600; a Apple recusa pacote com arquivo só legível pelo root (erro 90255).
chmod -R u+rwX,go+rX,go-w "$APP"
# Perfil baixado do navegador vem com com.apple.quarantine; a App Store recusa qualquer atributo estendido (ITMS-91109).
xattr -cr "$APP"

# Identificadores vindos do perfil (obrigatórios nos entitlements da App Store)
PLIST=.build/profile.plist
security cms -D -i "$PROFILE" > "$PLIST"
TEAM="$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:com.apple.developer.team-identifier' "$PLIST")"
APPID="$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:com.apple.application-identifier' "$PLIST")"
ENT=.build/SnapLens.appstore.entitlements
cp SnapLens.entitlements "$ENT"
/usr/libexec/PlistBuddy -c "Add :com.apple.application-identifier string $APPID" "$ENT"
/usr/libexec/PlistBuddy -c "Add :com.apple.developer.team-identifier string $TEAM" "$ENT"

codesign --force --options runtime --timestamp --entitlements "$ENT" --sign "$APP_ID" "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"

rm -f SnapLens.pkg
productbuild --component "$APP" /Applications --sign "$PKG_ID" SnapLens.pkg
echo "OK -> $(pwd)/SnapLens.pkg"

if [ "$UPLOAD" = 1 ]; then
  export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
  AUTH=(--api-key "$ASC_KEY_ID" --api-issuer "$ASC_ISSUER_ID")
  echo "Validando no App Store Connect..."
  xcrun altool --validate-app SnapLens.pkg "${AUTH[@]}"
  echo "Enviando..."
  WAITARG=()
  [ "${WAIT:-0}" = 1 ] && WAITARG=(--wait)
  xcrun altool --upload-package SnapLens.pkg "${AUTH[@]}" ${WAITARG[@]+"${WAITARG[@]}"}
  echo "Enviado. Acompanhe em App Store Connect → TestFlight."
else
  echo "Para enviar: UPLOAD=1 ./make_appstore.sh  (ou use o app Transporter)"
fi
