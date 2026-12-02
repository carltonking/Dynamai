<p align="center">
  <img src="docs/assets/readme/icon.png" width="128" alt="The Dynamai icon: six linked squares on black">
</p>

<h1 align="center">Dynamai</h1>

<p align="center">
  A Dynamic Island for your Mac, your AI agents in one window,<br>
  and the job of a dozen paid utilities behind a single menu bar icon.
</p>

<p align="center">
  <a href="https://github.com/carltonking/Dynamai/releases/latest/download/Dynamai.dmg"><img src="https://img.shields.io/badge/Download-Dynamai.dmg-black?style=for-the-badge&logo=apple" alt="Download Dynamai.dmg"></a>
</p>

<p align="center">
  <sub>Apple Silicon, macOS 14 or later. The first time you open it, macOS asks you to allow it in System Settings → Privacy &amp; Security → <b>Open Anyway</b>. <a href="https://github.com/carltonking/Dynamai/releases/latest">Release notes and install steps</a>.</sub>
</p>

<p align="center">
  <a href="#set-up-on-a-new-mac">Install</a> ·
  <a href="#everything-it-does">Features</a> ·
  <a href="#private-by-default">Privacy</a> ·
  <a href="#license">License</a>
</p>

<p align="center">
  <a href="#1-what-you-need"><img src="https://img.shields.io/badge/macOS-14%2B%20Apple%20Silicon-black" alt="macOS 14 and newer, Apple Silicon"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0--or--later-blue" alt="License GPL 3.0 or later"></a>
</p>

Dynamai is a native macOS app that lives in your menu bar and around your camera notch. It turns the notch into a Dynamic Island for music, calendars, notes, timers and controls. It puts your AI agents in one place, whether they run on this Mac or answer you over iMessage. And it replaces the utilities Mac users usually buy one by one, with no account, no telemetry and no subscription.

<p align="center">
  <img src="docs/assets/readme/island-home.png" width="720" alt="The Dynamic Island open on its home page: now playing, the next event and system stats as widgets">
</p>

Per app volume, a real system monitor, a better app switcher, window snapping, Dock previews, clipboard history, text snippets, a file shelf, an uninstaller. Everything is local, and everything can be switched off.

## Highlights

- **Dynamic Island.** The camera notch opens into pages for widgets, music, calendar, notes, timers, files, the clipboard and more. Each page has its own shortcut, and one shortcut always brings you back to the widgets.
- **One window for every agent.** Talk to Hermes running on this Mac, Siri on Apple's on-device model, Meta's Muse, and iMessage agents such as Instinct, Poke and Brea, side by side. Replies arrive like messages, with timestamps, link previews, tapbacks, inline replies and an unread dot.
- **Your Obsidian notes, in the island.** Edit any note in your vault with Obsidian-style live formatting, math, tables and embeds, and jump between starred notes with ⌘1 to ⌘9.
- **A calendar you can read at a glance.** Week strip, month grid, agenda and a scrolling day timeline, with countdowns to your next event.

<p align="center">
  <img src="docs/assets/readme/island-agents.png" width="720" alt="The agent window: a sidebar of agents, a conversation with timestamps, a link preview card and the message field">
</p>

<p align="center">
  <img src="docs/assets/readme/island-notes.png" width="49%" alt="An Obsidian note in the island with starred notes on the top row">
  <img src="docs/assets/readme/island-calendar.png" width="49%" alt="The calendar's day timeline with overlapping events side by side and a line at the current time">
</p>

## Install only what you use

Choose individual features or start with a preset. Uninstalled features stop loading and disappear from the interface; reinstalling restores their settings. Setup asks only for the permissions your choices need.

Reorder or hide panel sections, choose a compact layout, and export settings to another Mac. The app supports more than a dozen languages.

## Everything it does

### Sound

- **Volume mixer.** Set volume per app, boost quiet audio past 100%, and pin or reorder favorites. No audio driver required.
- **Per app output.** Play music through speakers while a call uses your headset.
- **Output switcher.** Switch audio outputs with a shortcut and lower the volume when headphones disconnect.
- **Microphone tools.** Choose a preferred input, adjust its level on supported devices, and mute all microphones with one shortcut.
- **Music app blocker.** Prevent unwanted Music launches after detected playback-button presses. Requires Accessibility.

### Know what your Mac is doing

- **System monitor.** CPU, GPU, memory, temperatures, battery health and power use, with history graphs and a view of energy-hungry apps.
- **Fan Control (beta).** Set manual fan speeds or temperature curves and monitor live RPM.
- **Menu bar readouts.** Put your chosen readings, usage bars, battery time or fan speed directly in the menu bar.
- **Network.** See live traffic, session totals and your local IP address, or run a speed test.
- **Alerts.** Get notified about sustained CPU load, high temperatures, memory pressure, low disk space or low battery.

### Windows and the Dock

- **App switcher.** Switch between apps and windows with live previews, search and display filters. A simpler mode works without screen capture.
- **Window layout.** Snap windows into layouts, move them between displays and restore earlier positions using shortcuts, screen edges or modifier-drag gestures.
- **Dock Preview.** Hover over Dock icons to preview windows across desktops. Switch, close, move or snap them from the preview.
- **Dock clicks.** Click an active app's Dock icon to minimize, hide or cycle through its windows.
- **Maximize windows.** Use the green button to fill the screen without creating another Space.
- **Fixed Space order.** Keep Spaces in the order you set instead of rearranging them by recent use. Turning it off restores your previous setting.
- **Quit on close.** Quit selected apps when their last window closes.
- **Quit and close protection.** Prevent accidental ⌘Q or ⌘W with a hold, double press or extra modifier, per app.

### Keyboard and mouse

- **Text snippets.** Expand short triggers into text with clipboard, date and time variables, or insert snippets from a searchable menu.
- **Smooth scrolling.** Give your mouse wheel a fluid glide with adjustable speed and response.
- **Pointer acceleration.** Disable mouse acceleration and restore your previous setting when turned off.
- **Linear scrolling.** Make every mouse wheel notch scroll the same number of lines, however fast the wheel spins.
- **Focus follows mouse.** Bring the window under the pointer forward after an adjustable pause.
- **Scroll direction.** Invert vertical and horizontal mouse scrolling independently of the trackpad.
- **Scroll sideways while holding a key.** Turn vertical wheel movement into horizontal scrolling while holding a chosen key.
- **Side buttons.** Use mouse Back and Forward buttons in Finder, browsers and compatible apps.
- **Mouse button shortcuts.** Assign keys to extra buttons and side wheels, or use button-drag gestures for Spaces and Mission Control.
- **Middle click.** Turn a three-finger trackpad press into a middle click.
- **Apps to leave alone.** Exclude chosen apps from mouse enhancements.
- **Extra click filter.** Ignore accidental rapid clicks from worn mouse buttons without delaying normal clicks.
- **Key debounce.** Filter repeated letters caused by a worn keyboard.
- **Super key.** Use Caps Lock or a right-side modifier as a shortcut combination, with a separate tap action and app exclusions.
- **Keyboard shortcuts.** Manage feature shortcuts in one place, including optional takeover of supported macOS shortcuts while a feature is active.

### Clipboard, files and links

- **Clipboard history.** Search local text, image and file history, pin favorites, preview entries and paste with shortcuts.
- **Auto clear clipboard.** Clear the system clipboard after a delay, sleep or lock, while keeping saved history.
- **Paste as plain text.** Paste without formatting while preserving the original clipboard content.
- **Shelf.** Park files, text and links near your cursor while dragging, then drop or share them later.
- **Finder shortcuts.** Move files with ⌘X and ⌘V, rename with F2, or paste copied images as PNG files.
- **Clean URL.** Remove tracking parameters from links, manually or automatically.
- **Disk image installer.** Install an app from a mounted disk image and eject it, with optional download cleanup.

### Everyday tools

- **Dynamic Island.** Keep music, notifications, calendars, timers, downloads and everyday controls around the camera cutout, or a simulated one on other Macs. The home page holds swipeable screens of widgets. Customize sections and shortcuts, with optional lyrics, a live equalizer, camera preview, a calculator and file tools.
- **Agent window.** Every agent's conversation on one screen, with a sidebar to switch between them (⌘1 to ⌘9) and drag to reorder:
  - **Hermes**, a coding and computer agent that runs on this Mac and keeps one session across launches.
  - **Siri**, on Apple's on-device language model, with tools for your calendar, reminders, mail and weather.
  - **Muse**, carried by Meta's Muse app, which Dynamai opens in the background when needed.
  - **iMessage agents** (Instinct, Sauna, Rho, Caddy, Rene, Folk, Poke and Brea), where the page is your real Messages thread, the same one as on your phone.

  Messages show their time, links open as preview cards, and you can attach files, react, reply by swiping right or dictate. Replies can be read aloud. A reply that lands while you are elsewhere shows the agent's icon by the camera, and texts that arrived while your Mac slept join the thread quietly instead of all announcing at once.
- **Calendar.** See your week, a month grid, an agenda of what is coming up, or a day timeline that scrolls through the hours with overlapping events side by side and a line at the current time. Count down to the next event in the closed island.
- **AI agents.** Follow Claude, Codex, OpenCode and GitHub Copilot in the Dynamic Island: plan limits and when they reset where available, tokens, API value, models, projects and live work, with a notice when a long task finishes. Codex's banked resets can be used from there too, and each extra Codex account (`CODEX_HOME`) can have a limits card of its own. Copilot uses local CLI/app session logs; its token totals update when shutdown metrics arrive, and aggregate API-value estimates use base rates.
- **Command Bar.** Search apps, windows, files, clipboard history, snippets and app menu commands from one field. Calculate, convert units, find emoji or run saved scripts.
- **Quick panel.** Open a floating palette of favorite tools with ⌃⌘V.
- **Quick toggles.** Switch appearance, hide desktop icons, eject disks, empty the Trash, lock the screen and more.
- **Radial menu.** Open a customizable wheel of apps, files, shortcuts and tools around the pointer, with profiles and submenus.
- **Notes (Obsidian).** Write in your Obsidian vault from a floating window or the Dynamic Island, with live Markdown formatting, wikilinks, math, tables, embeds and code colouring. Star notes to keep them on the island's top row and open them with ⌘1 to ⌘9. Changes made in Obsidian or synced by iCloud show up within a second.
- **Cleaning Mode.** Lock keyboard input while cleaning, with a black screen or a small visible indicator.

### Capture and create

- **Screen capture.** Switch between screenshots, recording, text recognition and color picking in one selector with a pixel magnifier.
- **Screenshot.** Capture an area, window, screen or scrolling page. Annotate, crop, redact, add backgrounds and watermarks, pin captures, send them through the Share menu or share an expiring link.
- **Screen recording.** Record with separate system-audio and microphone tracks. Trim, cut, add automatic zooms, blur private details and export video or GIFs, or share an expiring link.
- **Camera preview.** Check your camera in a floating mirror or Dynamic Island before a call, with ⌃⌥⌘W.
- **Copy text from screen.** Recognize text offline from any screen area, or read a QR code.
- **Color picker.** Copy a screen color as HEX, RGB, HSL or SwiftUI code.
- **Media tools.** Compress and edit videos, batch-convert images, add watermarks, make GIFs and extract text, all locally.

### App management

- **App updates.** Check store apps, package-managed apps and supported developer feeds in one list. Install managed updates together or open an app's own updater.
- **Cleaner.** Remove caches, logs and app leftovers, manually or on a schedule.
- **Messaging downloads.** Review, organize or move messaging downloads to the Trash using retention rules.
- **Uninstaller.** Remove apps and review their related caches, preferences and helpers before moving them to the Trash.
- **Homebrew manager.** Search, install and remove formulae and casks without opening a terminal.
- **Port manager.** Find processes listening on network ports and stop them with Kill Process when installed.

### Energy and display

- **Keep awake.** Keep your Mac working on a timer, with the lid closed, or while selected apps, power or external displays are present. A dedicated engine keeps long jobs alive through lid closes and can fail over to a phone hotspot when the network drops.
- **Displays.** Control individual displays and brightness, with hardware control where supported, half or quarter steps for the brightness keys, optional extra dimming below a monitor's minimum, and software dimming as a fallback.
- **Extra brightness.** Use a MacBook Pro XDR display's HDR headroom to go beyond its normal maximum brightness.
- **Bluetooth on sleep.** Disconnect Bluetooth during sleep and restore it on wake only if Dynamai turned it off.

## Uninstall

To remove Dynamai completely, including its settings and permissions:

```sh
./Tools/uninstall.sh
```

## Private by default

Dynamai is local-first, with no account, analytics or tracking, and it never checks for updates or sends feedback. The network is touched only by things you can see: the speed test, Homebrew actions, optional online lyric lookup and temporary screenshot or recording links. The full story is in the [privacy notes](docs/PRIVACY.md).

Permissions get the same treatment. Every one is optional, the app explains each in plain words, shows which features actually use it, and even tells you when a permission you granted is no longer needed by anything, with a shortcut to revoke it.

See the [permissions guide](docs/PERMISSIONS.md) for which features need access and what remains available without it.

## Set up on a new Mac

Dynamai is source only: there are no published downloads or automatic updates. You build it on your own Mac, which takes a few minutes.

### 1. What you need

- A Mac with Apple Silicon (M1 or newer)
- macOS 14 Sonoma or newer
- Swift 6.0 or newer, from either Xcode 16 or newer, or the Command Line Tools (`xcode-select --install`). Check with `swift --version`.
- Git, which comes with the Command Line Tools

### 2. Get the code

```sh
git clone https://github.com/carltonking/Dynamai.git
cd Dynamai
```

### 3. Give it a stable signature

macOS ties every permission you grant (Accessibility, Screen Recording and the rest) to the app's signature. A build signed differently each time loses them on every rebuild, so sign it with one identity that stays put:

```sh
./Tools/setup-signing.sh
```

This creates a free, self-signed certificate in your login keychain, once. `build.sh` runs it for you if you skip this step.

Fan Control is the one exception: its helper runs with system privileges, and macOS only starts it under an Apple-issued certificate. To use it, sign in with a free Apple ID in Xcode (Settings, Accounts), add an **Apple Development** certificate (Manage Certificates, +), and build again. `build.sh` prefers that certificate whenever it is in your keychain. Everything else works with the self-signed one.

### 4. Build and install

```sh
./build.sh --install        # builds Dynamai and installs it into /Applications
```

The first build compiles everything and takes a few minutes; later builds are much faster. To build without installing, run `./build.sh`; the app lands in `build/stage.noindex/Dynamai.app`. Open Dynamai from /Applications: it lives in the menu bar.

### 5. Grant permissions as you go

Every permission is optional. macOS asks the first time a feature needs one, and Dynamai's setup shows which features use which. The ones most features ask for:

- **Accessibility**: window layout, the switcher, scrolling, Dock and keyboard features
- **Screen Recording**: screenshots, screen recordings, window previews and copying text from the screen
- **Full Disk Access**: the Messages agents (reading their replies) and a deeper uninstaller scan
- **Automation** (Messages, Mail, Music…): asked by the features that control those apps

The [permissions guide](docs/PERMISSIONS.md) lists every one in plain words.

### 6. Your own agents and accounts (optional)

Nothing personal is built into Dynamai: an agent page has no one to talk to until you tell it who, and what you enter stays on your Mac, left out of settings backups. Pages you do not use can be hidden in Settings, Dynamic Island.

- **Instinct, Poke and the other Messages agents** (Settings, Dynamic Island): turn a page on and enter the phone number or e-mail you text that agent at. They talk through Messages, so they need Full Disk Access to read replies.
- **Hermes**: talks to the `hermes acp` command on your Mac, or over iMessage if you enter its number.
- **Vertus** reaches a VERTUS hub, if you run one. On this Mac the hub writes its token to `~/.vertus/token` and listens on `127.0.0.1:8787`. For a hub on another machine, put its address in `~/.vertus/remote-hubs/cloud.url` and its token in `~/.vertus/remote-hubs/cloud.token`.

To update later, `git pull` and run `./build.sh --install` again.

### Developing

```sh
./build.sh                  # build Dynamai
./build.sh --install        # build it and install it into /Applications
./build.sh --test           # run every test suite
```

The [contributing guide](CONTRIBUTING.md) covers the layout and conventions.

## When something misbehaves

See [troubleshooting](docs/TROUBLESHOOTING.md) for launch problems, permissions and missing previews.

## Documentation

- [Privacy](docs/PRIVACY.md), what does and does not leave your Mac
- [Permissions](docs/PERMISSIONS.md), every macOS permission in plain words
- [Troubleshooting](docs/TROUBLESHOOTING.md), the common fixes
- [Contributing](CONTRIBUTING.md), build, layout and conventions

## License

[GPL 3.0 or later](LICENSE). Copyright notices for the code Dynamai builds on are kept in the source files, as the license requires.

Dynamai is a fork of [Vorssaint Utils](https://github.com/vorssaint/vorssaint-utils) by Vorssaint and its contributors, released under the same license. Its menu-bar hiding builds on [Hidden Bar](https://github.com/consolelabs/hidden) by Console Labs, and the Messages agents use [imsg](https://github.com/openclaw/imsg) (MIT), shipped unmodified with its license.
