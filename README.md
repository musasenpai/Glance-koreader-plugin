# Glance

Sometimes you just need something from your PC or phone in front of you
map or puzzle from a game, screaanshot  of your desktop, a Wikipedia page, a
drawing reference.

Take a screenshot or pick a photo, send it from your browser
and it shows up  on your Kindle.No pernament storage in ur device.

It is meant for temporary pictures, with an optional clock on top. It shows
PNG and JPEG pictures only, not live web pages or screen mirroring.

For touchscreen Kindles with KOReader 2025.10 or newer.



Built by Michal Krejčí and corrections made by AI (Discord: *musasenpai*)if errors occure pls send me ur crashreport on discord 

Version: 2.0, working on PaperWhite 10th gen 2018

## 

## First plugin I made

* this is the first plugin i ever made so im sorry if any errors occure. Im not reponsible for demage of your device.



## Install

1. Connect the Kindle to your computer.
2. Copy the whole `glance.koplugin` folder into `koreader/plugins/`.
3. Eject and restart KOReader





## Set the gesture

Gear icon > Taps and gestures > Gesture manager > pick a gesture >
General > **Start Glance**



## Use

1. Join the Kindle to Wi-Fi.
2. Start with your gesture, or Tools > More tools > Glance > Start.
3. Type the "Connect to:" address into a browser on the same network
(for example `http://192.168.1.25:8089`). It is also in Glance > Address.
4. Paste, drop or choose a PNG or JPEG picture. It is resized in the browser
to suit your screen



Controls: Clock, Fit/Fill, picture direction, clock direction, Keep showing,
Save (with a name), saved list (tap to show, × deletes at once), End session,
light/dark switch.



The session **ends when you tap the Kindle,** press End session, **press the power
button**, close the tab (about 8 seconds later for purposes of a refresh tab), or after 3 minutes of silence
(also if no browser ever connects).
With **Keep showing** on, closing the tab and silence are ignored; use this on
phones, which pause background tabs or to keep Glance open for longe period of time





## Fixed address

In your router, reserve an IP for the Kindle (DHCP reservation), then bookmark
it. On a phone hotspot the address is different; check Glance > Address.



## Good to know

* The connection has **NO PASSWORD OR ENCRYPTION**. **Anyone on the same Wi-Fi can
see and control it while it runs, so use networks you trust.**
* While running, the Kindle stays awake, which drains the battery faster
* The last picture and saved pictures are kept in `koreader/glance/`
* The Kindle may pause briefly while receiving a picture.
* A damaged picture is rejected and the previous one stays.
* With Keep showing on, losing Wi-Fi does not end the session. Tap to close.



## Troubleshooting

* **Not in the menu:** check the path is `koreader/plugins/glance.koplugin/main.lua`.
* **Page does not load:** same Wi-Fi? Include `http://` and `:8089`. Some
hotspots and guest networks block devices from reaching each other.
* **Error or crash:** send the end of `koreader/crash.log`.



## Files (for improving it)

* `main.lua`: menu and gesture action
* `glance\\\\\\\_session.lua`: start/stop, auto-close, clock, web routes
* `glance\\\\\\\_server.lua`: small HTTP server
* `glance\\\\\\\_view.lua`: drawing on the screen
* `glance\\\\\\\_store.lua`: pictures and settings
* `web/`: browser page and logo



## Intended behaviour

Start only from the menu or gesture (no auto-start). Returns to the book or library afterwards. Clock sits in a box over the picture with the date
as `13.04.2004`, no battery on purpose. Picture and clock rotate separately. No grayscale
conversion. The address shows small until a browser connects.

