# Notes each block of a switch that runs.
module NoteBlocks
  RAN = []

  def on(&block)
    super { RAN << "on"; block.call }
  end

  def off(&block)
    super { RAN << "off"; block.call }
  end
end

class AppTest < Picotest::Test
  def setup
    HomeKit::Switch.prepend(NoteBlocks)
  end

  def test_the_switch_in_the_home_app_reaches_muse
    muse = Muse::Mock.new
    home = HomeKit::Mock.run("app.rb")
    assert_equal ["Good night"], home.switches
    assert_equal [], muse.messages
    home.turn_on("Good night")
    assert_equal ["Good night! I am going to bed."], muse.messages
    home.turn_off("Good night")
    assert_equal 1, muse.messages.size
  end

  def test_the_home_app_finds_the_switch_only_after_muse_is_connected
    muse = Muse::Mock.new(connected: false)
    home = HomeKit::Mock.run("app.rb")
    assert_equal [], home.switches
    muse.connect
    assert_equal ["Good night"], home.switches
  end

  def test_both_apps_control_one_lamp
    muse = Muse::Mock.new
    home = HomeKit::Mock.run("test/lamp_app.rb")
    home.turn_on("Lamp")
    assert_equal({ "percent" => 100, "ok" => true }, muse.call("lamp.get"))
    muse.call("lamp.set", "percent" => 30)
    assert_equal 30, muse.call("lamp.get")["percent"]
    home.turn_off("Lamp")
    assert_equal 0, muse.call("lamp.get")["percent"]
  end

  def test_the_home_app_shows_what_muse_does_to_the_lamp
    muse, home = start_lamp
    assert_equal false, home.on?("Lamp")
    [[30, true], [0, false], [100, true]].each do |percent, on|
      assert_equal({ "percent" => percent, "ok" => true }, muse.call("lamp.set", "percent" => percent))
      assert_equal on, home.on?("Lamp")
    end
  end

  def test_a_change_by_muse_runs_no_block_of_the_switch
    muse, home = start_lamp
    [30, 0, 30].each { |percent| muse.call("lamp.set", "percent" => percent) }
    assert_equal 30, muse.call("lamp.get")["percent"]
    assert_equal [], NoteBlocks::RAN
  end

  def test_a_tap_in_the_home_app_runs_its_block_once_after_a_change_by_muse
    muse, home = start_lamp
    muse.call("lamp.set", "percent" => 30)
    home.turn_off("Lamp")
    assert_equal false, home.on?("Lamp")
    assert_equal 0, muse.call("lamp.get")["percent"]
    muse.call("lamp.set", "percent" => 0)
    home.turn_on("Lamp")
    assert_equal true, home.on?("Lamp")
    assert_equal 100, muse.call("lamp.get")["percent"]
    assert_equal ["off", "on"], NoteBlocks::RAN
  end

  private

  # Muse::Mock can call a program that HomeKit::Mock runs only after the first tap, so the lamp is tapped off first.
  def start_lamp
    muse = Muse::Mock.new
    home = HomeKit::Mock.run("test/lamp_app.rb")
    home.turn_off("Lamp")
    NoteBlocks::RAN.clear
    [muse, home]
  end
end
