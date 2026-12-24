"""빌드용 .env 정리: 허용 키만 남김, 앱 코드가 꼭 읽는 키가 없으면 빌드 실패.

값과 제외한 키 이름은 출력하지 않음. 사용: python3 filter_app_env.py .env [lib 폴더]
"""
import pathlib
import re
import sys

# 빌드에 쓰는 값 (식별자·빌드 플래그)
ALLOWED_KEYS = {
    "ANDROID_SHA256_FINGERPRINT", "FIREBASE_ANDROID_APP_ID", "FIREBASE_IOS_APP_ID",
    "GAD_APPLICATION_IDENTIFIER", "GOOGLE_SERVER_CLIENT_ID", "KAKAO_NATIVE_APP_KEY", "NMF_CLIENT_ID",
    "NATIVE_ADMOB_UNIT_ID_ANDROID", "NATIVE_ADMOB_UNIT_ID_IOS",
    "NATIVE_LIST_ADMOB_UNIT_ID_ANDROID", "NATIVE_LIST_ADMOB_UNIT_ID_IOS",
    "REWARDED_ADMOB_UNIT_ID_ANDROID", "REWARDED_ADMOB_UNIT_ID_IOS",
    "TEST_BUILD", "LOGIN_DEBUG_ENABLE",
}

KEY_LINE = re.compile(r"^\s*(?:export\s+)?([A-Z][A-Z0-9_]*)\s*=(.*)$")
# 대체값(fallback) 없는 dotenv.get('KEY') = 꼭 필요한 키
REQUIRED_KEY_CALL = re.compile(r"""dotenv\.get\(\s*['"]([A-Z0-9_]+)['"]\s*\)""")


def is_value_open(value):
    """값이 다음 줄로 이어지는지 (닫히지 않은 따옴표, END 없는 PEM)."""
    value = value.strip()
    if value[:1] in ("'", '"'):
        return len(value) == 1 or not value.endswith(value[0])
    return "-----BEGIN" in value and "-----END" not in value and "\\n" not in value


def filter_env(lines):
    """줄 목록 > (남길 줄, 남긴 키, 제외한 키 개수)."""
    kept, kept_keys, removed_count = [], set(), 0
    index = 0
    while index < len(lines):
        match = KEY_LINE.match(lines[index])
        index += 1
        if not match:
            continue  # 주석·빈 줄은 버림
        key, value = match.groups()
        block = [lines[index - 1]]
        if is_value_open(value):
            quote = value.strip()[:1] if value.strip()[:1] in ("'", '"') else None
            while index < len(lines):
                block.append(lines[index])
                index += 1
                if (quote and block[-1].rstrip().endswith(quote)) or (not quote and "-----END" in block[-1]):
                    break
        if key in ALLOWED_KEYS:
            kept.extend(block)
            if value.strip().strip("'\""):
                kept_keys.add(key)
        else:
            removed_count += 1
    return kept, kept_keys, removed_count


def required_keys(source_folder):
    """앱 코드가 대체값 없이 읽는 키 이름."""
    found = set()
    for dart_file in pathlib.Path(source_folder).rglob("*.dart"):
        found.update(REQUIRED_KEY_CALL.findall(dart_file.read_text(encoding="utf-8")))
    return found


def main(env_path, source_folder="lib"):
    with open(env_path, encoding="utf-8") as env_file:
        kept, kept_keys, removed_count = filter_env(env_file.read().splitlines())
    missing = sorted(required_keys(source_folder) - kept_keys)
    if missing:
        print(f"::error::.env 에 필요한 키 없음(또는 허용 목록 밖): {', '.join(missing)}")
        return 1
    with open(env_path, "w", encoding="utf-8") as env_file:
        env_file.write("\n".join(kept) + "\n")
    print(f".env 정리: 남긴 키 {len(kept_keys)}개, 제외 {removed_count}개")
    return 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))
