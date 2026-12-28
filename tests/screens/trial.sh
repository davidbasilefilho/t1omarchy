#!/usr/bin/env bash
# One screen for all agents, a workspace for each, while a person types on their own.
set -uo pipefail
vm() { $VM "$@"; }
sleep 6
tar -C "$(dirname "$0")" -c . | vm 'mkdir -p /tmp/screens && tar -C /tmp/screens -x && chmod +x /tmp/screens/*.sh'
vm 'python3 /tmp/screens/trial.py' 2>&1
mkdir -p pictures
vm 'cd /tmp/screens && tar -c *.png log 2>/dev/null' | tar -C pictures -x
true
