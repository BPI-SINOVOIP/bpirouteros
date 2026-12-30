# BpiRouter v1.7: features and use

[Chinese](FEATURES.zh-CN.md) · [Installation guide](INSTALLATION.md)

This guide covers the v1.7 series for home users. Check your installed version
before following these instructions. Versions with an `rc` suffix are release
candidates for testing before the final release. Keep a backup and a way to
reinstall before using it on a network
you depend on. Available ports, Wi-Fi bands and mobile connections depend on
your board and installed hardware.

## Choose your hardware

Use the [installation guide](INSTALLATION.md) to match the image to your
exact board. BPI-R4-Mini A and BPI-R3-Mini require different images.
R4-Pro 4E requires its own image; do not use an 8X image on it. On 4E, the WAN copper
and SFP connections are alternatives selected at startup, not two simultaneous
WAN ports. Copper is the default. They do not switch automatically when a cable
is inserted.
On 8X, each 10G combo port (WAN and LAN) also uses either its copper jack or
its SFP+ cage, chosen at startup with the U-Boot settings `r4pro_8x_wan_media`
and `r4pro_8x_lan_media` (`copper` or `sfp`, default `copper`) and applied after
a reboot. Choosing SFP requires a fresh installation; a board updated only
over the air keeps copper. The LAN SFP+ cage does not accept 2.5G modules.
Known issue: if the LAN combo copper port has been connected to a 10G device
and is then connected to a slower one, restart the router; until then that
port may receive with errors.

## Get started

After installation, connect a computer to a LAN port with a network cable and
open `https://192.168.100.1`. From v1.6.1, Wi-Fi is off on a new or reset router
until you set a Wi-Fi password, so first setup needs a cable; a computer without
an Ethernet port needs a USB Ethernet adapter. v1.6.0 and earlier start Wi-Fi with
a shared factory password; skipping Wi-Fi setup leaves that password unchanged,
even after the wizard is completed. Update to v1.6.1 or later.
From v1.6.1, the setup wizard fills in the country or region and the time zone
from your browser: check them, then choose your
administrator password and, if you want Wi-Fi now, a Wi-Fi password of your own.
If you skip Wi-Fi, turn it on later in **Network → LAN & Wi-Fi**. The interface
offers English and Chinese, light and dark themes, and layouts for computers and
phones.

If the sign-in page reports too many attempts, wait for the indicated time
before trying again. If the limit persists when you use a hostname or an IPv6
address, try the router's LAN IPv4 address (default `https://192.168.100.1`).
Use the current address if you changed it.

Find the product version in **Home → System** or at the top of **System**.
Check that it matches the version you installed. The separately listed OpenWrt
version is not the BpiRouter product version. If the version is unknown, do not
assume which release is installed.

## Features by page

| Page | What you can do |
|---|---|
| Home | See Internet status, traffic, connected devices, Wi-Fi and router resource use. |
| Network | Configure Internet connections, LAN addressing, Wi-Fi, mobile modules, USB sharing, Multi-WAN and WAN bandwidth shaping. |
| Devices | Name devices, check traffic, configure DNS, and pause, schedule or block access. |
| Segments | Set up separate Guest and IoT Wi-Fi networks, their access rules, DNS settings and shared bandwidth limits. |
| Advanced | Configure remote networking, port forwarding, firewall rules, VPN and dynamic DNS; use network diagnostics. |
| System | Change the router name, time and password; back up or restore settings, manage firmware, reboot or reset the router. |
| Users | Manage administrator, operator and read-only accounts. Administrator access is required. |

### Internet and Wi-Fi

In **Network**, choose the Internet connection and supply the details required
by your provider. Wired connections include automatic addressing, a fixed
address and PPPoE. IPv6 requires support from the provider and connected devices.
You can also use a compatible mobile module or a phone with USB tethering enabled.
On the BPI-R4 Pro (8X/4E), connect the phone or USB dongle to the USB 3.2 port; the board's USB 2.0
port is not available in this release.

Edit a Wi-Fi network to change its name, password and radio settings. From
v1.6.1, a password-protected network can only be turned on with a password of your own;
the shared factory password of earlier versions is not accepted. If a router
updated with its settings kept still uses that shared password, which is public,
Home and Network show a warning: set your own Wi-Fi password. Only the
bands fitted to your board are available. Channel and 6 GHz availability depend
on your country setting and client support. Changing Wi-Fi settings can disconnect
wireless clients; use a wired connection when making these changes.

For mobile Internet, this release supports compatible Quectel QMI and NCM
modules and supported EC200A-family ECM USB dongles, not MBIM. This does not
mean every USB modem is compatible. Network availability and 4G/5G operation
depend on the module,
SIM, antenna, provider and coverage. SIM hot-swapping is not supported. Power off
the router before changing an internal module's SIM. Unplug an external USB
dongle before changing its SIM, then reconnect it. Do not repeatedly remove just
the SIM while the module is powered.

### Multiple Internet connections

Use **Network → Multi-WAN** to select participating connections and choose
failover or load balancing. Failover uses an alternative connection when the
preferred one fails. Load balancing shares connections across multiple lines;
it does not promise the sum of their speeds for a single download.

Multi-WAN switching applies to IPv4 only. IPv6 remains available where supported,
but does not follow these failover rules.

This version supports at most eight Multi-WAN interfaces; disabled entries also
count. Keeping settings during an upgrade or restoring an older backup can bring
in more entries and prevent Multi-WAN from starting. This also applies to OpenWrt
One after reinstallation and backup restore.

If the page reports this limit, an administrator can use **Reset Multi-WAN and
reboot** from the local network. This deletes Multi-WAN members, policies and
health checks, then restarts the router. WAN addresses, connection credentials
and other settings are retained; recreate the required Multi-WAN policy afterward.
During a firmware trial, reset is unavailable. Returning to the previous firmware
also returns to its settings, without guaranteeing immediate connectivity.
Keeping the new firmware ends the trial's automatic rollback protection but does
not fix Multi-WAN: reset still requires a separate confirmation and restart.
Once kept, that trial's rollback option is no longer available.

### Bandwidth controls

- **Network → WAN bandwidth shaping:** optionally enable SQM for each WAN and
  enter its download and upload rates. Use the offered presets or your measured
  line rates; a setting slightly below the available rate helps reduce delays
  when the connection is busy. It is off by default. In failover mode, shaping
  follows the active WAN. It cannot be used with load balancing.
- **Segments → Guest / IoT:** set separate upload and download limits for each
  network. Each limit is shared by all devices in that segment, not assigned to
  every device individually. A value of zero means no limit in that direction.
  These limits can be used with Multi-WAN load balancing.
- Per-device and per-protocol bandwidth limits are not available in this release.

### Guest, IoT and device access

In **Segments**, enable Guest or IoT, choose a Wi-Fi radio, and set the network
name and password. These networks share the board's existing Wi-Fi radios; they
do not need an extra Wi-Fi adapter. Review Internet access, local-network access
and device-isolation settings before saving. Each enabled segment needs at least
one Wi-Fi network.

In **Devices**, an administrator can select **Internet access** to pause a
device for 1–1,440 minutes or set a weekly schedule. Select the days the
block starts, using router local time. Friday 22:00 to 07:00 ends on Saturday.
After a reboot, schedules and existing pauses wait for the clock to sync.

Pauses and schedules block Internet access, including through the router's
VPN client. Wi-Fi stays connected. Existing access to local devices, Tailscale
and router management stays unchanged. **Block** can also disconnect Wi-Fi
and prevent access to the router. Only one restriction applies per device.
**A pause replaces a schedule. The schedule does not return when the pause ends.**
If the device changes its private MAC address, check its rules again.

### DNS protection

On **Home**, an administrator can open **DNS protection** and choose the
ad and tracking list, the malicious and phishing site list, or both.
Protection is off by default. The router downloads the selected lists and
checks for updates between 03:00 and 05:00 local time. Applying changes can
briefly interrupt DNS and automatic address assignment. If an update fails,
the last usable list stays in use. Check the status after first enabling it
because a list that has never downloaded cannot protect you.

If a site stops working, check its domain in the panel. Allow it if needed.
Manual rules cover subdomains and override subscriptions. The most specific
manual rule wins. Filtering only covers queries the router resolves. Ads
served from the same domain as the content can still appear.

Administrators and operators can use **Devices → Device DNS**. For Guest and
IoT, set defaults in **Segments**. A device's custom DNS addresses take
priority for DHCPv4. Clear them to use the segment defaults again. Renew the
device's lease or reconnect after a change. Queries sent to an external
resolver bypass the lists.

Forcing local DNS at either level redirects plain IPv4 DNS to the router
and rejects plain DNS forwarded over IPv6. Blocking port 853 covers DoT
and DoQ. Apps using external DNS over HTTPS can still bypass filtering.

### Device traffic

An administrator can enable **Device traffic** in **Devices** to see live
rates and daily Internet usage. Recording is off by default. Guest devices
are excluded by default. Devices are identified by MAC address, so changing
it can split the history and invalidate an exclusion. Before turning recording
on, tell your household and anyone else who uses this network. The router records
usage totals without a browsing history. Local traffic between segments
and Tailscale traffic are excluded. Use these estimates for comparisons,
especially when the page reports incomplete or unattributed usage.

History is kept for 30 days by default, up to 90 days. Older days may be
removed early if space runs low. Turning recording off or excluding a device
keeps previous history. **Clear history** permanently removes usage from
both firmware slots and upgrade staging. Recording resumes if left enabled.

### Remote networking with Tailscale

In **Advanced → Remote access → Remote networking**, an administrator can link
home networks through the official Tailscale service, including on OpenWrt One.
Remote networking, local-network sharing and remote web management are off by
default. Joining an account does not open access by itself.

1. For two routers, give their LANs different address ranges before connecting
   them. Both default to `192.168.100.0/24`. Choose a range that does not overlap
   either site's LAN, Guest, IoT or upstream networks. For example, if
   `192.168.110.0/24` is unused, edit one router's LAN settings: enter
   `192.168.110.1` as the IP address and `255.255.255.0` as the subnet mask.
   After saving, let your computer obtain an address in the new network,
   reconnect at `https://192.168.110.1`, sign in and keep the settings using
   the confirmation banner before the trial expires.
2. Enable remote networking, choose **Try these settings**, check that local
   access still works, and keep the configuration using the confirmation banner.
3. Get the sign-in link and complete sign-in with your Tailscale account. Join
   both routers to the same Tailscale network. Keep sign-in links private.
4. Select each local network you want to share: LAN, Guest or IoT. Keep this
   configuration trial, then use the linked Tailscale console to approve those
   subnet routes and review access permissions. If device approval is requested,
   complete that separately. Check the router's key-expiry setting there; disable
   expiry for a router that must stay connected, and remove it if no longer trusted.
5. To connect a phone or computer from outside, install its Tailscale client,
   join the same network and enable subnet-route access if the client requires
   it. Open a service using the shared device's IPv4 address. Devices behind the
   two routers do not need a Tailscale app. Both uses can operate together.
   This release has not been verified with the Windows or macOS Tailscale
   clients; their subnet-route settings and system firewalls may differ.

Only selected networks behind BpiRouter are shared. Sharing works in both
directions: devices on a shared network, including Guest or IoT, can also start
connections to the other site's shared networks and to devices in your Tailscale
network, as far as the other side's settings and your Tailscale access policy
allow. Devices and management pages on its upstream network are not exposed
through this connection. Remote web
management is a separate option: it allows the BpiRouter page and LuCI, still
with their normal sign-in requirements. It does not enable remote SSH or other
router services. Removing sharing or management permission disconnects affected
remote access; keep a local way to manage the router.

The page separates the running service, local permissions and observed route
approval. Devices reached this way normally use BpiRouter as their default
gateway. A device that uses another gateway or several network interfaces needs
a route back to the remote networks, and its own firewall must accept those
connections. An installed or approved route does not prove that a remote device
or its application is reachable. Unknown or stale information is not a current
approval or a clean conflict check. Check the Tailscale console and the target
service when access fails. The page does not report a verified direct/relay path;
connections may use either, and performance depends on the available path.

The page shows the reported node-key expiry date in your browser's local time.
An unavailable date is shown as unknown. There is no advance expiry reminder;
if the key is reported expired, an error asks you to reauthorize the device.
If the router restarts after the key has expired, the page may show only that
sign-in is required, without the expiry error. You can still get the sign-in
link and sign in again, then check the device and route approvals in the
Tailscale console.

A network shared by one site must not overlap any LAN, Guest or IoT network at
the other site, whether or not the other site shares it. Guest and IoT use the
same default ranges on every BpiRouter, so change one site's range before
sharing them. Overlaps are reported but are not automatically fixed or blocked;
they can stop local devices from reaching the Internet or the management page.
To recover, on the affected router disable remote networking or revoke the
conflicting route approval in the Tailscale console; on the sharing router,
stop sharing that network. Then change the range.

When an accepted remote LAN overlaps your local upstream network, traffic routed
by BpiRouter can go to the remote network instead.
To reach the local upstream device, connect directly to that upstream network;
if the client itself runs Tailscale, disconnect it or stop accepting subnet routes
there as needed. The router cannot see every network used by remote clients.

This feature shares IPv4 local networks by IP address; it does not configure remote
DNS or MagicDNS, or offer an exit-node option for sending all Internet traffic
through another router. Normal Internet access stays local in this supported setup. Extra routes
you approve on other nodes can change that behavior; BpiRouter does not filter
all such routes by address range or IP version. IPv6 subnet sharing and additional
public-address routes are outside this version's supported setup.

### VPN, dynamic DNS and advanced connections

In **Advanced**, administrators can import a WireGuard or OpenVPN client
configuration to connect to a VPN, configure a VPN server and create client
configurations. Remote access requires a reachable Internet address and suitable
provider/network settings; a VPN server cannot bypass a provider's restrictions
on incoming connections.

Dynamic DNS associates a domain with your changing Internet address. Choose
DuckDNS, No-IP, Dynu, Cloudflare or FreeDNS and fill in the credentials requested
for that provider. Requesting an update does not guarantee provider acceptance;
check the domain before relying on it for remote access. If the router is
connected behind another router, choose **Public address lookup** as the IP
address source; the WAN interface address is then a private address. Dynamic DNS
does not make an otherwise unreachable connection reachable.

From v1.6.1, the page shows the result of the latest update (succeeded, failed or
unknown), the time of the last successful update and the registered address (the
one the provider just accepted, or what the last check found in DNS); **Update now** sends an update to the provider even when the
address has not changed, and the public address lookup and the updates to every
listed provider are sent over HTTPS.
For Cloudflare, enter the full name of the record to update (for example
`home.example.com`; the router finds the zone itself), `Bearer` as the username
and an API token as the token. The token needs **DNS Edit** and **Zone Read**
permission for that zone. Create the A record in Cloudflare first and leave it
unproxied (DNS only).

Only expose services you intend to make public when configuring port forwarding
or firewall rules. Keep an alternative way to access the router while changing
network access settings. If a confirmation countdown appears, confirm only after
checking that the connection still works.

## Settings, firmware and help

Set the administrator password before using SSH or LuCI. SSH defaults to
the main LAN only. Administrators can turn it off in **System**. This may
interrupt SSH sessions. Compare HTTPS and SSH fingerprints with values
obtained over a trusted connection. In **Management access and port
forwarding**, check whether a service is listening and whether the local
firewall permits connections. Neither alone proves Internet reachability. The
same page lists port forwards and other openings to the WAN, such as VPN servers
and custom firewall rules.

In LuCI, generating a backup takes you to **System**. Sign in as a BpiRouter
administrator to download it. Settings backups exclude device traffic
history. An update that keeps settings may transfer only part of the history
or none. Check the migration message before confirming the upgrade.

Download a settings backup from **System** before significant changes. Backups
may contain passwords and keys: store them privately and do not send them with
a support request. Firmware updates, settings restore and factory reset are
administrator operations. A factory reset removes your settings.

Restoring a backup to a replacement router also restores any WAN MAC address
saved in that backup. Disconnect the old router before restoring: connecting
both routers to the same upstream network with the same WAN MAC can disrupt
connectivity. If you need to keep both routers in use on that network, configure
the new router separately instead of restoring the other router's full settings
backup. Restoring settings does not automatically assign a new WAN MAC address.

Remote-network identity is not included in a downloaded settings backup. A
replacement router must sign in separately; restoring to an already bound router
keeps that router's identity while applying the restored settings. Disabling
remote networking keeps the identity. **Unlink this router** disables remote
networking and removes the identity in use, but it does not remove every
identity copy kept on the router or delete the cloud device record. Before
handing over or retiring the router, perform a factory reset and delete the
device in the Tailscale console.

Keeping settings during an update preserves the current firmware's identity, if
it has one. If you return to older firmware without that identity and then update
again, sign-in is required again. Review route approval and remove obsolete cloud
devices as needed. Rolling back a settings trial does not undo account sign-in
or cloud approvals.

Follow the [installation guide](INSTALLATION.md) for v1.5-to-v1.6 migration.
OpenWrt One requires a complete reinstall using the new flashkit's serial loader;
neither an in-place update nor the old reset-button USB restore can migrate it.
Back up settings first. An upgrade image is not initial installation media.

After a firmware update, allow several minutes for startup and any automatic
restart to complete. Keep the power connected during this process. If the web
interface remains unavailable, follow the troubleshooting steps in the
[installation guide](INSTALLATION.md). Keep a way to reinstall the router;
rollback is not a substitute for a settings backup.

The standard OpenWrt web interface, LuCI, remains available for users who
prefer it at `https://192.168.100.1/cgi-bin/luci` (use the new address if you
changed the router's LAN address). Sign in as `root` with the same
administrator password. Do not change the same setting in both interfaces.
LuCI does not include Multi-WAN or WAN bandwidth shaping; manage them only in
BpiRouter. Changing them elsewhere may cause configuration conflicts or errors,
and BpiRouter does not guarantee automatic recovery.

From v1.6.1, the firmware includes kernel support for some software you may install yourself
through LuCI or `apk`: USB storage (including exFAT and NTFS), common USB
Ethernet adapters (Realtek RTL8152/RTL8153, ASIX AX88179), USB serial adapters
(FTDI, CP210x, CH341, PL2303 and CDC ACM, as used by Zigbee and Thread dongles),
compressed memory swap (zram), and the firewall features used by transparent
proxies. BpiRouter does not manage these devices: a USB Ethernet adapter is not
offered as an Internet connection or listed with the router's ports (configure
it in LuCI), and USB storage is not mounted automatically. Packages you install
yourself are not kept by a firmware update; install them again afterwards.

For product support, contact [Banana Pi](https://www.banana-pi.org/contact-us/)
or use its [official forum](https://forum.banana-pi.org/). Provide your exact
board model, product version, the action you took and the message shown.
Never send passwords, tokens, private keys or SIM identifiers.
