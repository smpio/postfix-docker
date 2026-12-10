# postfix-docker

Configurable [Postfix](https://www.postfix.org/postconf.5.html) image based on Alpine.

## Usage

GitHub Actions publishes `ghcr.io/smpio/postfix-docker` on pushes to `master`.
Use the `latest` tag or `sha-<full-commit-sha>` to select a specific build.

To build locally:

```sh
docker build -t smpio/postfix .
docker run -p 25:25 -v postfix-queue:/var/spool/postfix smpio/postfix \
  -e 'myhostname = mail.example.com' 'mynetworks = 10.20.30.0/24'
```

Pass [postconf](https://www.postfix.org/postconf.1.html) options after the
image name. Separate multiple invocations with `:`, for example
`-e 'myhostname = mail.example.com' : -M 'submission/inet=submission inet n - n - - smtpd'`.

Persist the queue at `/var/spool/postfix`. Postfix runs in the foreground
and sends its logs to stdout.

## Outbound SMTP through SOCKS5

Set `POSTFIX_SOCKS=1` and mount a ProxyChains configuration file at
`/etc/postfix-socks/proxychains.conf`. Proxying is disabled by default.
When enabled, the image wraps the standard `smtp/unix` and `relay/unix`
delivery services. These services must run outside a chroot.
Postfix still resolves MX records, negotiates STARTTLS with the destination,
and handles delivery failures through its own queue.

```ini
strict_chain
tcp_connect_time_out 10000
tcp_read_time_out 20000

[ProxyList]
socks5 10.20.30.40 1080 smtp-user replace-with-password
```

Keep the configuration in a secret if it contains credentials. Leave
ProxyChains DNS modes disabled to use normal Postfix DNS resolution.
Add `localnet` rules for internal SMTP destinations that should connect
directly. Keep authentication, destination and port restrictions on
the SOCKS5 server.

```sh
docker run -p 25:25 -v postfix-queue:/var/spool/postfix \
  -e POSTFIX_SOCKS=1 \
  --mount type=bind,src="$PWD/proxychains.conf",dst=/etc/postfix-socks/proxychains.conf,readonly \
  smpio/postfix -e 'myhostname = mail.example.com' 'mynetworks = 10.20.30.0/24'
```
