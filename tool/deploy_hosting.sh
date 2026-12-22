#!/bin/bash
# Firebase Hosting 배포 (소개 사이트 원본 public/, romrom.suhsaechan.kr 은 tool/site-proxy 가 중계)
set -e
firebase deploy --only hosting
echo "✅ Firebase Hosting 배포 완료"
