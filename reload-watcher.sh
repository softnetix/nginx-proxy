#!/bin/sh

PORT=9999

while true; do
  nc -l -p $PORT -q 0 > /dev/null 2>&1 &
  pid=$!

  openresty -s reload &

  wait $pid
done
