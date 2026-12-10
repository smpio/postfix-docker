#!/bin/bash
set -euo pipefail

postconf -e 'compatibility_level = 2' 'smtputf8_enable = no' 'maillog_file = /dev/stdout'

postconf_args=()
for arg in "$@"; do
    if [[ "$arg" == : ]]; then
        if (( ${#postconf_args[@]} )); then
            postconf "${postconf_args[@]}"
            postconf_args=()
        fi
    else
        postconf_args+=("$arg")
    fi
done
if (( ${#postconf_args[@]} )); then
    postconf "${postconf_args[@]}"
fi

if [[ "${POSTFIX_SOCKS:-0}" == 1 ]]; then
    if [[ ! -s /etc/postfix-socks/proxychains.conf ]]; then
        echo 'POSTFIX_SOCKS=1 requires /etc/postfix-socks/proxychains.conf' >&2
        exit 1
    fi

    for service in smtp/unix relay/unix; do
        command=$(postconf -Fh "$service/command")
        chroot=$(postconf -Fh "$service/chroot")
        if [[ "$chroot" != n && "$chroot" != - ]]; then
            echo "POSTFIX_SOCKS=1 requires $service to run outside a chroot" >&2
            exit 1
        fi
        case "$command" in
            smtp|smtp\ *) postconf -F "$service/command=smtp-socks${command#smtp}" ;;
            smtp-socks|smtp-socks\ *) ;;
            *)
                echo "POSTFIX_SOCKS=1 requires the smtp command for $service" >&2
                exit 1
                ;;
        esac
    done
elif [[ "${POSTFIX_SOCKS:-0}" != 0 ]]; then
    echo 'POSTFIX_SOCKS must be 0 or 1' >&2
    exit 1
fi

exec postfix start-fg
