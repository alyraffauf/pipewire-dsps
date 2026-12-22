# PipeWire DSP profiles

Standalone WirePlumber DSP profiles for supported laptop speakers.

## Fedora dependencies

Install these packages before enabling a profile. On Fedora Atomic systems,
layer them with `rpm-ostree install`; on package-managed Fedora systems, use
`dnf install` instead.

```bash
sudo rpm-ostree install \
  lsp-plugins-lv2 \
  lv2-bankstown \
  pipewire-module-filter-chain-lv2
```

Run the Justfile from this directory to choose a profile, or provide one of
`omnibook-fh0xxx`, `thinkpad-x1-gen7`, `thinkpad-x1-gen9`, or
`zenbook-um3405ga` explicitly:

```bash
just
just install zenbook-um3405ga
```

The `install` recipe copies the selected profile into
`/etc/wireplumber/wireplumber.conf.d/`, substitutes the selected audio device,
and restarts PipeWire, PipeWire Pulse, and WirePlumber. Run it again for the
same profile to disable it.
