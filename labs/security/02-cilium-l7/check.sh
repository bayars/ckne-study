source "$ROOT/lib/assert.sh"
u=http://store
expect_ok   "reader GET /public is 200"  is_code 200 l7 reader $u/public
expect_ok   "reader POST /public is 403" is_code 403 l7 reader $u/public -X POST
expect_ok   "reader GET /admin is 403"   is_code 403 l7 reader $u/admin
expect_ok   "other cannot connect (no HTTP reply)" is_code 000 l7 other $u/public
finish
