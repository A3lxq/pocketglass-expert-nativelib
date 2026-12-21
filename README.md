# Pocketglass -- DriftwoodPay Pro (Native Library Reverse Engineering)

![banner](banner.jpeg)

**Difficulty: Expert tier.** Sixth box of **Pocketglass**. The Pro-tier
license gate is implemented entirely in a native library
(`lib/x86_64/libdriftwood.so`), unstripped and unobfuscated on purpose
except for an XOR-encoded license string inside `check_license`.
Pull the `.so` straight out of the real served APK and disassemble it
with objdump/Ghidra/radare2 -- no emulator, no execution needed -- to
recover the XOR key and the encoded bytes, then work out
`derive_vault_token`'s transform by reading it the same way. 10 real
flags, no decoys.
