# Licensing tool

`license` issues activation codes, signs medicine-library files and opens the master key slot for data recovery. See [Licensing](../../docs/security/licensing.md) and [Encryption](../../docs/security/encryption.md).

## Build

```bash
cd tools/licensing
go build -o license .     # license.exe on Windows
```

## Use

```bash
license keygen                              # once; writes ~/.pharmacy-manager/dev-keys
license issue --device 7KQ2-M9XA-4TPC-HW3D --pharmacy "صيدلية النور" --support-until 2027-12-31 --qr code.png
license list --pharmacy النور
license sign-library library-2027-01.db     # writes library-2027-01.db.sig
license recover --backup pharmacy-2027-01-05-2130.phbk
license recover --slot <recovery request code shown by the app>
```

- `issue` reuses the pharmacy ID of an earlier code with the same name, so every device of one pharmacy shares it. Pass `--pharmacy-id` to choose it yourself.
- Every issued code is kept in `~/.pharmacy-manager/licenses.jsonl` for reissuing.
- `--keys <folder>` and `--records <file>` choose other locations, for example the production keys on the offline USB stick.

## Keys

`keygen` prints two public keys. Put them in `app/lib/security/public_keys.dart`. The private keys (`signing.key`, `master.key`) never go in the repository or CI. See [Protecting the private keys](../../docs/security/licensing.md#protecting-the-private-keys).

## Tests

```bash
go test ./...
go test . -run TestSharedVectors -update   # after a deliberate format change
```

`TestSharedVectors` writes `app/test/fixtures/licensing_vectors.json`, which the app's tests read, so the Go and Dart code agree on every format. The keys in it are test keys only.
