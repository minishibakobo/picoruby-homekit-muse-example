# Runs a program of this example in QEMU, and plays the iPhone and Muse. ruby test/check.rb BUILD app|lamp
homekit = File.expand_path("../build/picoruby-homekit", __dir__)
$LOAD_PATH.unshift(File.expand_path("../build/boardless/lib", __dir__))
require "json"
require "boardless"
require "socket"
require "#{homekit}/test/hap_controller"

CODE = "111-22-333"
HOME = 18080
MUSE = 17000

def step(name)
  yield
  puts "ok   #{name}"
rescue => e
  puts "FAIL #{name}: #{e.class}: #{e.message}"
  exit 1
end

def equal(expected, actual)
  raise "expected #{expected.inspect}, got #{actual.inspect}" unless expected == actual
end

# HomeKit sends a switch as true and false, or as 1 and 0.
def on?(value) = [true, 1].include?(value)

def muse(command, params = {})
  Socket.tcp(Boardless::HOST, MUSE) do |socket|
    socket.write(JSON.generate(command:, params:))
    answer = socket.read
    raise "no answer to #{command}" if answer.empty?
    JSON.parse(answer)
  end
end

build, program = ARGV
board = Boardless.new(build, forward: { HOME => 80, MUSE => 7000 },
                      crash: Regexp.union(Boardless::CRASH, /\(\w*(Error|Exception)\)$/))
home = HAP::Controller.new(Boardless::HOST, HOME)

step("boot") { board.boot.wait_for("HAP Started") }
step("pair with #{CODE}") do
  home.pair(CODE)
rescue HAP::Error => e
  raise unless e.message.match?(/M4: error 2/)
  home.pair(CODE)
end
step("connect to the switch") { home.connect }
switch = home.switches.first

case program
when "app"
  step("the switch in the Home app sends its message to Muse") do
    home.write(*switch, true)
    sent = JSON.parse(board.wait_for(/pretend_sdk: sent (.*)$/, timeout: 10)[1])
    equal "Good night! I am going to bed.", sent["message"]
  end
when "lamp"
  step("Muse sees that the Home app turned the lamp on") do
    home.write(*switch, true)
    board.wait_until("100 percent", timeout: 10) { muse("lamp.get").dig("payload", "percent") == 100 }
  end
  step("Muse dims the lamp") do
    equal({ "ok" => true, "payload" => { "percent" => 30 } }, muse("lamp.set", percent: 30))
    equal 30, muse("lamp.get").dig("payload", "percent")
  end
  step("the iPhone is told what Muse does to the lamp, and reads the same") do
    home.subscribe(*switch)
    [[0, false], [30, true], [0, false], [50, true]].each do |percent, on|
      muse("lamp.set", percent:)
      equal [[*switch, on]], home.changes.map { |aid, iid, value| [aid, iid, on?(value)] }
      equal on, on?(home.read(*switch))
      equal percent, muse("lamp.get").dig("payload", "percent") # a block of the switch would make it 0 or 100
    end
  end
  step("the Home app turns the lamp off again") do
    home.write(*switch, false)
    board.wait_until("0 percent", timeout: 10) { muse("lamp.get").dig("payload", "percent") == 0 }
  end
else abort "app or lamp?"
end
step("nothing crashed") { board.check }
puts "PASS"
