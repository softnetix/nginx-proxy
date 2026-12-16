FROM openresty/openresty:1.31.9.1-2-resolute AS rocks

RUN apt-get update && apt-get install -y --no-install-recommends git cmake g++ && \
    rm -rf /var/lib/apt/lists/*

ENV CMAKE_POLICY_VERSION_MINIMUM=3.5

RUN luarocks install lua-resty-jit-uuid 0.0.7-2 && \
    luarocks install lua-resty-kafka 0.06-0 && \
    luarocks install botbye-openresty 4.1.0-0 && \
    luarocks install lua-resty-murmurhash3 1.0.1-0 && \
    luarocks install lua-resty-cookie 0.4.1-1 && \
    luarocks install lua-resty-redis-connector 0.11.0-0

FROM openresty/openresty:1.31.9.1-2-resolute

RUN apt-get update && apt-get install -y --no-install-recommends bash nano less jq curl wget iproute2 bind9-dnsutils netcat-openbsd gettext-base ca-certificates libcap2-bin && \
    rm -rf /var/lib/apt/lists/*

COPY --from=rocks /usr/local/openresty/luajit/share/lua/5.1 /usr/local/openresty/luajit/share/lua/5.1
COPY --from=rocks /usr/local/openresty/luajit/lib/lua/5.1 /usr/local/openresty/luajit/lib/lua/5.1
COPY --from=rocks /usr/local/openresty/luajit/lib/luarocks /usr/local/openresty/luajit/lib/luarocks

COPY --chmod=755 healthcheck.sh /bin/healthcheck.sh

RUN rm -rf /usr/local/openresty/nginx/html \
    && rm -f /usr/local/openresty/nginx/conf/nginx.conf.default \
    && rm -rf /etc/nginx/conf.d/*

COPY html /usr/local/openresty/nginx/html
COPY nginx.conf /usr/local/openresty/nginx/conf/nginx.conf

RUN groupadd --gid 10001 proxy-agent && \
    useradd --uid 10001 --gid 10001 --no-create-home --home-dir /usr/local/openresty/nginx --shell /usr/sbin/nologin proxy-agent && \
    cd /usr/local/openresty/nginx && \
    mkdir -p /data/nginx/cache /var/run/openresty lua && \
    chown proxy-agent:proxy-agent . && \
    chown -hR proxy-agent:proxy-agent conf html lua logs /data/nginx/cache /var/run/openresty && \
    setcap cap_net_bind_service=+ep /usr/local/openresty/nginx/sbin/nginx

COPY --chmod=755 reload-watcher.sh /usr/local/openresty/

COPY --chmod=755 start.sh /usr/local/bin/start.sh

EXPOSE 80

USER proxy-agent
WORKDIR /usr/local/openresty/nginx

CMD ["/usr/local/bin/start.sh"]
