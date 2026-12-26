# FAST DNS for existing ENG OpenVPN

FAST DNS is a UDP relay for the existing OpenVPN service. Normal OpenVPN UDP remains on 1194; FAST DNS defaults to a separate UDP5454 listener. ENG creates a separate certificate-authenticated OpenVPN profile for each OpenVPN account when FastDNS is installed. The profile contains its own client certificate, private key, CA and tls-crypt key, so it needs no username/password.

## Install or update an existing VPS

```bash
cd /root/eng
git pull --ff-only origin main
bash ./refresh-menu-v6.sh
bash ./fastdns-manage.sh install --adopt-test
bash ./fastdns-manage.sh audit
```

For the current test VPS, an explicit endpoint and the already downloaded, hash-checked binary can be used:

```bash
bash ./fastdns-manage.sh install --listen 82.40.23.130:5454 \
  --binary /root/fastdns-test/fastdns-server --adopt-test
```

The adoption option only stops `eng-fastdns-test.service` after checking its description, command, binary hash and socket ownership. The new persistent service replaces that test listener. Existing test connections may reconnect during the switch. A startup failure removes the new files and attempts to restore the reviewed temporary command. It does not replace OpenVPN or modify its PKI/accounts.

Without `--binary`, the manager downloads only the standalone amd64 server pinned to JotchuaST/FastDNS-HexCustom commit `5db232867bb823b25252239413c4230949e3f7cc`, SHA256 `28249654916d89c04b27ceee9e010b922e66d43af55a800915ca1196d91522d4`. It never runs that project's full installer, which also installs/configures OpenVPN, PKI and NAT. The pinned binary matches the existing relay artifact byte for byte; the repository URL and commit are now the requested source. Pinning establishes artifact identity, not a source audit.

The installer requires Linux amd64, root, an active managed OpenVPN UDP1194 backend, and nftables inspection tools. It detects the interface IPv4; specify `--listen LOCAL_IPV4:5454` if necessary. It rejects occupied ports, changed owned files and overlapping/ambiguous NAT rules without rewriting them. The accepted port interval is 4001–5999 excluding ZiVPN5667. It does not change firewall rules: allow UDP5454 in provider and host INPUT firewalls. No NS delegation or DNS dispatcher change is needed.

## App and Gen

Creating an OpenVPN account with FastDNS installed also writes `/etc/openvpn/clients/NAME-fastdns.ovpn`. For existing accounts, use OpenVPN menu option 9 or run `bash ./openvpn-accounts.sh fastdns-profile NAME DAYS`. Download that file and import it into the FastDNS-compatible client. It points to the client's local FastDNS listener at `127.0.0.1:8080`, carries the embedded certificate credentials, and contains no `auth-user-pass` directive. The profile's certificate is revoked when its OpenVPN account is deleted and replaced on renewal.

In the ENG panel, choose **OpenVPN FastDNS profile (certificate only)** and use **Export** with the OpenVPN account name to download it.

In the client, select OpenVPN method **FAST DNS**, set the VPS host and `FastDNSPort` to 5454, and import the `NAME-fastdns.ovpn` profile. Do not enter an OpenVPN username or password for this profile. The client must provide the local FastDNS listener expected at `127.0.0.1:8080`; app family/mode remains OpenVPN: Mode9/OpenVPNMode6. Normal OpenVPN profiles continue using their existing username/password accounts.

The TG/TG Gen app chat owns this dedicated field and the description-free FAST DNS custom-tweak label. Other app variants require their matching client implementation; server installation does not update APKs. FastDNS profiles include a client private key and must be kept private.

## Operation

Service Start/Stop/Status includes FAST DNS. Operator stop is retained by ENG refresh/health operations. Protocol Logs includes FAST DNS; OpenVPN generator/account output includes the relay endpoint.

```bash
python3 ./service-control.py status fastdns
python3 ./service-control.py stop fastdns
python3 ./service-control.py start fastdns
bash ./fastdns-manage.sh details
bash ./fastdns-manage.sh audit
bash ./fastdns-manage.sh uninstall
```

Fresh ENG installation installs the relay and enables boot startup. Existing VPS installations require the explicit install command above; refreshing the menu alone does not install a new relay. Repeating installation validates the current service without replacing its listener or credentials. Uninstall backs up and removes only managed FastDNS files/service, retaining OpenVPN and DNS protocols.

## Verification limits

Local regression coverage checks port/NAT rejection, installation/idempotency, rollback, temporary-service restoration, removal and integration mappings. Existing live TG testing confirmed OpenVPN authentication, HTTPS200 and VPS exit IP using this pinned relay; that test used the temporary service. Persistent systemd startup, DynamicUser operation, host/provider firewall policy, reboot restoration and extended Android recovery still need verification on a live VPS. No live service was changed by this source update.
