/// Public keys built into the app (docs/security/licensing.md).
///
/// These are the DEVELOPMENT keys made by `license keygen` into
/// ~/.pharmacy-manager/dev-keys. Before the first real release, generate
/// production keys, keep the private halves offline, and replace both values.
library;

/// Checks activation codes and library signatures (Ed25519).
const signingPublicKeyHex =
    'de6e227c748525df93bc9b09ac7e97996e79e4c011049ad789656b8a2acc51e8';

/// Seals the master key slot (X25519).
const masterPublicKeyHex =
    'e7c4bf363b1738c9e2fc6485e04f5bbb1d01fed4c3e51a0c52d501fbd30bf531';

List<int> hexBytes(String hex) => [
  for (var i = 0; i < hex.length; i += 2)
    int.parse(hex.substring(i, i + 2), radix: 16),
];

String bytesHex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
