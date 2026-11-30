# fastfetch logos

Pre-rendered distro logos for the fastfetch banner. `ndbash-config.sh` picks
`<ID>.ansi`, where `ID` comes from `/etc/os-release` (`debian`, `ubuntu`, ...).
Hosts with no matching file get fastfetch's built-in small ASCII logo.

| File | Source |
| --- | --- |
| `debian.ansi` | Debian Open Use Logo (`openlogo-nd-100.png` from <https://www.debian.org/logos/>), background made transparent and upscaled 4x |
| `ubuntu.ansi` | Ubuntu "Circle of Friends" logo (`UbuntuCoF.svg` on Wikimedia Commons, rendered to PNG) |

The logos are trademarks of their owners and are included here only to
identify the distribution in a personal terminal banner.

## Adding a distro

1. Put a PNG with a transparent background in `src/<ID>.png`, where `<ID>`
   matches `ID=` in that distro's `/etc/os-release`.
2. Run `render.sh` (see the comments in it for the container one-liner).
3. Commit both the PNG and the generated `.ansi` file.
