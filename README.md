sa-auto-ssh
===========
[![Build Status](https://github.com/softasap/sa-auto-ssh/workflows/CI/badge.svg?event=push)](https://github.com/softasap/sa-auto-ssh/actions?query=workflow%3ACI)


Persistent ssh tunnels via autossh.

Supported platforms: Ubuntu (jammy, noble), Debian (bookworm, trixie),
Rocky Linux 9 (autossh from EPEL 9), Alpine 3.19+ (community repo —
single-tunnel openrc via the packaged init + `/etc/conf.d/autossh`).

The legacy upstart detection (`/sbin/init --version` probing) and the
upstart template are dropped — systemd units on systemd families, the
packaged openrc service on alpine.

Simple:

```YAML

vars:

  - autossh_forwarded_rules:
    - {
      forward_line: "-NL 9090:192.168.0.3:80",
      forward_host: "remoteuser@remotehost"
      }
    - {
      forward_line: "-NL 9091:192.168.0.151:80",
      forward_host: "remoteuser@remotehost"
      }

...

roles:

     - {
         role: "sa-auto-ssh",
         autossh_forwarded_rules: "{{autossh_forwarded_rules}}"
       }

```


Advanced:

```YAML

option_create_user: true
autossh_user: "autossh"

autossh_debug: False
autossh_gatetime: 30
autossh_first_poll: 30
autossh_loglevel: 0
autossh_pidfile: "/var/run/autossh/autossh.pid"
autossh_port: 0

```

Role variables (defaults, see `defaults/main.yml`):

| Variable | Default | Purpose |
|----------|---------|---------|
| `option_create_user` | `false` | create the dedicated tunnel user |
| `autossh_user` | ansible user | the tunnel account name |
| `autossh_user_shell` | `/bin/false` | tunnel account shell (forwards work without a login shell) |
| `autossh_key_path` | `/etc/ssh/autossh_key` | keypair the role generates and the tunnel authenticates with |
| `autossh_ssh_opts` | StrictHostKeyChecking/UserKnownHostsFile/ServerAlive/ExitOnForwardFailure options | appended to the tunnel command |
| `autossh_forwarded_rules` | `[]` | `{forward_line, forward_host}` items (forward_host = `user@host`) |
| `autossh_startup` | (legacy nested interface) | per-tunnel systemd unit definitions rendered from `templates/start/systemd.conf.j2` |
| `autossh_env` / `autossh_gatetime` / ... | (see defaults) | AUTOSSH_* environment knobs |

The role generates the tunnel keypair at `autossh_key_path` and authorizes
its public key for the tunnel target user (taken from the first
`forward_host`), so the tunnel authenticates without manual key dances.


Molecule testing
----------------

Default scenario (libvirt/KVM, local): `make molecule-libvirt`
(= `MOLECULE_TEST_ROLE=sa-auto-ssh poetry run molecule test -s default`)
across ubuntu2404, debian13 and alpine319. GOLD acceptance: a loopback
tunnel (`autossh@127.0.0.1`, `/32`-scoped) forwarding
`127.0.0.1:19999 → 127.0.0.1:22` — the verify asserts the forwarded port
listens and a `/dev/tcp` probe reads the remote sshd banner THROUGH the
tunnel (end-to-end traffic proof; nothing touches the control path).
Rocky9 is excluded this lane: the autossh package flip-flopped between
EPEL 9 snapshots (present in the live Packages dir, absent from the
fetched primary index) — excluded per lane rules; the packaged rpm exists
and a later lane can re-add EL9. Docker scenario (CI): geerlingguy
ubuntu2404/ubuntu2604 containers run sshd, so the same gold tunnel
acceptance executes in-container.


Copyright and license
---------------------


Code licensed under the [BSD 3 clause] (https://opensource.org/licenses/BSD-3-Clause) or the [MIT License] (http://opensource.org/licenses/MIT).

Subscribe for roles updates at [FB] (https://www.facebook.com/SoftAsap/)
