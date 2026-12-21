package com.driftwoodpay.app;

// Pro-tier feature unlock. The actual check lives in libdriftwood.so
// (lib/x86_64/libdriftwood.so in this APK) -- check_license() and
// derive_vault_token() are both native, exported, and never obfuscate
// their own symbol names.
public class LicenseGate {
    static {
        System.loadLibrary("driftwood");
    }
    public native boolean checkLicense(String key);
    public native String deriveVaultToken(String licenseKey);
}
