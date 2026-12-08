# Android TV Debloat

Make an Android TV faster, cleaner and more private, from a Windows PC on the same Wi-Fi, with no root and no USB cable.

The project was built and tested on a **Sony Bravia 4K (Android TV 9, 2 GB RAM)**. The tracker and bloat lists target Sony and Google TV packages. The scripts skip any package your TV doesn't have, so they're safe to try on other Android TVs.

![Home screen after the cleanup](docs/home-screen.png)

## What it does

| Step | Script | Result |
|---|---|---|
| Find the TV | `find-tv.ps1` | Scans your network for TVs with ADB enabled |
| Remove trackers | `debloat.ps1` | Disables Samba TV (ACR viewing tracker), Sony/Qterics analytics and crash reporters |
| Remove bloat | `debloat.ps1` | Disables Sony Select ads, demo mode, hotel/business-display services, help apps and unused Google apps |
| Speed up the UI | `debloat.ps1` | Sets system animations to 0.5× |
| Clean home screen | `set-launcher.ps1` | Replaces the ad-filled stock launcher with [Projectivy Launcher](https://play.google.com/store/apps/details?id=com.spocky.projengmenu) |
| Remote control from the PC | `tv-remote.ps1` | Presses remote buttons (including press-and-hold) and screenshots the TV |
| Undo | `restore.ps1` | Re-enables everything |

### Results on the test TV

| | Before | After |
|---|---|---|
| Free memory (of 2 GB) | ~450 MB | ~765 MB |
| Trackers running | Samba TV, Sony/Qterics analytics, 3 crash reporters | none |
| Packages disabled | 0 | 30 |
| Animations | 1× | 0.5× |

## Is it safe?

- Packages are **disabled for the user** (`pm disable-user --user 0`), not deleted. The system partition is never touched, so everything comes back with `restore.ps1` or a factory reset.
- Core packages are never touched: Play Store, Google Play services, Settings, picture/sound, HDMI inputs, the tuner, the remote, system updates, WebView and the keyboard.
- Every disabled package is logged to `disabled-packages.log`, so you always know what changed.

## Setup

1. **Turn on developer options on the TV:** go to *Settings → Device Preferences → About*, highlight **Build** and press OK 7 times.
2. **Turn on Network debugging:** go to *Settings → Device Preferences → Developer options* and switch on **Network debugging** (on some TVs it's called *ADB debugging*).
3. **Get ADB:** download [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools) and unzip it into this folder, so you have `.\platform-tools\adb.exe`. (It also works if `adb` is already on your PATH.)
4. **Allow PowerShell to run the scripts** in this window only:
   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass
   ```

## Usage

```powershell
# 1. Find your TV's IP address
.\scripts\find-tv.ps1

# 2. Preview what would be disabled (changes nothing)
.\scripts\debloat.ps1 -TvIp 192.168.1.50 -DryRun

# 3. Disable trackers and bloat. The first time, a prompt appears on the TV: tick "Always allow" and press Allow.
.\scripts\debloat.ps1 -TvIp 192.168.1.50

#    Also disable the optional list (Discover, recommendations, Google TV movies, YouTube Music, Prime Video)
.\scripts\debloat.ps1 -TvIp 192.168.1.50 -IncludeOptional

# 4. Switch to Projectivy Launcher (run it twice: the first run opens the Play Store page so you can press Install)
.\scripts\set-launcher.ps1 -TvIp 192.168.1.50

# 5. Restart the TV so persistent services stop
.\platform-tools\adb.exe -s 192.168.1.50:5555 reboot
```

Edit the files in [`packages/`](packages) to choose what gets disabled. Each line has a comment explaining the package, and [`optional.txt`](packages/optional.txt) lists more candidates (Google Assistant, Chromecast, DLNA, HbbTV) that are commented out by default.

### Undo

```powershell
.\scripts\restore.ps1 -TvIp 192.168.1.50                          # everything in disabled-packages.log
.\scripts\restore.ps1 -TvIp 192.168.1.50 -Package tv.samba.ssm    # just one package
.\scripts\restore.ps1 -TvIp 192.168.1.50 -ResetAnimations         # animations back to 1x
```

### Controlling the TV from your PC

```powershell
.\scripts\tv-remote.ps1 -TvIp 192.168.1.50 -Keys home,'d*2',ok     # Home, down twice, OK, then a screenshot
.\scripts\tv-remote.ps1 -TvIp 192.168.1.50 -Keys hold              # press and hold OK (opens context menus)
```

Keys: `u d l r ok back home hold`. Screenshots are saved to `.\screenshots\`.

The script injects raw events into the remote's input device instead of using `input keyevent`. That's the only reliable way to do a press-and-hold, which Projectivy needs for its tile menu (Hide, Move, and so on). The default device and key codes are for Sony/MediaTek TVs; see the comments in the script to adapt it to another TV.

## Recommended Projectivy settings (Apple TV-style look)

Open them with *gear icon → Projectivy settings*.

- **General:** turn off *Enable channels*, *anonymous usage reports* and *anonymous crash reports*.
- **Appearance → Status bar → Icons:** turn off battery and connectivity, so only the clock is left.
- **Appearance → Cards:** rounded corners up 2 steps, card size 120%, ripple effect off.
- **Appearance → Wallpaper:** keep the rotating photos, set *Image transition* to *Fade*. Under *Picture adjustment*, set brightness to -30 and shadow overlay to about 70%.
- **Edit categories:** hide *Inputs*, *Display*, *Applications*, *System* and *About*. Turn on *Grid* for *TV Apps*.
- **Hide tiles you don't use:** press and hold OK on a tile → *Hide*.

## Known limitations

- **Some Sony services can't be stopped without root.** `discovery`, `b2b.rs232csupport` and `b2b.vendorprotocol` are marked *persistent*: Android starts them at boot even when they're disabled, and the firmware reinstalls them if they're uninstalled for the user. They stay disabled, so their features don't work, but they still use about 130 MB.
- **Network debugging lets devices on your network connect to the TV.** Only computers you approve on the TV's screen are accepted, but switch it off in Developer options when you're done.
- **A firmware update may re-enable some packages.** Run `debloat.ps1` again afterwards.

## Disclaimer

This project is not affiliated with Sony, Google, Samba TV or Projectivy. Use at your own risk. Everything here is reversible, but test with `-DryRun` first.

## License

[MIT](LICENSE)
