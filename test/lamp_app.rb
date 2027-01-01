# One lamp for the Home app and for Muse. Muse._ready does what Muse.run does before its loop: from then on, Muse can call.
require "homekit"
require "muse"

percent = 0
lamp = HomeKit::Switch.new("Lamp")
lamp.on  { percent = 100 }
lamp.off { percent = 0 }

Muse.command("lamp.set", "Set the lamp to percent. Returns percent.", required: { "percent" => "integer" }) do |params|
  lamp.update(params["percent"] > 0)
  { "percent" => percent = params["percent"] }
end
Muse.command("lamp.get", "Get how bright the lamp is. Returns percent.") { { "percent" => percent } }

sleep_ms 100 until Muse.connected?
desk = HomeKit::Accessory.new("PicoRuby", lamp, setup_code: "111-22-333").start
Muse._ready
while true
  desk.process
  Muse.process
  sleep_ms 20
end
