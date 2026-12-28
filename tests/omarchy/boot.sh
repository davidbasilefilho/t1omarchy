#!/usr/bin/env bash
# Runs a test on a real Omarchy: a virtual machine that Omarchy publishes with every package
# installed. `stable` is its latest release and `edge` is its development branch, built each day. Each
# run is a new machine, and nothing is written to the image.
#
#   boot.sh fetch <stable|edge> <folder>
#                              download the image and what boots it, and check them
#   boot.sh run <folder> <program> <test>
#                              copy the program to a new machine and run the test here, where $VM is
#                              the command that runs another one in the machine
#
# Needs curl, jq, qemu-system-x86_64, qemu-img, ssh and a usable /dev/kvm.
set -euo pipefail

download() { curl -fsSL --retry 3 "$@"; }

case "${1:-}" in
  fetch)
    channel=$2 folder=$3
    mkdir -p "$folder"
    description=$(download "https://nightly.omarchy.org/$channel/latest.json")
    unpacked=$(jq -er .vm.unpacked <<<"$description")
    jq -er '.vm.unpacked_files[]' <<<"$description" | while read -r file; do
      download -o "$folder/$(basename "$file")" "$unpacked$file"
    done
    (cd "$folder" && sha256sum -c SHA256SUMS)
    checksum=$(jq -er .vm.sha256 <<<"$description")
    if ! sha256sum -c <<<"$checksum  $folder/omarchy.qcow2" 2>/dev/null; then
      # Read once: the checksum is made while the image downloads.
      found=$(download "$(jq -er .vm.url <<<"$description")" | tee "$folder/omarchy.qcow2" | sha256sum)
      [[ $found == "$checksum  -" ]] || { echo "the image does not match its checksum" >&2; exit 1; }
    fi
    chmod +x "$folder/vm-boot"
    ;;
  run)
    folder=$2 program=$3 test=$4
    # It boots, prints the ssh command and stays until it is stopped.
    exec {output}< <(exec "$folder/vm-boot" "$folder/omarchy.qcow2")
    trap "kill $! 2>/dev/null || true" EXIT
    until [[ ${VM:-} == ssh\ * ]]; do read -r VM <&"$output" || exit 1; done
    export VM
    $VM "cat >t1omarchy && chmod +x t1omarchy" <"$program"
    bash "$test"
    ;;
  *)
    sed -n '2,13p' "$0" >&2
    exit 2
    ;;
esac
