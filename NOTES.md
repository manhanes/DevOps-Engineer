# ROOT-1: Admin access role

## How to run
Needs Python 3.12+ here, and Python 3.9+ and sudo on the servers.

    pip install -r tests/requirements.txt
    ansible-galaxy collection install -r requirements.yml
    ansible-playbook -i <inventory> playbook.yml -e @admins.yml --check
    ansible-playbook -i <inventory> playbook.yml -e @admins.yml

The list format is in `roles/admin_access/defaults/main.yml`. In the check run,
"Access to remove" shows who will lose access.

## Main steps
1. Validate the list. Unsafe lists are refused before anything changes.
2. Discover the current admins by asking sudo who can open a root shell. Ansible
   keeps no state, so this is how it finds people who left the list.
3. Give access: user, SSH keys and one sudoers file per admin.
4. Remove access from everyone else, last, so a failure does not lock us out.

## Evidence
`tests/RESULTS.md` links each requirement to lines from a real CI run on Ubuntu and
Rocky, with real SSH logins. To repeat it with Docker only: `bash tests/run.sh`

## Assumptions and decisions
- "Remove" means expire the account, delete its SSH keys and keep the home. It
  can be undone. Locking only the password would not stop SSH keys.
- Anyone with full sudo who is not listed loses access, even if created by hand.
  The account Ansible uses and `admin_access_protected_users` are never touched.
- Accounts limited to a few sudo commands are not treated as admins.
- Sudo asks for no password, because these accounts log in with keys only.
- Another distribution needs a test image and a check of its Python version,
  sudoers.d and handling of expired accounts.
- Not covered: SSH hardening, open root sessions, root's own keys, LDAP users.

## My role and AI usage
I set the constraints: a strategy before any code, no tests on my workstation,
commented code and documented features only. I rejected two test designs from the
AI: one ran on my desktop, the other skipped my quality gate. I approved one part
at a time, after it passed on Ubuntu and Rocky in my CI. I then asked for proof and
for an audit against the official docs, which led to `tests/RESULTS.md`.
Claude proposed the initial design and wrote the role, the tests and these notes.

The CI is my own GitOps environment on K3s: Gitea, pull requests, Gitleaks, Trivy,
SonarQube and the role tests. `.gitea/`, `DEPLOY.md` and `sonar-project.properties`
belong to it.

## With more time
1. SSH keys only, with no password or root login. 2. Close the open sessions of
removed admins. 3. Manage root's own keys. 4. Test on full virtual machines.
