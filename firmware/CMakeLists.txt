cmake_minimum_required(VERSION 3.16)

list(APPEND EXTRA_COMPONENT_DIRS
  ${CMAKE_CURRENT_LIST_DIR}/../components/muse_ruby
  $ENV{HOMEKIT_SDK}/components/homekit)
set(PRODUCT_CONTROL_COMPONENT muse_ruby)
set(PRODUCT_CONTROL_EXTENSION_HEADER muse_ruby.h)
set(PRODUCT_CONTROL_EXTENSION_IMPL muse_ruby.inc)

include($ENV{MUSE_SDK}/esp32/cmake/project.cmake)
project(homekit-muse)
include($ENV{MUSE_SDK}/esp32/cmake/validate_config.cmake)
