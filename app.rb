require "homekit"
require "muse"

night = HomeKit::Switch.new("Good night")
night.on { Muse.say("Good night! I am going to bed.") }

sleep_ms 100 until Muse.connected?
HomeKit::Accessory.new("PicoRuby", night, setup_code: "111-22-333").run
