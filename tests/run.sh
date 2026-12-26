#!/usr/bin/env bash
# Runs the tests against disposable containers. Only needs Docker.
# REGISTRY may point to a Docker Hub mirror.
set -euo pipefail
cd "$(dirname "$0")/.."

registry="${REGISTRY:-docker.io}"
run="admin-access-$(date +%s)-$$"
targets=(ubuntu rocky)

cleanup() {
  for name in controller "${targets[@]}"; do
    docker rm -f "$run-$name" >/dev/null 2>&1 || true
  done
  docker network rm "$run" >/dev/null 2>&1 || true
}
trap cleanup EXIT

start() {
  local name="$1"
  docker build -q --build-arg "REGISTRY=$registry" \
    -t "admin-access-test/$name" -f "tests/images/$name.Dockerfile" .
  docker run -d --init --name "$run-$name" \
    --network "$run" --network-alias "$name" "admin-access-test/$name"
}

docker network create "$run"
for name in controller "${targets[@]}"; do
  start "$name"
done

# The keys are created for this run only, so no private key is ever committed.
for key in id_ed25519 alice alice_secondary bob breakglass dave erin old; do
  docker exec "$run-controller" ssh-keygen -q -t ed25519 -N '' -f "/home/runner/.ssh/$key"
done
for name in "${targets[@]}"; do
  docker exec "$run-controller" cat /home/runner/.ssh/id_ed25519.pub |
    docker exec -i --user ansible "$run-$name" \
      sh -c 'umask 077; mkdir -p ~/.ssh; cat > ~/.ssh/authorized_keys'
done

play() {
  docker exec -e ANSIBLE_HOST_KEY_CHECKING=False -e ANSIBLE_ROLES_PATH=roles "$run-controller" \
    ansible-playbook -i tests/inventory.ini "$@"
}

for test in smoke validate discover before_apply; do
  play "tests/$test.yml"
done

echo "=== Before: the old admins can log in"
play tests/verify.yml -e '{"logins": ["bob:bob", "dave:dave", "breakglass:breakglass", "erin:old"]}'

echo "=== Check mode on servers without the new admin"
play playbook.yml -e @tests/admins.yml --check
play tests/after_check.yml
echo "=== Check mode must preserve existing SSH access"
play tests/verify.yml -e '{"logins": ["bob:bob", "dave:dave", "breakglass:breakglass", "erin:old"]}'

echo "=== First run"
play playbook.yml -e @tests/admins.yml
play tests/verify.yml -e '{"admins": ["alice:alice", "alice:alice_secondary", "erin:erin"], "logins": ["breakglass:breakglass"],
  "refused": ["bob:bob", "dave:dave", "erin:old"]}'

echo "=== Second run: nothing may change"
second="$(mktemp)"
play playbook.yml -e @tests/admins.yml | tee "$second"
if grep -qE 'changed=[1-9]' "$second"; then
  echo "FAILED: the second run changed something"
  exit 1
fi
play tests/after_apply.yml
echo "=== Remove Alice's secondary key and keep her primary key"
play playbook.yml -e @tests/admins_one_key.yml
play tests/verify.yml -e '{"admins": ["alice:alice", "erin:erin"],
  "logins": ["breakglass:breakglass"],
  "refused": ["alice:alice_secondary", "bob:bob", "dave:dave", "erin:old"]}'

echo "=== alice leaves the list and bob comes back"
play playbook.yml -e @tests/admins_changed.yml
play tests/verify.yml -e '{"admins": ["bob:bob", "erin:erin"], "logins": ["breakglass:breakglass"],
  "refused": ["alice:alice", "dave:dave"]}'

echo "=== Empty list: the playbook must refuse and keep the access as it was"
if play playbook.yml -e '{"admin_access_admins": []}'; then
  echo "FAILED: an empty list was accepted"
  exit 1
fi
play tests/verify.yml -e '{"admins": ["bob:bob", "erin:erin"]}'

echo "ALL TESTS PASSED"
