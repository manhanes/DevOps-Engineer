# ROOT-1 integration test results

**Passed on both targets.** Ubuntu 24.04 and Rocky Linux 9 ran in disposable containers.
The second run reported **zero changes** on both. Alice could use either of two SSH
keys for sudo. After one key was revoked, only the retained key worked.

## Source and scope

- Gitea Actions CI #27, run 1195, job 2428 (`sonar`), 26 December 2026.
- Tested Gitea source commit `37a3fcf33316bd8bcb58980e49d11cf329cbc99b`.
  The GitHub delivery has its own history.
- [Ansible log](ci-run.log), lines 1–1622, 09:01:03–09:04:04 UTC.
  The excerpt starts at the first play and ends at `ALL TESTS PASSED`.
  Export removed ANSI formatting and carriage returns. Line references count from 1.
- SHA-256 of the exported log
  `f3b0c9e760714135addbe0f468de5b183c8de74b1d55c5e652f4c2397a4b642f`.

Run `bash tests/run.sh` from the repository root to repeat the scenarios.
Fresh runs generate new keys and timestamps. To check the supplied file, run
`sha256sum tests/ci-run.log` or `shasum -a 256 tests/ci-run.log`.

## Evidence by scenario

Each row covers **both** hosts. [verify.yml](verify.yml) uses SSH from the controller.
The notation `alice:alice_secondary` identifies the account and key file.
An `ok` in the refusal task requires SSH status 255 and `Permission denied`.
The admin check requires `sudo -n id -un` to print `root`.

| Scenario | Observed result | Log lines |
|---|---|---|
| Connectivity | SSH and root escalation checks passed. | [1–23](ci-run.log#L1-L23) |
| Input validation | Ten expected refusals per host, including an empty list, all inactive and a malformed key that passed the format check. A valid list passed. | [70–439](ci-run.log#L70-L439) |
| OpenSSH parsing | OpenSSH rejected the malformed key. The test checked the refusal message. | [195–204](ci-run.log#L195-L204) |
| Discovery | The initial discovery selected Bob, Dave and Erin. Marking the connection account inactive triggered the expected refusal. | [522–573](ci-run.log#L522-L573) |
| Check mode | Five tasks predicted changes. Alice and the role’s sudoers files remained absent. Bob, Dave, Breakglass and Erin with her old key still logged in. | [609–616](ci-run.log#L609-L616), [771–831](ci-run.log#L771-L831) |
| First application | Five tasks changed. Alice reached root with each key and Erin with her new key. Breakglass retained login. Bob, Dave and Erin’s old key were refused. | [978–1008](ci-run.log#L978-L1008) |
| Same input again | Each host reported `ok=22 changed=0 unreachable=0 failed=0`. | [1157–1158](ci-run.log#L1157-L1158) |
| Expiration | Account and home checks passed. The test restored Dave’s key and required SSH status 255 with an account-expired message. This test setup accounts for the later `changed=1`. | [1179–1201](ci-run.log#L1179-L1201) |
| Revoke one key | Alice’s primary key retained sudo. Her secondary key was refused. The two changes updated Alice’s keys and removed Dave’s restored key. | [1315–1376](ci-run.log#L1315-L1376) |
| Change membership | Bob regained sudo, Erin retained sudo, Alice and Dave were denied login, and Breakglass could still log in. | [1517–1543](ci-run.log#L1517-L1543) |
| Empty list, full playbook | Both hosts rejected the list with `changed=0 failed=1`. Bob and Erin still reached root. The harness completed successfully. | [1584–1622](ci-run.log#L1584-L1622) |

## Limits

The check-mode assertions cover the accounts, files and logins described above.
Public key parsing cannot establish private key possession. This run exercised
normal sudo discovery and did not inject a sudo operational error. The tests
did not cover full virtual machines, existing sessions or enforcing SELinux.
