# Verify a Paperleaf download

Download all three files from the **same [GitHub release](https://github.com/iambishwaa/Paperleaf/releases)**. Keep the ZIP intact until verification finishes.

- `Paperleaf-universal.zip` contains the Mac app.
- `Paperleaf-universal.zip.sig` is the signature for that specific ZIP.
- `Bishwaa-public-key.pem` is Bishwaa Adhikarii’s public verification key. Anyone can use it to check a release. Only the publisher holds the private signing key.

In Terminal, open the folder containing the three files and run

```sh
shasum -a 256 Bishwaa-public-key.pem
openssl dgst -sha256 -verify Bishwaa-public-key.pem -signature Paperleaf-universal.zip.sig Paperleaf-universal.zip
```

The public key file’s SHA-256 digest is `c966316dff88c929ce050a5b2aeec2ae3e9a1795dab78ff2039c6cf7a291e8a1`. Confirm this fingerprint with the publisher through an independent trusted channel.

Check that the digest matches and OpenSSL prints **Verified OK**. Stop if either check fails. A valid signature confirms that the holder of the matching private key signed those exact bytes. It does not guarantee software safety.

Paperleaf requires macOS 14 or newer on Intel or Apple silicon. The app has no Apple notarization. macOS may block it. You can also review the source and build locally with `./build.sh`. Do not disable Gatekeeper.
