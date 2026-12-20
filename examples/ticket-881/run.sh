#!/bin/sh
# Start a disposable, socket-only database. This never reads local PG settings.
set -eu
cd "$(dirname "$0")"
test -s setup.sql && test -s check.sql || exit 1
cat setup.sql check.sql | docker run --rm -i --network none --user postgres postgres:17-alpine sh -euc '
  dir=$(mktemp -d)
  initdb -D "$dir/db" -U postgres --locale=C --encoding=UTF8 --auth-local=trust --auth-host=reject >/dev/null
  pg_ctl -D "$dir/db" -l "$dir/log" -o "-k $dir -c listen_addresses=" -w start
  psql -X -v ON_ERROR_STOP=1 -U postgres -h "$dir" -d postgres
  pg_ctl -D "$dir/db" -m fast -w stop
'
