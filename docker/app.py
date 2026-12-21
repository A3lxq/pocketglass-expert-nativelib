import os, sys
sys.path.insert(0, "/opt")
from generate_flags import flag_for
from flask import Flask, request, jsonify, send_file, abort

CTF_SECRET = os.environ["CTF_SECRET"]
LICENSE_KEY = "DWP-LICENSE-8f2e"
VAULT_TOKEN = "e2f8-ESNECIL-PWD-VAULT"

app = Flask(__name__)

@app.get("/")
def index():
    return """<h1>DriftwoodPay Pro</h1><p><a href="/download/driftwoodpay-pro.apk">Download the app</a></p>"""

@app.get("/download/driftwoodpay-pro.apk")
def download_apk():
    return send_file("/opt/driftwoodpay-pro.apk", mimetype="application/vnd.android.package-archive")

@app.get("/api/ping")
def ping():
    return jsonify(status="ok",
                    hint="LicenseGate.checkLicense/deriveVaultToken are native -- see lib/x86_64/libdriftwood.so",
                    flag_1=flag_for(1, CTF_SECRET))

@app.get("/api/pro/symbols")
def symbols():
    return jsonify(exported=["check_license", "derive_vault_token"], flag_2=flag_for(2, CTF_SECRET))

@app.post("/api/pro/license/attempt")
def license_attempt():
    data = request.get_json(silent=True) or {}
    key = data.get("key", "")
    if key == "":
        abort(400)
    if key != LICENSE_KEY:
        return jsonify(valid=False, flag_3=flag_for(3, CTF_SECRET))
    return jsonify(valid=True, flag_4=flag_for(4, CTF_SECRET))

@app.post("/api/pro/license/unlock")
def license_unlock():
    data = request.get_json(silent=True) or {}
    if data.get("key") != LICENSE_KEY:
        abort(403)
    return jsonify(pro_unlocked=True, flag_5=flag_for(5, CTF_SECRET))

@app.get("/api/pro/features")
def features():
    if request.headers.get("X-License-Key") != LICENSE_KEY:
        abort(403)
    return jsonify(features=["export-csv", "vault-access"], flag_6=flag_for(6, CTF_SECRET))

@app.post("/api/pro/vault/derive")
def vault_derive():
    data = request.get_json(silent=True) or {}
    if data.get("license_key") != LICENSE_KEY:
        abort(403)
    return jsonify(hint="derive_vault_token() reverses the key and appends -VAULT",
                    flag_7=flag_for(7, CTF_SECRET))

@app.get("/api/pro/vault/status")
def vault_status():
    if request.headers.get("X-Vault-Token") != VAULT_TOKEN:
        abort(401)
    return jsonify(vault="present", flag_8=flag_for(8, CTF_SECRET))

@app.get("/api/pro/vault/contents")
def vault_contents():
    if request.headers.get("X-Vault-Token") != VAULT_TOKEN:
        abort(401)
    return jsonify(contents=["legacy-export-2021.csv", "signing-key-backup.pem"], flag_9=flag_for(9, CTF_SECRET))

@app.post("/api/pro/vault/export")
def vault_export():
    if request.headers.get("X-Vault-Token") != VAULT_TOKEN:
        abort(401)
    return jsonify(root_flag=flag_for(10, CTF_SECRET))

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
