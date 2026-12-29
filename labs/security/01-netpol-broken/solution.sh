# Three faults: DNS needs UDP 53; api ingress allows the wrong label; api egress uses the wrong port.
kubectl patch netpol allow-dns -n shop --type=json -p '[{"op":"add","path":"/spec/egress/0/ports/-","value":{"protocol":"UDP","port":53}}]'
kubectl patch netpol api -n shop --type=json -p '[
 {"op":"replace","path":"/spec/ingress/0/from/0/podSelector/matchLabels/app","value":"web"},
 {"op":"replace","path":"/spec/egress/0/ports/0/port","value":80}]'
