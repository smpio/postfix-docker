FROM alpine:3.25

RUN apk add --no-cache bash ca-certificates postfix proxychains-ng

COPY --chmod=0755 entrypoint.sh /entrypoint.sh
COPY --chmod=0755 smtp-socks /usr/libexec/postfix/smtp-socks

EXPOSE 25 465 587

VOLUME /var/spool/postfix

ENTRYPOINT ["/entrypoint.sh"]
