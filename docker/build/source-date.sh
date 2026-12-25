#! /bin/bash
# Prints the time of the macemu commit for SOURCE_DATE_EPOCH, which replaces the current time in the build
git -C /usr/local/src/macemu log -1 --format=%ct 2> /dev/null || date +%s
