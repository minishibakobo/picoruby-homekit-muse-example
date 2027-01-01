# picoruby-homekit-muse-example

Turn on a switch in the Home app, and your own board talks to [Muse](https://muse.ai/), Meta's AI agent. The program
between the two is a few lines of Ruby.

```ruby
require "homekit"
require "muse"

night = HomeKit::Switch.new("Good night")
night.on { Muse.say("Good night! I am going to bed.") }

sleep_ms 100 until Muse.connected?
HomeKit::Accessory.new("PicoRuby", night, setup_code: "111-22-333").run
```

This is the whole program, [`app.rb`](app.rb). Tap **Good night** on your iPhone, and the message appears in your Muse chat,
where Muse can answer it.

Good night is only one example. A switch can say anything you would type to Muse, and the block is ordinary Ruby: put
together a message from what your program knows, or drive the hardware on your board at the same time.

The repository is a complete firmware for an ESP32-S3 board. It combines two mrbgems, libraries built into
[PicoRuby](https://github.com/picoruby/picoruby), the small Ruby for microcontrollers:
[picoruby-homekit](https://github.com/minishibakobo/picoruby-homekit) for the switches and
[picoruby-muse](https://github.com/minishibakobo/picoruby-muse) for Muse.

## What you need

- An ESP32-S3 board. The settings here are for the
  [M5Stack Chain DualKey](https://docs.m5stack.com/en/chain/Chain_DualKey), which has 8 MB of flash and no PSRAM. For another
  one, see [On another ESP32-S3 board](#on-another-esp32-s3-board).
- A USB cable that carries data.
- An iPhone with the Muse app and your Muse account, and 2.4 GHz Wi-Fi with internet access.
- A Mac. The tasks that write to the board use macOS commands.
- [picorake](https://github.com/minishibakobo/picorake), rake for PicoRuby. It runs the tasks below.
- CRuby 4 and Bundler, which build PicoRuby and run the scripts behind the tasks.
- [ESP-IDF](https://docs.espressif.com/projects/esp-idf/en/v6.0.3/esp32s3/get-started/) v6.0.3 for the ESP32-S3, in
  `~/esp/esp-idf-v6.0.3`. If yours is somewhere else, set `IDF_EXPORT` to the path of its `export.sh`.

## 1. Build

```sh
git clone https://github.com/minishibakobo/picoruby-homekit-muse-example
cd picoruby-homekit-muse-example
picorake setup    # downloads PicoRuby, the two mrbgems, their SDKs and boardless into build/
picorake build    # builds the firmware with app.rb in it
```

The build ends with a warning that there is no SDK token. That is fine: you give it to the board in step 3.

Run the tasks below from the same directory. `picorake -T` lists them.

## 2. Write it to the board

Put the board into its download mode: set the switch on its side to the middle, and hold KEY1, the key farther from the hole
for the strap, while you plug in the USB cable. Then write the firmware. **This erases everything on the board, including the
program it came with.** M5Stack's [guide](https://docs.m5stack.com/en/guide/chain_dualkey/usage) shows how to put that
program back.

```sh
picorake flash:erase_all
```

When it says that the images are written and verified, the LED breathes orange. If it does not, unplug the board and plug it
in again without holding a key.

## 3. Give it your SDK token

Muse accepts a device that you built when it has your token.

1. Read Meta's [Gadget SDK Token Terms](https://gadgets.muse.ai/sdk-terms).
2. On [gadgets.muse.ai](https://gadgets.muse.ai/settings/sdk-tokens), sign in with your Muse account, generate a token and
   press **Copy**.
3. With the board still connected over USB, run:

   ```sh
   picorake token:keep    # from the clipboard to your Mac's Keychain
   picorake token:give    # from the Keychain to the board
   ```

## 4. Add it to Muse

1. In the Muse app, open **Settings > Devices** and turn on **Allow community devices** under **Developer mode**.
2. In **Settings > Devices**, tap **+** and choose the device whose name starts with `MuseGadget-`.
3. When the LED breathes blue, press KEY1 briefly, within 60 seconds. Holding it for 5 seconds resets the device instead.
4. Choose your 2.4 GHz Wi-Fi in the app.

The LED turns green: the board is connected to Muse.

## 5. Add it to the Home app

The iPhone must be on the same network as the board. Within 10 minutes after the LED turns green,
[add an accessory](https://support.apple.com/en-us/104998) without a QR code, choose **PicoRuby** and enter `111-22-333`.
The Home app says that the accessory is not certified; add it anyway. If the correct code is rejected, enter it again.

Turn on **Good night**. The message appears in your Muse chat.

If you did not make it in 10 minutes, unplug the board, plug it in again and wait for the green LED.

## Make it yours

Change [`app.rb`](app.rb), build it, and write it again. This time you do not need the download mode, and the board keeps its
Wi-Fi, its token and its place in both apps:

```sh
picorake build
picorake flash
```

A switch has a block for each direction, and an accessory holds up to 8 switches:

```ruby
away = HomeKit::Switch.new("Away")
away.on  { Muse.say("I am leaving. What should I not forget today?") }
away.off { Muse.say("I am back. Did I miss anything?") }

focus = HomeKit::Switch.new("Focus")
focus.on { Muse.say("I want to focus for an hour. Give me one tip to start.") }

sleep_ms 100 until Muse.connected?
HomeKit::Accessory.new("PicoRuby", away, focus, setup_code: "111-22-333").run
```

- Choose your own `setup_code`, in the form `XXX-XX-XXX`, all digits.
- Keep the line with `Muse.connected?` before the accessory. The board is on your Wi-Fi from then on, and HomeKit needs that.
- `Muse.say` returns `false` when the message cannot be sent, for example while the internet is down.
- To use the pins of your board, add the line `conf.gem core: 'picoruby-gpio'` next to the other `conf.gem` lines in
  [`build_config.rb`](build_config.rb), and write `require "gpio"` in your program.
- Your program and its data have 56 KB of RAM, and this example uses most of it. The DualKey has little more to give. On a
  board with PSRAM, raise `CONFIG_MUSE_RUBY_HEAP_KB` in [`firmware/sdkconfig.homekit`](firmware/sdkconfig.homekit).

### Let Muse change a switch

Muse can turn things on and off too, with a command that you write. Call `update` in it, and the Home app shows the change:

```ruby
lamp = HomeKit::Switch.new("Lamp")

Muse.command("lamp.set", "Turn the lamp on or off. Returns on.", required: { "on" => "boolean" }) do |params|
  # turn your lamp on or off here
  lamp.update(params["on"])
  { "on" => params["on"] }
end
```

`update` changes only what the Home app shows. It does not run the `on` and `off` blocks of the switch.

[`test/lamp_app.rb`](test/lamp_app.rb) is a whole program for one lamp. Its last lines let the Home app and Muse take turns, so
use them in place of `HomeKit::Accessory.new(...).run`. It has not run on a board yet.

### Learn more

The READMEs of [picoruby-homekit](https://github.com/minishibakobo/picoruby-homekit#usage) and
[picoruby-muse](https://github.com/minishibakobo/picoruby-muse#send-a-message-to-muse) describe everything you can write.

The board keeps the Wi-Fi password and the token unencrypted. Before you give it away, repeat step 2.

### Test it without a board

```sh
picorake test         # the programs only, on your computer
picorake test:qemu    # the programs in a test firmware, in QEMU
```

`test:qemu` runs the firmware with [boardless](https://github.com/minishibakobo/boardless). Both check
[`app.rb`](app.rb) and [`test/lamp_app.rb`](test/lamp_app.rb) with a pretend iPhone and a pretend Muse. Nothing is sent
to Muse, and you need no token. If you change `app.rb`, change what [`test/app_test.rb`](test/app_test.rb) and
[`test/check.rb`](test/check.rb) expect.

`test` needs no ESP-IDF. On a Mac, both need OpenSSL from Homebrew: `brew install openssl`. `test:qemu` needs ESP-IDF v5.5.4,
not v6.0.3, in `~/esp/esp-idf-v5.5.4`. If yours is somewhere else, set `IDF_EXPORT_QEMU` to the path of its `export.sh`. The
test firmware has the two mrbgems but not the Muse Gadget SDK, so it does not test pairing with Muse, Wi-Fi or the memory of
your board.

### On another ESP32-S3 board

This example has run on the Chain DualKey. For another board, change these two:

- [`firmware/sdkconfig.homekit`](firmware/sdkconfig.homekit): the size of the flash, the PSRAM, and the pins of the setup
  button and the LED. This file is read last and wins over the DualKey's settings. The Muse Gadget SDK has
  [settings for many boards](https://github.com/meta/muse-gadget-sdk/tree/main/esp32/devices) to start from.
- `build/picoruby-muse/example/board.rb`: the conditions in `dualkey?`. The tasks that write to the board refuse every board
  that does not meet them, so that they do not write to the wrong one. `picorake setup` puts the original file back.

## License

[MIT](LICENSE). Two files are adapted from [R2P2-ESP32](https://github.com/picoruby/R2P2-ESP32), under
[its MIT License](LICENSES/R2P2-ESP32.txt).

The SDKs that `picorake setup` downloads are separate projects with their own licenses:
[esp-homekit-sdk](https://github.com/espressif/esp-homekit-sdk) and
[Muse Gadget SDK](https://github.com/meta/muse-gadget-sdk). This is an unofficial project, not made or endorsed by Meta or
Apple.
