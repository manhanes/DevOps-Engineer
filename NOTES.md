# ROOT-1 — Admin access role

## Run and verify

Run `bash tests/run.sh` with Bash and Docker to repeat the integration tests.
The script builds a controller and two disposable SSH targets, generates fresh
keys and removes the containers and network on exit.

To manage your own hosts, use Python 3.12 in a virtual environment with
OpenSSH tools on the controller. Targets need Python, sudo and visudo.
Keep recovery access and configure privilege escalation in inventory.ini. Create
`admins.yml` from the example in `roles/admin_access/defaults/main.yml`
using complete public keys. Review `Access to remove` before applying.

    pip install -r tests/requirements.txt
    ansible-galaxy collection install -r requirements.yml
    ansible-playbook -i inventory.ini playbook.yml -e @admins.yml --check
    ansible-playbook -i inventory.ini playbook.yml -e @admins.yml

## Decisions and limits

1. Reject empty or all-inactive lists. Check each active user's keys with
   `ssh-keygen` before changing accounts. Parsing cannot prove private key
   possession or successful login.
2. Query sudo for permission to run `/bin/sh` as root on local login accounts.
   Unexpected diagnostics stop discovery. Other privilege paths may be missed.
   Protected accounts and the connection user are exempt from revocation.
3. Grant access first. Replace each active user's authorized keys as a set
   and install a validated sudoers file. Passwordless sudo supports key-based
   access and makes protecting each private key critical.
4. Lock passwords, expire inactive users and unlisted admins found by discovery, remove
   `authorized_keys` and delete the role's sudoers files. Keeping homes and
   UIDs makes recovery easier. External sudo rules and open sessions remain.

## Tests and support

Supported and tested in containers on Ubuntu 24.04 and Rocky Linux 9.
For another distribution, check Python compatibility, sudoers inclusion
and expired-account handling in SSH and PAM. Add a test image and inventory entry.

I checked real SSH and sudo access, two keys for one user, individual key
revocation, reactivation and zero changes on the second run. After check mode,
I verified existing logins and the absence of the new user and sudoers files.
Check mode skips key installation for users who do not yet exist.
See `tests/RESULTS.md` and `tests/ci-run.log` for the CI evidence.

## AI assistance and next steps

I used AI as a supporting tool during the development process for
solution design, code generation, testing, troubleshooting, and
documentation. I reviewed the proposed approaches, made the technical
decisions, and validated the implementation through my CI pipeline
using real execution results from Ubuntu and Rocky Linux.

My first priority would be to verify a replacement admin session before
revocation. Next I would test on full VMs and add the optional SSH hardening
with a recovery path. I left SSH daemon settings unchanged to limit lockout risk.
