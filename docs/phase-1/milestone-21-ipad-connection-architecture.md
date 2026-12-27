# P1-M21 architecture: iPad connection

Status: Active

The Makefile selects a physical device through CoreDevice and uses the same signed build, in-place install and launch for both families.

## Parts

- `install` is an alias for `install-iphone`. Each explicit target supplies its device family to a shared Make recipe.
- Device discovery is filtered by family and physical hardware. An explicit `DEVICE` can identify a specific paired device.
- The signing workflow uses the existing profile renewal and bundle identifier. The iOS app already targets both device families.
- Expiry messages use the install command for the current device.
