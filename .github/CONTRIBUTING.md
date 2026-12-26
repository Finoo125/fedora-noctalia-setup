# Contributing

Thank you for helping. Small things count: a typo, a missing app, a report that it worked on your laptop.

- **Something is broken:** open a [bug report](https://github.com/Finoo125/noctalia-starter-fedora/issues/new/choose). The
  log is `~/.cache/fedora-noctalia-setup/install.log`; read it before you share it, it contains your user name.
- **An idea for a look, an app or a driver:** open an idea. For a look, a picture says the most.
- **A change of your own:** [Development](../docs/development.md) shows where things are and how to add an app, a look or a
  driver. Before you open a pull request:

```bash
bash tests/run.sh
shellcheck get.sh install.sh bin/* lib/*.sh tests/*.sh
./install.sh --dry-run
```

Reports from real hardware help most right now: NVIDIA cards, Secure Boot, game controllers and fingerprint readers.
