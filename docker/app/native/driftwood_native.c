#include <string.h>

/* lib/x86_64/libdriftwood.so -- JNI-style native lib. Static-analysis
 * artifact (disassemble with ghidra/radare2/objdump; it is never
 * executed on a device in this challenge). */

/* volatile so the compiler can't see these as compile-time constants and
 * fold the whole decode loop below into the plaintext string -- the point
 * of this challenge is a real runtime XOR loop a player decodes by hand
 * from the disassembly, not an inlined literal. */
static volatile const unsigned char enc_license[] = {
    0x1e,0x0d,0x0a,0x77,0x16,0x13,0x19,0x1f,0x14,0x09,0x1f,0x77,0x62,0x3c,0x68,0x3f
};
static const int enc_license_len = 16;
static volatile const unsigned char XOR_KEY = 0x5a;

int check_license(const char *key) {
    char buf[32];
    int i;
    for (i = 0; i < enc_license_len; i++) {
        buf[i] = (char)(enc_license[i] ^ XOR_KEY);
    }
    buf[enc_license_len] = 0;
    return strcmp(key, buf) == 0;
}

/* Reverses the license key and appends "-VAULT" -- used as the vault
 * access token once the license check above passes. */
void derive_vault_token(const char *license_key, char *out) {
    int len = (int)strlen(license_key);
    int i;
    for (i = 0; i < len; i++) {
        out[i] = license_key[len - 1 - i];
    }
    out[len] = 0;
    strcat(out, "-VAULT");
}
