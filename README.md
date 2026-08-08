# PipeWire DSP profiles

Standalone WirePlumber DSP profiles for supported laptop speakers.

Run the Justfile from this directory to choose a profile, or provide one of
`omnibook-fh0xxx`, `thinkpad-x1-gen7`, or `thinkpad-x1-gen9` explicitly:

```bash
just
just install thinkpad-x1-gen9
```

The `install` recipe copies the selected profile into
`/etc/wireplumber/wireplumber.conf.d/`, substitutes the selected audio device,
and restarts PipeWire, PipeWire Pulse, and WirePlumber. Run it again for the
same profile to disable it.
