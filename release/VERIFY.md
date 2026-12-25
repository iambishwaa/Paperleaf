# Verify Paperleaf before opening it

Requires macOS 14 or newer on Intel or Apple silicon. Obtain the SHA-256 digest of Bishwaa.pem independently from the publisher, Bishwaa Adhikarii. In Terminal, from the directory containing the three release files, run

    shasum -a 256 Bishwaa.pem
    openssl dgst -sha256 -verify Bishwaa.pem -signature Paperleaf-universal.zip.sig Paperleaf-universal.zip

Check the digest and look for “Verified OK”. Stop if either check fails. A valid signature proves that the holder of the matching private key signed those exact bytes. It does not prove safety. A public key downloaded alongside the archive needs an independent trust check.

Paperleaf is locally built and has no Apple notarization. macOS may block it. Review the source and build locally with ./build.sh if you prefer. Do not disable Gatekeeper.

## Release files

Download [Paperleaf-universal.zip](https://github.com/iambishwaa/Paperleaf/releases/latest/download/Paperleaf-universal.zip), [Paperleaf-universal.zip.sig](https://github.com/iambishwaa/Paperleaf/releases/latest/download/Paperleaf-universal.zip.sig) and [Bishwaa.pem](Bishwaa.pem?raw=true). Keep the ZIP intact for verification. If your browser extracts downloads automatically, turn off automatic extraction for this download.

The expected SHA-256 digest of the public key file is `c966316dff88c929ce050a5b2aeec2ae3e9a1795dab78ff2039c6cf7a291e8a1`. For stronger assurance, confirm it through a separate trusted channel.
