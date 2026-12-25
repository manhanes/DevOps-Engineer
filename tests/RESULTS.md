# Test results

These lines come from a real run of `tests/run.sh` in my CI, on Ubuntu 24.04 and Rocky Linux 9.
The full log is in `ci-run.log`. Each login is a real SSH connection, shown as `user:key`.
In the checks for refused logins, `ok` means the login was refused, as expected.

Code tested: commit `0680e54`, on 2026-12-24.

## 1. Active admins can log in and use sudo

Log block "First run", `Active admins log in and become root`:

```
ok: [ubuntu -> localhost] => (item=alice:alice)
ok: [ubuntu -> localhost] => (item=erin:erin)
ok: [rocky -> localhost] => (item=alice:alice)
ok: [rocky -> localhost] => (item=erin:erin)
```

## 2. People who are inactive (bob) or not listed (dave) cannot log in. Neither can an old key (erin:old)

Log block "First run", `Everyone else is refused`:

```
ok: [ubuntu -> localhost] => (item=bob:bob)
ok: [ubuntu -> localhost] => (item=dave:dave)
ok: [ubuntu -> localhost] => (item=erin:old)
ok: [rocky -> localhost] => (item=bob:bob)
ok: [rocky -> localhost] => (item=dave:dave)
ok: [rocky -> localhost] => (item=erin:old)
```

## 3. Running it again changes nothing

Log block "Second run", `PLAY RECAP`:

```
rocky : ok=20 changed=0 unreachable=0 failed=0 skipped=0 rescued=0 ignored=0
ubuntu : ok=20 changed=0 unreachable=0 failed=0 skipped=0 rescued=0 ignored=0
```

## 4. A removed account stays closed even if its key is put back

Log block "Second run", `Try to log in with the key that was put back`:

```
ok: [ubuntu -> localhost]
ok: [rocky -> localhost]
```

## 5. Check mode works before the new user exists, and changes nothing

Log block "Check mode", `Check that neither exists`:

```
ok: [ubuntu]
ok: [rocky]
```

## 6. Someone can come back (bob), and someone else can leave (alice)

Log block "alice leaves the list", `Active admins log in and become root / Everyone else is refused`:

```
ok: [ubuntu -> localhost] => (item=bob:bob)
ok: [rocky -> localhost] => (item=bob:bob)
ok: [ubuntu -> localhost] => (item=alice:alice)
ok: [rocky -> localhost] => (item=alice:alice)
```

## 7. A list with no active admin is refused, and the current admins still log in

Log block "Empty list", `Refuse to leave the server without an admin / Active admins log in and become root`:

```
fatal: [ubuntu]: FAILED! => "Refusing to continue: admin_access_admins has no active admin, so nobody could log in."
fatal: [rocky]: FAILED! => "Refusing to continue: admin_access_admins has no active admin, so nobody could log in."
ok: [ubuntu -> localhost] => (item=bob:bob)
ok: [ubuntu -> localhost] => (item=erin:erin)
ok: [rocky -> localhost] => (item=bob:bob)
ok: [rocky -> localhost] => (item=erin:erin)
```

## Not proven here

Containers are not complete servers: systemd and SELinux in enforcing mode were not tested.
