"""앱에 들어가는 .env 검사: 허용 키만 남김 > 정리 대상 키는 제거(경고), 목록 밖 키는 빌드 실패.

값은 출력하지 않고 키 이름만 알림. 사용: python3 filter_app_env.py .env
"""
import re
import sys

# 앱에 넣어도 되는 값 (공개 식별자·빌드 플래그)
ALLOWED_KEYS = {
    "ANDROID_SHA256_FINGERPRINT", "FIREBASE_ANDROID_APP_ID", "FIREBASE_IOS_APP_ID",
    "GAD_APPLICATION_IDENTIFIER", "GOOGLE_SERVER_CLIENT_ID", "KAKAO_NATIVE_APP_KEY", "NMF_CLIENT_ID",
    "NATIVE_ADMOB_UNIT_ID_ANDROID", "NATIVE_ADMOB_UNIT_ID_IOS",
    "NATIVE_LIST_ADMOB_UNIT_ID_ANDROID", "NATIVE_LIST_ADMOB_UNIT_ID_IOS",
    "REWARDED_ADMOB_UNIT_ID_ANDROID", "REWARDED_ADMOB_UNIT_ID_IOS",
    "TEST_BUILD", "LOGIN_DEBUG_ENABLE",
}

# 더 쓰지 않는 값: Secret 에 남아 있어도 앱에는 넣지 않음
RETIRED_KEYS = {
    "APPLE_TEAM_ID", "APPLE_CLIENT_ID", "APPLE_KEY_ID", "APPLE_PRIVATE_KEY", "NMF_CLIENT_SECRET",
    "FIREBASE_TOKEN", "SECURED_API_SECRET_KEY",
    "TEST_KAKAO_EMAIL", "TEST_KAKAO_PASSWORD", "TEST_GOOGLE_EMAIL", "TEST_GOOGLE_PASSWORD",
}

KEY_LINE = re.compile(r"^\s*(?:export\s+)?([A-Z][A-Z0-9_]*)\s*=(.*)$")


def is_value_open(value):
    """값이 다음 줄로 이어지는지 (닫히지 않은 따옴표, END 없는 PEM)."""
    value = value.strip()
    if value[:1] in ("'", '"'):
        return len(value) == 1 or not value.endswith(value[0])
    return "-----BEGIN" in value and "-----END" not in value and "\\n" not in value


def filter_env(lines):
    """줄 목록 > (남길 줄, 제거한 키, 목록 밖 키)."""
    kept, removed, unknown = [], [], []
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
        elif key in RETIRED_KEYS:
            removed.append(key)
        else:
            unknown.append(key)
    return kept, removed, unknown


def main(path):
    with open(path, encoding="utf-8") as env_file:
        kept, removed, unknown = filter_env(env_file.read().splitlines())
    if unknown:
        print(f"::error::.env 허용 목록 밖 키: {', '.join(sorted(unknown))}")
        return 1
    if not kept:
        print("::error::.env 에 남은 키 없음")
        return 1
    with open(path, "w", encoding="utf-8") as env_file:
        env_file.write("\n".join(kept) + "\n")
    if removed:
        print(f"::warning::.env 에서 제외한 키: {', '.join(sorted(removed))}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
