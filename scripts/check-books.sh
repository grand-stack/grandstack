#!/bin/sh
# Copyright (c) "Neo4j"
# Neo4j Sweden AB [http://neo4j.com]
#
# Checks the Books stack against a running server: a nested read, a nested write, and a read-back,
# then cleans up the test data so the check is idempotent. Run it with the Books stack up:
#   docker compose -p mybooks -f compose.yaml -f compose.books.yaml up -d neo4j server
# or let scripts/integration.sh bring it up. GRAPHQL_URL defaults to the local server. Needs jq.
set -eu

url="${GRAPHQL_URL:-http://localhost:4000/graphql}"
fail=0

q() { # a GraphQL query (one argument) -> POST it to the server, print the response
  curl -sf "$url" -H 'content-type: application/json' --data "$(jq -nc --arg q "$1" '{query:$q}')"
}

check() { # description, haystack, needle
  if printf '%s' "$2" | grep -qF -- "$3"; then echo "  ok: $1"; else echo "  FAIL: $1 (expected '$3')" >&2; fail=1; fi
}

echo "=== books: nested read (newest first, with authors and genres)"
read_out="$(q '{ books(sort: [{ published: DESC }]) { title published authors { name } genres { name } } }')"
check "the newest book is first" "$read_out" "Good Omens"
check "authors come back" "$read_out" "Frank Herbert"
check "genres come back" "$read_out" "Sci-Fi"

echo "=== books: nested write (connect an existing author, create a new one, with roles on the edges)"
write_out="$(q 'mutation { createBooks(input: [{ title: "ZZ Guide Test", published: 2020, authors: { connect: [{ where: { node: { name: { eq: "Frank Herbert" } } }, edge: { role: "author" } }], create: [{ node: { name: "ZZ New Author" }, edge: { role: "author" } }] } }]) { books { title } } }')"
check "the write returned the new book" "$write_out" "ZZ Guide Test"

echo "=== books: read it back"
back_out="$(q '{ books(where: { title: { eq: "ZZ Guide Test" } }) { title authors { name } } }')"
check "the new book is there" "$back_out" "ZZ Guide Test"
check "the connected author is there" "$back_out" "Frank Herbert"
check "the created author is there" "$back_out" "ZZ New Author"

echo "=== books: clean up the test data"
q 'mutation { deleteBooks(where: { title: { eq: "ZZ Guide Test" } }) { nodesDeleted } }' >/dev/null

if [ "$fail" -ne 0 ]; then echo "books checks failed" >&2; exit 1; fi
echo "books checks passed"
