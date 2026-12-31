require "open3"

WORK = "#{__dir__}/build"
SOURCES = {
  "R2P2-ESP32" => ["https://github.com/picoruby/R2P2-ESP32.git", "bdb575aeeb61292dfe5a0b007968599a63700b90"],
  "esp-homekit-sdk" => ["https://github.com/espressif/esp-homekit-sdk.git", "7aba0cf7804daf427142bc9be2f8285dc8f6491a"],
  "muse-gadget-sdk" => ["https://github.com/meta/muse-gadget-sdk.git", "ce40d732c8a7ba7da31df236a5d8372e81035efa"],
  "picoruby-homekit" => ["https://github.com/minishibakobo/picoruby-homekit.git", "e3a060e65491590b4bad2447e09ebcb97fd67504"],
  "picoruby-muse" => ["https://github.com/minishibakobo/picoruby-muse.git", "f36a8cecb8919254d37f434c56c2a5c746ba1c17"]
}
MUSE_EXAMPLE = "#{WORK}/picoruby-muse/example"

def checkout(dir, url, commit)
  sh "git", "init", "-q", dir unless File.directory?("#{dir}/.git")
  _, found = Open3.capture2e("git", "-C", dir, "cat-file", "-e", "#{commit}^{commit}")
  sh "git", "-C", dir, "fetch", "-q", "--depth", "1", url, commit unless found.success?
  sh "git", "-C", dir, "checkout", "-q", "-f", "--detach", commit
end

def board(*arguments)
  ruby "#{MUSE_EXAMPLE}/board.rb", *arguments
end

desc "Download PicoRuby, the two mrbgems and the two SDKs into build/"
task :setup do
  mkdir_p WORK
  SOURCES.each { |name, source| checkout "#{WORK}/#{name}", *source }
  sh "git", "-C", "#{WORK}/R2P2-ESP32", "submodule", "--quiet", "update", "--init", "--recursive", "--depth", "1", "--jobs", "8"
end

desc "Build the firmware with app.rb in it"
task :build do
  picoruby = "#{WORK}/R2P2-ESP32/components/picoruby-esp32/picoruby"
  abort "run picorake setup first" unless File.directory?("#{picoruby}/mrbgems")
  cruby = RbConfig::CONFIG["bindir"]
  sdk = "#{WORK}/muse-gadget-sdk/esp32"
  out = "#{MUSE_EXAMPLE}/build/dualkey"
  env = {
    "PATH" => "#{cruby}:#{ENV["PATH"]}", "LC_ALL" => "C.UTF-8", "R2P2" => "#{WORK}/R2P2-ESP32",
    "MUSE_SDK" => "#{WORK}/muse-gadget-sdk", "MUSE_GEM" => "#{WORK}/picoruby-muse", "MUSE_APP" => "#{__dir__}/app.rb",
    "HOMEKIT_SDK" => "#{WORK}/esp-homekit-sdk", "HOMEKIT_GEM" => "#{WORK}/picoruby-homekit"
  }
  unless File.exist?("#{picoruby}/bin/mrbc")
    sh env, "#{cruby}/bundle", "install", chdir: picoruby
    sh env, "#{cruby}/rake", chdir: picoruby
  end
  File.write("#{WORK}/sdkconfig.paths", <<~CONFIG)
    CONFIG_PARTITION_TABLE_CUSTOM_FILENAME="#{sdk}/partitions_muse_8mb.csv"
    CONFIG_SECURE_BOOT_SIGNING_KEY="#{sdk}/dev_signing_key.pem"
  CONFIG
  rm_f "#{out}/sdkconfig"
  defaults = ["#{sdk}/sdkconfig.defaults", "#{MUSE_EXAMPLE}/firmware/sdkconfig.nopsram", "#{MUSE_EXAMPLE}/firmware/sdkconfig.dualkey",
              "#{WORK}/sdkconfig.paths", "#{__dir__}/firmware/sdkconfig.homekit"]
  sh env, "bash", "-c", '. "$1" >/dev/null && shift && exec idf.py "$@"', "idf",
     ENV["IDF_EXPORT"] || "#{ENV["HOME"]}/esp/esp-idf-v6.0.3/export.sh",
     "-C", "#{__dir__}/firmware", "-B", out, "-DSDKCONFIG=#{out}/sdkconfig", "-DIDF_TARGET=esp32s3",
     "-DSDKCONFIG_DEFAULTS=#{defaults.join(";")}", "build"
end

desc "Write the firmware; the board keeps its Wi-Fi, its token and what it is added to"
task(:flash) { board "flash" }

namespace :flash do
  desc "Erase everything on the board, then write the firmware"
  task(:erase_all) { board "flash", "--erase-all" }
end

namespace :token do
  desc "Move the SDK token from the clipboard to the Keychain"
  task(:keep) { board "keep-token" }

  desc "Give the board the SDK token in the Keychain"
  task(:give) { board "give-token" }
end
