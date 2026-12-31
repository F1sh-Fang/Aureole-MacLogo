# Third-party notices

## LogoLightCore

Aureole's `Sources/AureoleCore` directory contains the `LogoLightCore` Swift sources
from [Ark0N/LogoLight](https://github.com/Ark0N/LogoLight), used under the MIT License.

Copyright (c) 2026 Ark0N

The full license text is in `LICENSE-LogoLightCore.txt` and is also copied into
`Aureole.app/Contents/Resources/LogoLightCore-LICENSE.txt` by the build script.

The copied files are unmodified. Aureole supplies its own menu-bar app, popover UI,
state model, bundle metadata, icon and build script. The `LogoLightCore` code provides
the CoreBrightness interface, fade handling, effects, and the automatic restoration of
the display-to-logo brightness mapping.

## Research references

- Apple Support: [About the illuminated Apple logo on MacBook Pro with PROLED XDR Display](https://support.apple.com/en-us/149248)
- [Ark0N/LogoLight](https://github.com/Ark0N/LogoLight), including its `docs/corebrightnessd.md`
- [HiroakiWest/logoglow](https://github.com/HiroakiWest/logoglow)
- [GOROman/macbookpro-apple-logo-analysis](https://github.com/GOROman/macbookpro-apple-logo-analysis)

These references informed the behavior; only `LogoLightCore` code is included.

## Apple marks

Aureole is not affiliated with, sponsored by, or endorsed by Apple Inc.
Apple and the Apple logo are trademarks of Apple Inc.
