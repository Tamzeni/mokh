#!/bin/bash
# Debug aid: screenshot every game mid-round at a given level into a folder.
# usage: ./shots.sh <out-dir> [level] [seconds-into-round]
set -e
out=${1:?out dir}; level=${2:-1}; wait=${3:-4}
dev=${SIM:-iPhone 18 Pro}
mkdir -p "$out"
ids=$(grep -o '\.[a-zA-Z]*,' Mokh/Core/Catalog.swift | tr -d '.,')
for id in $ids; do
  xcrun simctl terminate "$dev" com.tamzeni.mokh >/dev/null 2>&1 || true
  xcrun simctl launch "$dev" com.tamzeni.mokh -open "$id" -level "$level" -roundSeconds 30 >/dev/null
  sleep $((wait + 3))
  xcrun simctl io "$dev" screenshot "$out/$id.png" >/dev/null 2>&1
done
xcrun simctl terminate "$dev" com.tamzeni.mokh >/dev/null 2>&1 || true
