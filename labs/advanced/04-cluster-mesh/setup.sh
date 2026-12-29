source "$ROOT/lib/apps.sh"
[ -x "$ROOT/bin/cilium" ] || "$ROOT/scripts/get-cilium-cli.sh"
for c in east west; do
  kubectl config use-context kind-ckne-$c >/dev/null
  make_ns global; web global echo
  kubectl patch cm echo-conf -n global -p "{\"data\":{\"default.conf\":\"server { listen 80; location / { return 200 \\\"$c\\\\n\\\"; } }\"}}" >/dev/null
  kubectl rollout restart deploy/echo -n global >/dev/null; kubectl rollout status deploy/echo -n global --timeout=180s >/dev/null
done
kubectl config use-context kind-ckne-east >/dev/null
client global tester; kubectl wait --for=condition=Ready pod/tester -n global --timeout=120s >/dev/null
