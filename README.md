# Refresh Rate Memory

Remembers the laptop display's refresh rate separately for AC and battery.
It has no icon and no panel. Choose the rate in Omarchy's own display panel.

## Requirements

Omarchy 4.6 or later, with its battery service enabled, on a laptop whose display offers more than one rate.

## Install

```bash
omarchy plugin add <repo-or-path> --enable --yes
```

## Usage

1. Connect the charger and choose a rate in the display panel.
2. Disconnect the charger and choose another rate.

The plugin restores each rate when the power source changes. A new choice replaces the rate of the current source.
Omarchy restores the power profile. The rate does not depend on the profile.

## Configure

There are no settings. The rates are in `~/.local/state/omarchy/refresh-rate/ac` and `battery`.

## Limits

- It changes only the built-in display.
- If you never chose a rate in the display panel, choose one and run `omarchy restart shell` once.

## Remove

```bash
omarchy plugin remove tymurbogach.refresh-rate --yes
rm -r ~/.local/state/omarchy/refresh-rate
```

## License

MIT. See [LICENSE](LICENSE).
