# Boorusama Monloader

This fork adds a Send to Monloader action to the post context menu and share sheet. You can also select it as a thumbnail action in each booru profile's listing settings. The action queues the booru post URL through Monloader's API.

Open Monloader settings from a post's context menu, enter the server URL and a Monloader API token, then save. The token is stored using platform secure storage. Use HTTPS or a trusted VPN connection because HTTP transmits the token without encryption. No token is included in this repository.

The Android application ID is `com.degenk.boorusama.monloader`, allowing installation alongside upstream Boorusama.

## Builds and updates

The Monloader Android build workflow generates a downloadable APK artifact. The weekly release check proposes a pull request for the latest upstream release and dispatches an Android build. Merge the PR after checking the build. Merge conflicts require manual resolution. Enable GitHub Actions and allow Actions to create pull requests in repository settings if the scheduled job cannot open one.

The default APK uses the build runner's debug signing key. For install-over updates, configure a persistent Android signing key before distributing builds. Keep the keystore and passwords in GitHub Actions secrets.

This fork retains the upstream GPL-3.0 license. See the original README for development instructions.
