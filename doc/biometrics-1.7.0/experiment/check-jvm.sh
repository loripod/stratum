#!/usr/bin/env bash
# Host-only test doubles. These classes never enter the Android source or build.
set -euo pipefail
umask 077
if [[ $# != 1 ]]; then
    echo "Usage: bash check-jvm.sh OUTPUT_OF_REPRODUCE" >&2
    exit 2
fi
cd -- "$1"
sha256sum --check <<'HASHES'
08108ea780205bd54603088a62a6dd5378f63bd25542674be24cd4cdb8191a09  base.aar
c104f170fc9611687354d6243e5a54acb49803da0d9270a6b8417db277a4f862  core-backport.aar
b1444c654bc768db71461ec5a9e7665911cf17e3c6818ca4a225057a497f27a7  core-1.20.0.aar
HASHES
cd -- "$(mktemp -d ./probe.XXXXXXXX)"
for v in base core-backport core-1.20.0; do
    unzip -p "../$v.aar" classes.jar > "$v.jar"
done
mkdir -p android/content/pm android/hardware/fingerprint android/os
cat > android/content/pm/PackageManager.java <<'JAVA'
package android.content.pm;
public class PackageManager {
    public boolean present;
    public boolean hasSystemFeature(String feature) {
        return present && feature.equals("android.hardware.fingerprint");
    }
}
JAVA
cat > android/content/Context.java <<'JAVA'
package android.content;
import android.content.pm.PackageManager;
public class Context {
    public final PackageManager pm = new PackageManager();
    public Object service;
    public PackageManager getPackageManager() { return pm; }
    public <T> T getSystemService(Class<T> type) { return type.cast(service); }
}
JAVA
echo 'package android.os; public class Handler {}' > android/os/Handler.java
echo 'package android.os; public class CancellationSignal {}' > android/os/CancellationSignal.java
cat > android/hardware/fingerprint/FingerprintManager.java <<'JAVA'
package android.hardware.fingerprint;
import android.os.*;
import javax.crypto.Cipher;
public class FingerprintManager {
    public boolean hardware, enrolled;
    public int calls, flags;
    public CryptoObject arg;
    public CancellationSignal signal;
    public AuthenticationCallback cb;
    public Handler handler;
    public boolean isHardwareDetected() { return hardware; }
    public boolean hasEnrolledFingerprints() { return enrolled; }
    public void authenticate(CryptoObject c, CancellationSignal s, int f, AuthenticationCallback a, Handler h) {
        ++calls;
        arg = c;
        signal = s;
        flags = f;
        cb = a;
        handler = h;
    }
    public static final class CryptoObject {
        private final Cipher cipher;
        public CryptoObject(Cipher c) { cipher = c; }
        public Cipher getCipher() { return cipher; }
    }
    public static class AuthenticationResult {}
    public static abstract class AuthenticationCallback {
        public void onAuthenticationFailed() {}
        public void onAuthenticationHelp(int code, CharSequence msg) {}
        public void onAuthenticationError(int code, CharSequence msg) {}
        public void onAuthenticationSucceeded(AuthenticationResult r) {}
    }
}
JAVA
cat > Probe.java <<'JAVA'
import android.content.Context;
import android.hardware.fingerprint.FingerprintManager;
import android.os.CancellationSignal;
import android.os.Handler;
import androidx.core.hardware.fingerprint.FingerprintManagerCompat;
import javax.crypto.Cipher;

@SuppressWarnings("deprecation")
public class Probe extends FingerprintManagerCompat.AuthenticationCallback {
    int failures, helps, errors, successes;
    public void onAuthenticationFailed() { failures++; }
    public void onAuthenticationHelp(int code, CharSequence msg) {
        if (code == 3 && "help".contentEquals(msg)) helps++;
    }
    public void onAuthenticationError(int code, CharSequence msg) {
        if (code == 5 && "cancel".contentEquals(msg)) errors++;
    }
    public void onAuthenticationSucceeded(FingerprintManagerCompat.AuthenticationResult r) { successes++; }

    static int checks;
    static void check(boolean ok) {
        if (!ok) throw new AssertionError("Failed check " + (checks + 1));
        ++checks;
    }

    public static void main(String[] args) throws Exception {
        boolean stub = args[0].equals("base");
        var c = new Context();
        var sys = new FingerprintManager();
        var observer = new Probe();
        var signal = new CancellationSignal();
        var handler = new Handler();
        // Object identity only. No keys, encryption or authentication on the host.
        var cipher = Cipher.getInstance("AES/CBC/PKCS5Padding");
        var obj = new FingerprintManagerCompat.CryptoObject(cipher);
        for (int i = 0; i < 16; ++i) {
            c.pm.present = (i & 1) != 0;
            c.service = (i & 2) != 0 ? sys : null;
            sys.hardware = (i & 4) != 0;
            sys.enrolled = (i & 8) != 0;
            var compat = FingerprintManagerCompat.from(c);
            boolean present = !stub && c.pm.present && c.service != null;
            check(compat.isHardwareDetected() == (present && sys.hardware));
            check(compat.hasEnrolledFingerprints() == (present && sys.enrolled));
        }
        var fp = FingerprintManagerCompat.from(c);
        c.service = null;
        fp.authenticate(obj, 0, signal, observer, handler);
        check(sys.calls == 0 && observer.successes == 0);
        c.service = sys;
        fp.authenticate(obj, 0, signal, observer, handler);
        check(observer.successes == 0 && sys.calls == (stub ? 0 : 1));
        if (!stub) {
            check(sys.signal == signal && sys.handler == handler && sys.flags == 0);
            check(sys.arg.getCipher() == cipher);
            sys.cb.onAuthenticationHelp(3, "help");
            check(observer.helps == 1 && observer.successes == 0);
            sys.cb.onAuthenticationFailed();
            check(observer.failures == 1 && observer.successes == 0);
            sys.cb.onAuthenticationError(5, "cancel");
            check(observer.errors == 1 && observer.successes == 0);
        }
        System.out.println(args[0] + " checks passed: " + checks);
    }
}
JAVA
javac -proc:none -cp core-backport.jar -d out Probe.java android/{content,content/pm,hardware/fingerprint,os}/*.java
for v in base core-backport core-1.20.0; do
    java -cp "out:$v.jar" Probe "$v"
done
