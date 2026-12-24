# Glance
<img width="220" height="220" alt="Gemini_Generated_Image" src="https://github.com/user-attachments/assets/955266cb-b361-4565-904a-c96b834c2db4" />


Sometimes you just need something from your PC or phone in front of you
map or puzzle from a game, screanshot  of your desktop, a Wikipedia page, a
drawing reference. Since im using my Kindle all the time and it was just laying here... 
what would be better then just click a button and send a temporary screanshot there that deletes itself automatically
so it doesnt take space up. 

Take a screenshot or pick a photo, send it from your browser
and it shows up  on your Kindle.No pernament storage in ur device.

It is meant for temporary pictures, with an optional clock on top. It shows
PNG and JPEG files only, not a web browser or screen mirroring.

Made in mind for touchscreen Kindles with KOReader 2025.10 or newer
<img width="485" height="1071" alt="image" src="https://github.com/user-attachments/assets/109602a9-b4fe-49ca-a039-a3f99fec0c7f" />
<img width="1193" height="808" alt="image" src="https://github.com/user-attachments/assets/f2248bf8-01b8-4382-a29b-e9e790c1fe20" />




Built by Michal Krejčí and corrections stevewilldoot69 (Discord: *musasenpai*)if errors occure pls send me ur crashreport on discord or redddit u/musasenpaii

Version: 2.0, working on PaperWhite 10th gen 2018 /4gb storage

## 

## First plugin I made

* this is the first plugin i ever made so im sorry if any errors occure.Tested only on a Kindle Basic (2019) 10th gen. No known errors 



## Install

1. Connect the Kindle to your computer.
2. Copy the whole `glance.koplugin` folder into `koreader/plugins/`.
3. Eject and restart KOReader if files were sent wirelessly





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

In the future, I'm planning to add an option to connect with glance.local or smt simillar (mDNS) instead of needing to type out your IP adress... truthfuly
no idea how to do that so we keep that for next version haha 

Thank you for trying my plugin out o7 please send me your expirience with it on 
discord: musasenpai
reddit:u/musasenpaii

