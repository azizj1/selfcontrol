# [SelfControl][website]

<p align="center">
    <img src="./.github/docs/screenshot.png" />
</p>

## What this fork adds

This fork of [SelfControlApp/selfcontrol](https://github.com/SelfControlApp/selfcontrol) adds a **morning block**: the first time you use your Mac each day, SelfControl asks for your password and starts a block, so the day starts without distractions. The app itself is unchanged; the feature is a launchd agent and a shell script in [`scripts/morning-block/`](./scripts/morning-block) that drive the stock `selfcontrol-cli`. It works with the official SelfControl release installed in `/Applications`.

### Install

```sh
cd scripts/morning-block
./install.sh 30          # block length in minutes; default 30
./install.sh --uninstall
```

Install on each Mac you use. Installing runs the check immediately, so expect a password prompt and a block right away unless one already ran today.

### Configure

`~/.config/morning-block/config`:

```sh
DURATION_MINUTES=30     # length of the morning block
DAY_STARTS_AT_HOUR=4    # use before 4am counts as the previous day
```

The blocklist is whatever is saved in the SelfControl app at the time the block starts.

### How it works

```
 login / wake / every 2 min
            │  (launchd: RunAtLoad + StartInterval; missed
            │   intervals during sleep fire once on wake)
            ▼
   ┌──────────────────────┐   yes
   │ stamp == today?      ├──────► exit
   └─────────┬────────────┘
             │ no
   ┌─────────▼────────────┐   yes
   │ screen locked?       ├──────► exit (retry in 2 min)
   └─────────┬────────────┘
             │ no
   ┌─────────▼────────────┐   yes
   │ block already on?    ├──────► write stamp, exit
   └─────────┬────────────┘
             │ no
   export app blocklist ──► blocklist.selfcontrol
             │
   write stamp (cancelling the prompt skips today)
             │
   selfcontrol-cli start --blocklist … --enddate now+N
             │
             ▼
   macOS password prompt ──► daemon starts the block
```

| Path | Purpose |
| --- | --- |
| `~/.local/bin/selfcontrol-morning-block` | the script launchd runs |
| `~/Library/LaunchAgents/com.<user>.selfcontrol-morning-block.plist` | the launchd job |
| `~/.config/morning-block/config` | duration and day boundary |
| `~/Library/Application Support/morning-block/` | daily stamp and exported blocklist |
| `~/Library/Logs/selfcontrol-morning-block.log` | log |

Test without starting a block: `scripts/morning-block/morning-block.sh --dry-run --force`.

## About

SelfControl is a free and open-source application for macOS that lets you block **your own** access to distracting websites, your mail servers, or anything else on the Internet. Just set a period of time to block for, add sites to your blocklist, and click "Start Block". Until that timer expires, you will be unable to access those sites—even if you restart your computer or delete the application.

## Credits

Developed by [Charlie Stigler](http://charliestigler.com), [Steve Lambert](http://visitsteve.com), and [others](https://github.com/SelfControlApp/selfcontrol/graphs/contributors). Your contributions very welcome!

SelfControl is now available in 12 languages thanks to [the fine translators credited here](https://github.com/SelfControlApp/selfcontrol/wiki/Translation-Credits).

## License

SelfControl is free software under the GPL. See [this file](./COPYING) for more details.

## Building For Development

Users should always download the latest version of SelfControl from [our website][website]. If you want to contribute to SelfControl, you'll need to learn to build it for development. This can only be done on a Mac running a modern version of macOS.

1. Clone the SelfControl repo from GitHub.
2. Make sure you have a recent version of Xcode and the Xcode command-line tools installed.
3. Install [CocoaPods](https://cocoapods.org/): `sudo gem install cocoapods`
4. Install the SelfControl dependencies using CocoaPods: `pod install`
5. Open the `selfcontrol.xcworkspace` file (**NOT** `selfcontrol.xcodeproj`)
6. Build and run (you may need to update/remove code signing settings to make it build properly)

[website]: https://selfcontrolapp.com/
