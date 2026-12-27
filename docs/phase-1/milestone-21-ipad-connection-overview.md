# P1-M21 overview: iPad connection

Status: Active

Install and launch Deck Smash on the owner's physical iPhone or iPad from Make. The commands follow the existing signed install and renewal workflow.

## Goal

- `make install` and `make install-iphone` install on the iPhone.
- `make install-ipad` installs on the iPad.

## Completion checklist

- [x] The three commands resolve to the intended device family, with useful errors when a device is absent.
- [ ] Both physical devices accept the signed app and launch it.
- [x] Install instructions and in-app renewal messages name the right commands.
- [x] `make check` passes.
