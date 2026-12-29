source "$ROOT/lib/apps.sh"; source "$ROOT/lib/ext.sh"
partner=$(ext_host partner); legacy=$(ext_host legacy)
echo "$legacy" > "$STATE/legacy-ip"
ext_host other > "$STATE/other-ip"
docker exec ckne-ext-partner sh -c "printf 'server { listen 8080; return 200; }' > /etc/nginx/conf.d/admin.conf && nginx -s reload" 2>/dev/null
dns_hosts "$partner api.partner.lab" "$legacy legacy.partner.lab"
make_ns billing; client billing app
make_ns reports; client reports app
wait_ready billing; wait_ready reports
echo "legacy.partner.lab is $legacy"
