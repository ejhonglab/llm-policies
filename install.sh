#!/bin/sh
# Adds policy.md to what each AI tool reads at the start of every session: for all users
# of this machine if run with sudo, otherwise only for you.
#
# With sudo, also has the machine do this again every day ("update"), with the latest
# policy.md but the copy of this script saved now, so that it never runs new code from GitHub.
set -eu

url=https://raw.githubusercontent.com/ejhonglab/llm-policies/main
# (not in /usr/local, which users can write to on some systems)
saved=/etc/llm-policies/install.sh
cron=/etc/cron.daily/llm-policies
launchd=/Library/LaunchDaemons/org.ejhonglab.llm-policies.plist

# Run as each user, with the policy as $1.
for_user='
set -eu
umask 022

# For tools that read every file in a folder.
write() {
    if [ -f "$1" ] && [ "$(cat "$1")" = "$2" ]; then return; fi
    mkdir -p "$(dirname "$1")"
    printf "%s\n" "$2" > "$1"
}

# For tools that read one file, which may have instructions of the user in it. Replaces what
# a previous run added.
add() {
    mkdir -p "$(dirname "$1")"
    if [ ! -e "$1" ]; then : > "$1"; fi
    rest=$(awk "
        !on && /^<!-- llm-policies start -->/ { on = 1; held = \$0; next }
        on { held = held \"\\n\" \$0; if (/^<!-- llm-policies end -->/) on = 0; next }
        { print }
        END { if (on) print held }
    " "$1")
    write "$1" "${rest:+$rest

}<!-- llm-policies start -->
$2
<!-- llm-policies end -->"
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

schedule() {
    mkdir -p "$(dirname "$saved")" && curl -fsSL "$url/install.sh" -o "$saved.new" &&
        mv "$saved.new" "$saved" || return 1

    if [ "$(uname)" = Darwin ]; then
        cat > "$launchd" <<END
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>org.ejhonglab.llm-policies</string>
    <key>ProgramArguments</key>
    <array><string>/bin/sh</string><string>$saved</string><string>update</string></array>
    <key>RunAtLoad</key><true/>
    <key>StartInterval</key><integer>86400</integer>
</dict>
</plist>
END
        launchctl bootout system "$launchd" 2> /dev/null || true
        launchctl bootstrap system "$launchd"
    elif [ -d "$(dirname "$cron")" ]; then
        printf '#!/bin/sh\nexec sh %s update > /dev/null\n' "$saved" > "$cron" &&
            chmod 755 "$cron"
    else
        echo "No $(dirname "$cron") on this machine" >&2
        return 1
    fi
}

main() {
    policy=$(curl -fsSL "$url/policy.md")
    case $policy in
        "# "*) ;;
        *) echo "Not a policy: $url/policy.md" >&2; exit 1 ;;
    esac

    if [ "$(id -u)" != 0 ]; then
        sh -c "$for_user" sh "$policy"
        echo "Installed for $(id -un) only, without daily updates. Use sudo for all users, with updates."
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

    if [ "${1:-}" != update ]; then
        if schedule; then
            echo "Will update daily"
        else
            echo "FAILED to set up daily updates" >&2
            failed=1
        fi
    fi
    return $failed
}

main "$@"
