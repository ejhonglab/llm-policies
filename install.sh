#!/bin/sh
# Adds policy.md to what each AI tool reads at the start of every session: for all users
# of this machine if run with sudo, otherwise only for you. Run it again to update.
set -eu

url=https://raw.githubusercontent.com/ejhonglab/llm-policies/main/policy.md

# Run as each user, with the policy as $1.
for_user='
set -eu
umask 022

# For tools that read every file in a folder.
write() {
    mkdir -p "$(dirname "$1")"
    printf "%s\n" "$2" > "$1"
}

# For tools that read one file, which may have instructions of the user in it. Replaces what
# a previous run added.
add() {
    mkdir -p "$(dirname "$1")"
    touch "$1"
    rest=$(awk "
        !on && /^<!-- llm-policies start -->/ { on = 1; held = \$0; next }
        on { held = held \"\\n\" \$0; if (/^<!-- llm-policies end -->/) on = 0; next }
        { print }
        END { if (on) print held }
    " "$1")
    printf "%s\n" "${rest:+$rest

}<!-- llm-policies start -->
$2
<!-- llm-policies end -->" > "$1"
}

write ~/.claude/rules/llm-policies.md "$1"
write ~/.grok/rules/llm-policies.md "$1"
write ~/.copilot/instructions/llm-policies.instructions.md "---
applyTo: \"**\"
---
$1"
add ~/.gemini/GEMINI.md "$1"
add ~/.codex/AGENTS.md "$1"
# Codex reads this instead, if it exists.
if [ -s ~/.codex/AGENTS.override.md ]; then add ~/.codex/AGENTS.override.md "$1"; fi
'

main() {
    policy=$(curl -fsSL "$url")

    if [ "$(id -u)" != 0 ]; then
        sh -c "$for_user" sh "$policy"
        echo "Installed for $(id -un) only. Use sudo to install for all users."
        return
    fi

    failed=0
    # New Linux users get a copy of /etc/skel.
    for home in /home/* /Users/* /root /var/root /etc/skel; do
        if [ ! -d "$home" ] || [ "$home" = /Users/Shared ]; then continue; fi

        # As the user, so that root never writes to where a link of theirs points.
        uid=$(ls -ldn "$home" | awk '{ print $3 }')
        if sudo -u "#$uid" env HOME="$home" sh -c "cd /; $for_user" sh "$policy" < /dev/null
        then
            echo "Installed in $home"
        else
            echo "FAILED in $home" >&2
            failed=1
        fi
    done
    return $failed
}

main
