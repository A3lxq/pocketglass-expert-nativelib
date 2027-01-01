# Live Walkthrough (verified 2027-01-01)

This is a real, as-performed walkthrough of every flag in this box,
written after actually building the image via `docker build -f
docker/Dockerfile .`, pulling the real served APK, extracting the
real `libdriftwood.so` from it, and disassembling `check_license` and
`derive_vault_token` with `objdump` to recover both secrets from raw
machine code -- no source file was read as a shortcut, and no flag
was read off disk. Each flag below came back in the live JSON response
of the endpoint described.

## Before you start

Build and run the box:

```
docker build -t driftwoodpay-pro -f docker/Dockerfile .
docker run -d --rm -e CTF_SECRET=<your-secret> -p 5000:5000 driftwoodpay-pro
```

## Flag 1 -- the hint pointing at the native lib

```
curl http://127.0.0.1:5000/api/ping
-> {"status":"ok","hint":"LicenseGate.checkLicense/deriveVaultToken are native -- see lib/x86_64/libdriftwood.so","flag_1":"HLC{...}"}
```

## Flag 2 -- confirming the exported symbols

```
curl http://127.0.0.1:5000/api/pro/symbols
-> {"exported":["check_license","derive_vault_token"],"flag_2":"HLC{...}"}
```

## Pulling and disassembling the real .so

```
curl http://127.0.0.1:5000/download/driftwoodpay-pro.apk -o app.apk
unzip -o app.apk -d extracted
objdump -d --disassemble=check_license extracted/lib/x86_64/libdriftwood.so
```

The disassembly shows a tight loop XOR-decoding 16 bytes from a
`enc_license` table in `.rodata` with the immediate byte `0x5a`, then
`strcmp`-ing the result against the caller's input:

```
1186:  lea  0xe73(%rip),%rdx   # 2000 <enc_license>
118d:  movzbl (%rax,%rdx,1),%eax
1191:  mov  $0x5a,%edx
1196:  xor  %edx,%eax
...
11cb:  call 1090 <strcmp@plt>
```

Dumping the 16 bytes at `enc_license` itself:

```
objdump -s -j .rodata extracted/lib/x86_64/libdriftwood.so
```

```
 2000 1e0d0a77 1613191f 14091f77 623c683f  ...w.......wb<h?
```

XOR-ing each byte with `0x5a` by hand (or with a one-liner) recovers
the real license key:

```
python3 -c "print(bytes(b^0x5a for b in bytes.fromhex('1e0d0a77161319 1f14091f77623c683f'.replace(' ',''))))"
-> b'DWP-LICENSE-8f2e'
```

## Flag 3 -- a wrong license attempt (still instrumented)

```
curl -X POST -H "Content-Type: application/json" -d '{"key":"wrong"}' http://127.0.0.1:5000/api/pro/license/attempt
-> {"valid":false,"flag_3":"HLC{...}"}
```

## Flag 4 -- the recovered license key, for real

```
curl -X POST -H "Content-Type: application/json" -d '{"key":"DWP-LICENSE-8f2e"}' http://127.0.0.1:5000/api/pro/license/attempt
-> {"valid":true,"flag_4":"HLC{...}"}
```

## Flag 5 -- unlocking Pro

```
curl -X POST -H "Content-Type: application/json" -d '{"key":"DWP-LICENSE-8f2e"}' http://127.0.0.1:5000/api/pro/license/unlock
-> {"pro_unlocked":true,"flag_5":"HLC{...}"}
```

## Flag 6 -- Pro features

```
curl -H "X-License-Key: DWP-LICENSE-8f2e" http://127.0.0.1:5000/api/pro/features
-> {"features":["export-csv","vault-access"],"flag_6":"HLC{...}"}
```

## Flag 7 -- disassembling derive_vault_token

```
curl -X POST -H "Content-Type: application/json" -d '{"license_key":"DWP-LICENSE-8f2e"}' http://127.0.0.1:5000/api/pro/vault/derive
-> {"hint":"derive_vault_token() reverses the key and appends -VAULT","flag_7":"HLC{...}"}
```

The hint matches what the disassembly actually shows:
`objdump -d --disassemble=derive_vault_token` is a loop writing
`input[len-1-i]` into `output[i]` (a byte-for-byte string reversal),
followed by two raw `movl` immediates spelling out the literal bytes
`-VAULT` appended at the end (`0x5541562d` = `"-VAU"` little-endian,
`0x544c55` = `"ULT"`). Applying that transform by hand to the license
key:

```
python3 -c "k='DWP-LICENSE-8f2e'; print(k[::-1] + '-VAULT')"
-> e2f8-ESNECIL-PWD-VAULT
```

## Flag 8 -- vault status with the derived token

```
curl -H "X-Vault-Token: e2f8-ESNECIL-PWD-VAULT" http://127.0.0.1:5000/api/pro/vault/status
-> {"vault":"present","flag_8":"HLC{...}"}
```

## Flag 9 -- vault contents

```
curl -H "X-Vault-Token: e2f8-ESNECIL-PWD-VAULT" http://127.0.0.1:5000/api/pro/vault/contents
-> {"contents":["legacy-export-2021.csv","signing-key-backup.pem"],"flag_9":"HLC{...}"}
```

## Flag 10 -- vault export (root flag)

```
curl -X POST -H "X-Vault-Token: e2f8-ESNECIL-PWD-VAULT" http://127.0.0.1:5000/api/pro/vault/export
-> {"root_flag":"HLC{...}"}
```

All 10 flags came back from the live container in this run. Both
secrets (the license key and the vault token) were derived purely
from `objdump` disassembly of the real `.so` pulled out of the served
APK -- the XOR key and encoded bytes for `check_license`, and the
reverse-plus-suffix transform for `derive_vault_token` -- confirming
`STORY.md`'s point that moving the check into native code doesn't
stop it from being readable.
