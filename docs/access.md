# Access: VPN, firewall, HTTPS

The goal: only my own devices can reach the server, and they reach it through a VPN. The server is not on the public internet.

## The plan

```
phone / laptop  --VPN-->  the Fedora PC (VPN address, for example 10.8.0.1)  -->  Apache  -->  Nextcloud
```

- Apache answers on the VPN address and not on the normal network
- firewalld only allows https on the VPN interface
- the certificate is made for the VPN name and address, and every device trusts it

## VPN

Two easy choices:

| | WireGuard | Tailscale |
|---|---|---|
| you run | the server yourself | an account with their coordination service, the traffic usually goes device to device |
| port forwarding on the router | yes, one UDP port, if you want to connect from outside | no |
| setup | a config file per device | install the app and sign in |
| names | you set up DNS or hosts file | built-in device names |

This guide shows WireGuard because it is a plain config file. If you use something else, only the interface name (`wg0` below) and the address change.

Install and make keys:

```
sudo dnf install wireguard-tools
cd /etc/wireguard
sudo sh -c 'umask 077; wg genkey | tee server.key | wg pubkey > server.pub'
```

`/etc/wireguard/wg0.conf` (fake keys, make your own for every device):

```
[Interface]
Address = 10.8.0.1/24
ListenPort = 51820
PrivateKey = <contents of server.key>

[Peer]
# phone
PublicKey = <public key of the phone>
AllowedIPs = 10.8.0.2/32
```

```
sudo systemctl enable --now wg-quick@wg0
sudo wg show
```

Each device gets its own key pair and its own address (10.8.0.2, 10.8.0.3, ...). If a device is lost, remove its `[Peer]` block and restart the interface.

If you want to connect from outside your home, forward UDP 51820 on the router to the PC. If you can't or don't want to, use Tailscale instead, or the cloud is only reachable at home.

## Firewall

Keep the normal zone closed and open https only on the VPN interface:

```
sudo firewall-cmd --permanent --new-zone=vpn
sudo firewall-cmd --permanent --zone=vpn --add-interface=wg0
sudo firewall-cmd --permanent --zone=vpn --add-service=https
sudo firewall-cmd --permanent --zone=public --add-port=51820/udp
sudo firewall-cmd --reload
sudo firewall-cmd --get-active-zones
```

Check from a device that is NOT on the VPN that `https://<your address>` does not answer.

Optional extra: make Apache only listen on the VPN address. In `/etc/httpd/conf.d/ssl.conf` and in `nextcloud.conf` use `Listen 10.8.0.1:443` and `<VirtualHost 10.8.0.1:443>`. Then even a firewall mistake does not expose it. If the VPN interface is not up when Apache starts, Apache fails to start, so start `wg-quick@wg0` first (`After=wg-quick@wg0.service` in a systemd drop-in).

## HTTPS with a self-signed certificate

There is no public domain here, so no Let's Encrypt. A self-signed certificate is fine if every device trusts it. Make it for the name and the VPN address:

```
sudo openssl req -x509 -newkey rsa:4096 -nodes -sha256 -days 825 \
  -keyout /etc/pki/tls/private/nextcloud.key \
  -out /etc/pki/tls/certs/nextcloud.crt \
  -subj "/CN=cloud.example.lan" \
  -addext "subjectAltName=DNS:cloud.example.lan,IP:10.8.0.1"
sudo chmod 600 /etc/pki/tls/private/nextcloud.key
sudo restorecon -v /etc/pki/tls/private/nextcloud.key /etc/pki/tls/certs/nextcloud.crt
```

Copy `nextcloud.crt` (only the certificate, never the key) to each device and install it as a trusted certificate. The steps are different on every system (Fedora, Windows, Android, iOS), search for "install trusted certificate" for yours. The certificate runs out after about two years, put the date somewhere you will see it.

## The name

Devices need to turn `cloud.example.lan` into `10.8.0.1`. Easy ways:

- add a line to the hosts file of each device: `10.8.0.1 cloud.example.lan`
- or put a DNS name in the VPN settings, if your VPN supports it

And add the name in Nextcloud, see the end of `install.md` (`trusted_domains`).

## Other things worth doing

- a long, unique admin password
- two-factor login: install the "Two-Factor TOTP Provider" app in Nextcloud and turn it on for the admin account
- keep SELinux enforcing, do not switch it off to fix a problem (see `troubleshooting.md`)
- keep the system and Nextcloud updated (`maintenance.md`)
- disk encryption (LUKS) on the PC, because the data is only as safe as the disk. A stolen laptop with an unencrypted disk is an open cloud
