# TanuX Dock · Rev C1

**29 December 2026 · Design decision and bench status**

[Hardware and CAD](HARDWARE.md) · [Itemized parts](PARTS.md) · [Test results and build order](VALIDATION.md) · [Platform roadmap](../PORTABILITY-PC-DOCK.md)

The first online browser will use one ESP32-S3 service on both editions. The Game Boy Color gets a synchronous link and the ThinkPad gets a full RS-232 connection. Either can connect first. Both can browse at once and exchange files without a third computer.

**Next test** — Boot the ThinkPad cold and warm with the isolated COM1 changes. Then test the Pico against a simulated Game Boy clock. Use current-limited bench power. The [hardware gates](VALIDATION.md) remain open. Only the two inert sizing blocks are cleared for printing. Keep live cells out of the enclosure and defer the carrier order.

<img src="assembly.png" width="480" alt="Exploded CAD study with the fitted console pocket on the lid, keyboard bridge in copper and two support rails in the lower tray">

*Engineering model. The copper colour identifies the keyboard bridge. Its material and fastener fit still need testing.*

## What connects where

| Service | Game Boy Color | x86 laptop |
|---|---|---|
| Physical link | Intact link cable to a replaceable socket. The handheld supplies the clock. | COM1 to the dock's female DE-9 DCE through a fully wired straight-through cable. |
| Internet | ESP32 fetches and reduces pages for the small display. | Same service with an independent request queue. The dock is the only planned internet path for the first version. |
| Input | CardKB, trackball and buttons. Keep joypad and on-screen fallback. | Keep the laptop's own keyboard and pointer. |
| Dock storage | Browse microSD files and load approved apps. | Access a separate shared folder. |
| Peer files | List, push or pull while the laptop is present. | List, push or pull while the handheld is present. |
| No dock | Offline apps, local saves and standalone development. | Offline apps and local files. |

The laptop has wired Ethernet and no Wi-Fi. Using the same dock request interface keeps the browser independent of a native Xircom driver, TCP/IP stack and host TLS implementation. Those can follow later. This does not change the [offline 1.0 goal](../ROADMAP.md) or make a PC necessary to use the handheld.

## How requests should work

- **Web.** Start with local documents and a lightweight [HTML 2–4 subset](../LONG-TERM-APPLICATIONS.md). The ESP32 handles Wi-Fi, DNS, HTTP, TLS certificate and hostname checks, HTML simplification and optional image downscaling. Fail closed on clock or certificate errors. Limit response size, processing time and memory. Each host owns navigation, layout and history. Future apps can reuse the same service.
- **Sessions.** Negotiate version, host identity, service capabilities, maximum frame and display limits. Keep independent session IDs, queues, credits and timeouts. Disconnecting one host cancels its outstanding work. Reconnecting requires a fresh session. Local storage and peer transfers must survive loss of Wi-Fi.
- **Input.** The Pico handles timing even during Wi-Fi or SD stalls. The handheld polls while idle and prioritizes keys and clicks over bulk traffic. Coalesce pointer movement. Use the [shared input contract](../INPUT.md). Check the stock CardKB character stream before promising key-up, modifier or repeat semantics. Restore handheld controls on detach.
- **Peer transfer.** Offer FTP-like operations over the local framed links. Keep this service off the public network. Expose only explicitly shared directories. Validate paths, limit one writer per destination, confirm replacement, stage data and verify the final length and hash before publishing. Preserve the old file across interrupted writes. Use request IDs, sequence checks, ACKs and bounded retries so a duplicate request cannot apply a write twice.
- **Serial console.** Keep the later raw field terminal mode mutually exclusive with framed PC traffic on the same port. Device output must never trigger dock commands.

The proposed service envelope adds a channel and request ID above the [bench decoder](VALIDATION.md). No wire ABI is frozen. The isolated serial experiment does not implement the production browser, dock firmware or file service.
