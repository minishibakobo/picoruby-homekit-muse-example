idf_component_register(SRCS main.c PRIV_REQUIRES picoruby-esp32 qemu_eth pretend_sdk)
littlefs_create_partition_image(storage $ENV{STORAGE_DIR} FLASH_IN_PROJECT)
