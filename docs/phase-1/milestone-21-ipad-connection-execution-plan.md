# P1-M21 execution plan: iPad connection

Status: Active

Add the Make targets and verify device discovery, signing, in-place installation and launch.

## Order of work

1. Inspect paired devices and confirm how CoreDevice identifies each family.
2. Share the install recipe and add the explicit targets. Update the install and renewal instructions.
3. Check device routing and missing-device errors. Install and launch on each reachable physical device, then run `make check`.
4. Record the commands and device results. Leave any device check that could not run open.

## Verification

- Make dry runs confirmed that `make install` uses the same recipe as `make install-iphone` and that `make install-ipad` selects the iPad family. Passing the paired iPhone to `make install-ipad` was rejected before signing. With an empty device list, the recipe gave the connect-and-trust instruction before signing.
- `make install-iphone` built and installed the signed app on the owner’s iPhone. The phone was locked at launch, so launch still needs verification.
- The owner’s iPad Air was connected and paired. `make install-ipad` detected that Developer Mode was disabled and stopped before signing. Enable Developer Mode, reconnect and unlock the iPad, then retry the install and launch.
- `make check` passed with the iPhone 17 simulator, including 263 package tests and 120 app tests.
