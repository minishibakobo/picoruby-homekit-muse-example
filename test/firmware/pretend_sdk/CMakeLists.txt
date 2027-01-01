idf_component_register(SRCS pretend_sdk.c
                       INCLUDE_DIRS . $ENV{MUSE_GEM}/include
                       REQUIRES json
                       PRIV_REQUIRES lwip)
