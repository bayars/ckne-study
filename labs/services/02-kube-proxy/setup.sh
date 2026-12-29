source "$ROOT/lib/apps.sh"
make_ns kp; web kp echo 3; client kp tester; wait_ready kp
