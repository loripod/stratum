#!/usr/bin/env bash
# Offline with respect to the device. Only official package downloads are needed.
set -euo pipefail
umask 077
export LC_ALL=C
if [[ $# != 2 ]]; then
    echo "Usage: bash reproduce.sh STRATUM_GIT_CHECKOUT NEW_OUTPUT_DIRECTORY" >&2
    exit 2
fi
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
repo=$(git -C "$1" rev-parse --show-toplevel)
rev=86c4e7c520ce30a21fa2887f1ae484442f06225d
git -C "$repo" cat-file -e "$rev^{commit}"
mkdir -- "$2"
cd -- "$2"
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "Choose a new directory outside any Git working tree." >&2
    exit 2
fi
check_hash() {
    printf '%s  %s\n' "$1" "$2" | sha256sum --check -
}
fetch_checked() {
    curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
        --retry 2 --max-time 120 --output "$2" "$1"
    check_hash "$3" "$2"
}
patch="$here/stratum-1.7.0-backport.patch"
check_hash 43b1f6dfdb85ccc5fdb84c8369bf4324e51e6ca96ae77ad143bcc827aaac62e8 "$patch"
mkdir source
git -C "$repo" archive "$rev" Stratum.Core Stratum.Droid Stratum.Droid.Shared .editorconfig | tar -xf - -C source
(
    cd source
    git apply --check --whitespace=error "$patch"
    git apply "$patch"
)
nuget=https://api.nuget.org/v3-flatcontainer
maven=https://dl.google.com/dl/android/maven2/androidx
fetch_checked "$nuget/xamarin.androidx.core/1.19.1/xamarin.androidx.core.1.19.1.nupkg" core.nupkg \
    26d9382a0860c6cb29015037e18d511c668c2cb37d1956c3e79a2bd07932c128
fetch_checked "$nuget/xamarin.androidx.biometric/1.1.0.33/xamarin.androidx.biometric.1.1.0.33.nupkg" biometric.nupkg \
    87930c8b59b772e9c66039217a1e4a9280a2fd800e5b57942876533b4b2a332d
fetch_checked "$maven/core/core/1.19.1/core-1.19.1.aar" core-1.19.1.aar \
    08108ea780205bd54603088a62a6dd5378f63bd25542674be24cd4cdb8191a09
fetch_checked "$maven/biometric/biometric/1.1.0/biometric-1.1.0.aar" biometric-1.1.0.aar \
    270c7b7d99942d5ec1dd88594e4648feb33d8e31d8c3c2ab2321d49d9abdfc1f
fetch_checked "$maven/core/core/1.20.0/core-1.20.0.aar" core-1.20.0.aar \
    b1444c654bc768db71461ec5a9e7665911cf17e3c6818ca4a225057a497f27a7
unzip -p core.nupkg aar/androidx.core.core.aar > base.aar
cmp base.aar core-1.19.1.aar
unzip -p biometric.nupkg aar/androidx.biometric.biometric.aar | cmp - biometric-1.1.0.aar
for out in core-backport.aar repeat.aar; do
    python3 source/tools/backport-fingerprint.py base.aar core-1.20.0.aar "$out"
done
cmp core-backport.aar repeat.aar
python3 - <<'PY'
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile

def read_entries(data):
    with ZipFile(BytesIO(data)) as z:
        if len(set(z.namelist())) != len(z.namelist()) or z.testzip() is not None:
            raise SystemExit("Duplicate ZIP entries or CRC mismatch")
        return {name: z.read(name) for name in z.namelist()}

old, new, donor = (read_entries(Path(p).read_bytes())
                   for p in ("base.aar", "core-backport.aar", "core-1.20.0.aar"))
a, b, d = (read_entries(x.pop("classes.jar")) for x in (old, new, donor))
stem = "androidx/core/hardware/fingerprint/FingerprintManagerCompat"
family = {stem + s + ".class" for s in ("", "$AuthenticationCallback",
          "$AuthenticationResult", "$CryptoObject", "$Api23Impl", "$Api23Impl$1")}
delta = {k for k in b if a.get(k) != b[k]}
if old != new or not a.keys() <= b.keys() or delta != family or any(b[k] != d[k] for k in family):
    raise SystemExit("Unexpected change outside the six official classes or donor mismatch")
print(f"{len(family)} verified classes, {len(b)-len(delta)} unchanged JAR entries, {len(old)} unchanged AAR entries")
PY
check_hash c104f170fc9611687354d6243e5a54acb49803da0d9270a6b8417db277a4f862 core-backport.aar
for input in base core-backport; do
    unzip -p "$input.aar" classes.jar > "$input.jar"
    javap -p -c -classpath "$input.jar" androidx.core.hardware.fingerprint.FingerprintManagerCompat > "$input.txt"
done
diff -u --label 'Core 1.19.1 originale' --label 'Core 1.19.1 con backport da 1.20.0' \
    base.txt core-backport.txt > fingerprintmanager-bytecode.diff || test "$?" -eq 1
check_hash 5704dade3d8a734c679e4daeb3049020e4bdc60207b0309bb7973462037b1e82 fingerprintmanager-bytecode.diff
echo 'AAR and bytecode diff reproduced. No APK built or installed.'
