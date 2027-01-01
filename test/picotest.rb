# Runs the *_test.rb files of this directory on PicoRuby, with the mocks of the two mrbgems in place of the board.
# ruby test/picotest.rb PICORUBY_SOURCE PICORUBY_COMMAND
require "json"
require "tmpdir"

source, ENV["RUBY"] = ARGV
require "#{source}/mrbgems/picoruby-picotest/mrblib/picotest"

build = File.expand_path("../build", __dir__)
Dir.mktmpdir do |directory|
  runner = Picotest::Runner.new(__dir__, tmpdir: directory, load_files: Dir["#{build}/picoruby-{homekit,muse}/mrblib/*.rb", "#{build}/picoruby-{homekit,muse}/test/mock/{homekit,muse}.rb"].sort)
  exit 1 unless runner.run.zero?
end
