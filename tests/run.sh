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

# The key is created for this run only, so no private key is ever committed.
docker exec "$run-controller" ssh-keygen -q -t ed25519 -N '' -f /home/runner/.ssh/id_ed25519
for name in "${targets[@]}"; do
  docker exec "$run-controller" cat /home/runner/.ssh/id_ed25519.pub |
    docker exec -i --user ansible "$run-$name" \
      sh -c 'umask 077; mkdir -p ~/.ssh; cat > ~/.ssh/authorized_keys'
done

for test in smoke validate discover; do
  docker exec -e ANSIBLE_HOST_KEY_CHECKING=False -e ANSIBLE_ROLES_PATH=roles "$run-controller" \
    ansible-playbook -i tests/inventory.ini "tests/$test.yml"
done
echo "ALL TESTS PASSED"
