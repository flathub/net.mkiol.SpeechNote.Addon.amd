#!/bin/bash
#
# Make and install flatpak
#
# Usage:
#
# ./make_flatpak.sh [OPTION]...
#
# Options:
#   -b          export to bundle
#   -i          install app from local
#   -a <ARCH>   architecture: x86_64, aarch64 (default is machine arch)
#   -r <DIR>    local flatpak remote dir (default is $HOME/flatpak)
#   -h          print help
#

print() {
  echo "$1"
}

print_error() {
  echo "$1" 1>&2
}

exit_abnormal() {
  local txt="$1"
  if [ -n "$txt" ]; then
    print_error "$1"
  fi
  exit 1
}

INSTALL=0
BUNDLE=0
TINY=0

while getopts ":ithba:r:" options; do
case "${options}" in
  h)
    print "Usage:"
    print ""
    print "./make_flatpak.sh [OPTION]..."
    print ""
    print "Options:"
    print "   -b          export to bundle"
    print "   -i          install app from local"
    print "   -a <ARCH>   architecture: x86_64, aarch64 (default is machine arch)"
    print "   -r <DIR>    local flatpak remote dir (default is $HOME/flatpak)"
    print "   -h          print help"
    exit 0;;
  i)
    INSTALL=1;;
  b)
    BUNDLE=1;;
  a)
    ARCH=${OPTARG};;
  r)
    LOCAL_REPO="$(readlink -m "${OPTARG}")";;
  t)
    TINY=1;;
  :)
    exit_abnormal "Error: Option -$OPTARG requires an argument.";;
  ?)
    exit_abnormal "Error: Unknown option -$OPTARG.";;
  esac
done

ARCH_HOST=$(uname --machine)
if [ -z $ARCH ]; then ARCH=$ARCH_HOST; fi

HOME_DIR="$(getent passwd $USER | cut -d: -f6)"
if [ -z $LOCAL_REPO ]; then LOCAL_REPO="$HOME_DIR/flatpak"; fi

REPO_DIR="$(readlink -f "$(dirname "$0")")"

ID=net.mkiol.SpeechNote.Addon.amd
METAINFO_FILE="${ID}.metainfo.xml"
MANIFEST_FILE="$REPO_DIR/$ID.yaml"

VERSIONS=($(sed -rn 's_.*<release version="(.*)" date=".*_\1_p' "$METAINFO_FILE"))
VERSION=${VERSIONS[0]}
OUT_DIR="$REPO_DIR/flatpak-$ARCH"
if [ $TINY -eq 1 ]; then
  BUNDLE_FILE="$OUT_DIR/../dsnote-amd--$VERSION-$ARCH-tiny.flatpak"
else
  BUNDLE_FILE="$OUT_DIR/../dsnote-amd-$VERSION-$ARCH.flatpak"
fi
STATE_DIR="$REPO_DIR/flatpak-builder-$ARCH"
BRANCH=stable

print ID=$ID
print ARCH=$ARCH
print VERSION=$VERSION
print BUNDLE_FILE=$BUNDLE_FILE
print OUT_DIR=$OUT_DIR
print LOCAL_REPO=$LOCAL_REPO
print METAINFO_FILE=$METAINFO_FILE
print MANIFEST_FILE=$MANIFEST_FILE

build_cmd=$(echo flatpak-builder -v --user --disable-updates --install-deps-from=flathub --gpg-sign="michal@mkiol.net" --arch=$ARCH --repo="$LOCAL_REPO" --state-dir="$STATE_DIR" "$OUT_DIR" "$MANIFEST_FILE")
echo ${build_cmd}

rm -rf "$OUT_DIR" \
&& cd "$REPO_DIR" \
&& flatpak-builder -v --user --jobs=20 --disable-updates --install-deps-from=flathub --gpg-sign="michal@mkiol.net" --arch=$ARCH --repo="$LOCAL_REPO" --state-dir="$STATE_DIR" "$OUT_DIR" "$MANIFEST_FILE"

if [ $BUNDLE -eq 1 ]; then
  flatpak build-bundle --arch=$ARCH "$LOCAL_REPO" "$BUNDLE_FILE" $ID
fi

if [ $INSTALL -eq 1 ]; then
  flatpak install --user --reinstall --assumeyes local $ID
fi
