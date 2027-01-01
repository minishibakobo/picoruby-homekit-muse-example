MRuby::CrossBuild.new('esp32-picoruby') do |conf|
  conf.gem gemdir: ENV.fetch('MUSE_GEM')
  conf.gem gemdir: ENV.fetch('HOMEKIT_GEM')
end
