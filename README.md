# Zigrika
Server Emulator for Wuthering Waves targeting 3.8 BETA (3.7 LIVE on `lts`).
![title](assets/img/screenshot.png)

# Features
- Exploration
- Working Characters

More features are actively being worked on, so stay tuned!

# Getting Started
## Requirements
- Zig 0.16.0 [Linux](https://ziglang.org/download/0.16.0/zig-x86_64-linux-0.16.0.tar.xz)/[Windows](https://ziglang.org/download/0.16.0/zig-x86_64-windows-0.16.0.zip)

#### For additional help, you can join our [discord server](https://discord.xeondev.com)

## Setup
### BinData Setup
1. Go to [BinData repository's releases](https://git.xeondev.com/WavyRooms/zigrika-bindata/releases) and grab the latest release corresponding to the server's/client's version.
2. Go to `assets` in `zigrika` and delete the old BinData folder if there is one.
3. Put the zip in `assets` and unzip it, it should create a BinData folder.
4. Delete the zip.

It should be "zigrika/assets/BinData" if done correctly.
### Building from source
Make sure Git is installed before running the commands below.

#### Linux
```sh
git clone https://git.xeondev.com/WavyRooms/zigrika
cd zigrika
. ./envrc # In case you don't have zig installed, `envrc` can do this for you.
zig build serve-all
```
#### Windows
```sh
git clone https://git.xeondev.com/WavyRooms/zigrika
cd zigrika
.\start-zigrika.cmd
```

### Logging in
Depending on the version the private server currently targets, you may need to get the client from a third-party (if it's a BETA) OR get the client from Kuro's official launcher (or steam) (if it's LIVE).

NOTE: If the game shows the error "failed to get patch list" upon opening the game while the server is open, try editing `state/cfg/index/aiHbMg6p7W25f2s5lN3w02kAehuaavii/Windows/VideoConfig.json` to have `12BC418C58914A0769498784F5BB58EC533E9309` in IndexSha1. Report this to PeeBee inside the Discord if this occurs.

Next, you have to apply the necessary [client patch](https://git.xeondev.com/WavyRooms/helios). Follow the instructions from the patch's README.

## Community
- [Our Discord Server](https://discord.xeondev.com)
- [Our Telegram Channel](https://t.me/reversedrooms)

## Donations
Continuing to produce open source software requires contribution of time, code and -especially for the distribution- money. If you are able to make a contribution, it will go towards ensuring that we are able to continue to write, support and host the high quality software that makes all of our lives easier. Feel free to make a contribution [via Boosty](https://boosty.to/xeondev/donate)!
