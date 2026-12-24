#!/bin/bash
# Packs a built app for sideloading: package.sh <app> tvOS | iOS leaves Nether-<platform>.ipa.
# Without extensions: a free Apple ID cannot sign them all. The file must never be made public.
set -euo pipefail

rm -rf package "Nether-$2.ipa" && mkdir -p package/Payload
ditto "$1" package/Payload/Nether.app
rm -rf package/Payload/Nether.app/PlugIns package/Payload/Nether.app/Extensions
(cd package && zip -qry "../Nether-$2.ipa" Payload)
unzip -tq "Nether-$2.ipa"
ls -lh "Nether-$2.ipa"
