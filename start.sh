#!/bin/bash
set -e

LOG_DIR=/usr/local/openresty/nginx/logs
CACHE_DIR=/data/nginx/cache
RUN_AS=proxy-agent

if [ "$(id -u)" = 0 ]; then
  mkdir -p "$LOG_DIR"
  # logs/error.log and logs/access.log link to the container's stderr and stdout, which nginx reopens by path.
  chown "$RUN_AS:$RUN_AS" /proc/self/fd/1 /proc/self/fd/2
  chown -hR "$RUN_AS:$RUN_AS" "$LOG_DIR"
  find "$CACHE_DIR" ! -user "$RUN_AS" -exec chown -h "$RUN_AS:$RUN_AS" {} +

  exec setpriv --reuid="$RUN_AS" --regid="$RUN_AS" --init-groups "$0" "$@"
fi

touch "$LOG_DIR/service__api.access.log" "$LOG_DIR/service__api.error.log"

tail -n 0 -F "$LOG_DIR/service__api.access.log" &
tail -n 0 -F "$LOG_DIR/service__api.error.log" >&2 &

# run watcher in background
/usr/local/openresty/reload-watcher.sh &

exec openresty -g "daemon off;" -c /usr/local/openresty/nginx/conf/nginx.conf
