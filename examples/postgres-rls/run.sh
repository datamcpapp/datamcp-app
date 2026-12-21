#!/bin/sh
# All database access stays inside a disposable, network-disabled container.
set -eu
cd "$(dirname "$0")"
test -s setup.sql && test -s check.sql || exit 1
{
    cat setup.sql
    printf '\n%s\n' '\connect postgres stock_north'
    cat check.sql
    printf '\n%s\n' '\connect postgres stock_south'
    cat check.sql
} | docker run --rm -i --network none --user postgres postgres:17-alpine sh -euc '
    dir=$(mktemp -d)
    initdb -D "$dir/db" -U postgres --locale=C --encoding=UTF8 \
        --auth-local=trust --auth-host=reject >/dev/null
    pg_ctl -D "$dir/db" -l "$dir/log" -o "-k $dir -c listen_addresses=" -w start
    postgres --version
    psql -X -q -h "$dir" -U postgres -d postgres -v ON_ERROR_STOP=1
    pg_ctl -D "$dir/db" -m fast -w stop
'
