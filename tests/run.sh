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
for key in id_ed25519 alice erin old; do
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

for test in smoke validate discover before_grant; do
  play "tests/$test.yml"
done

echo "=== Check mode on servers without the new admin"
play playbook.yml -e @tests/admins.yml --check
play tests/after_check.yml

echo "=== First run"
play playbook.yml -e @tests/admins.yml
play tests/verify_grant.yml

echo "=== Second run: nothing may change"
second="$(mktemp)"
play playbook.yml -e @tests/admins.yml | tee "$second"
if grep -qE 'changed=[1-9]' "$second"; then
  echo "FAILED: the second run changed something"
  exit 1
fi
echo "ALL TESTS PASSED"
