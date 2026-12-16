FROM openresty/openresty:1.31.9.1-2-resolute

RUN apt update && apt install -y bash nano less jq curl iproute2 bind9-dnsutils netcat-openbsd gettext-base lsb-release luarocks wget gnupg ca-certificates git build-essential cmake inotify-tools libcap2-bin && \
    rm -rf /var/lib/apt/lists/*

ENV CMAKE_POLICY_VERSION_MINIMUM=3.5

RUN luarocks install lua-resty-jit-uuid 0.0.7-2 && \
    luarocks install lua-resty-kafka 0.06-0 && \
    luarocks install botbye-openresty 4.1.0-0 && \
    luarocks install lua-resty-murmurhash3 1.0.1-0 && \
    luarocks install lua-resty-cookie && \
    luarocks install lua-resty-redis-connector 0.11.0-0

COPY healthcheck.sh /bin/healthcheck.sh
RUN chmod +x /bin/healthcheck.sh

RUN rm -rf /usr/local/openresty/nginx/html \
    && rm -f /usr/local/openresty/nginx/conf/nginx.conf.default \
    && rm -rf /etc/nginx/conf.d/*

COPY html /usr/local/openresty/nginx/html
COPY nginx.conf /usr/local/openresty/nginx/conf/nginx.conf

RUN groupadd --gid 10001 proxy-agent && \
    useradd --uid 10001 --gid 10001 --no-create-home --shell /usr/sbin/nologin proxy-agent && \
    cd /usr/local/openresty/nginx && \
    mkdir -p /data/nginx/cache client_body_temp proxy_temp fastcgi_temp uwsgi_temp scgi_temp && \
    chown -hR proxy-agent:proxy-agent /data/nginx/cache logs client_body_temp proxy_temp fastcgi_temp uwsgi_temp scgi_temp && \
    setcap cap_net_bind_service=+ep /usr/local/openresty/nginx/sbin/nginx

COPY reload-watcher.sh /usr/local/openresty/
RUN chmod +x /usr/local/openresty/reload-watcher.sh

COPY start.sh /usr/local/bin/start.sh
RUN chmod +x /usr/local/bin/start.sh

EXPOSE 80

CMD ["/usr/local/bin/start.sh"]
