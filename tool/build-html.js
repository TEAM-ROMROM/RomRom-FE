#!/usr/bin/env node
/**
 * build-html.js
 * public/_sections/ 의 섹션 파일들을 조립해 public/index.html, public/account-deletion/index.html 을 생성합니다.
 *
 * 실행: node tool/build-html.js
 */

const fs = require("fs");
const path = require("path");

const SECTIONS_DIR = path.resolve(__dirname, "../public/_sections");
const OUTPUT = path.resolve(__dirname, "../public/index.html");
const ACCOUNT_DELETION_OUTPUT = path.resolve(__dirname, "../public/account-deletion/index.html");

/** 섹션 파일을 UTF-8 로 읽어 반환 */
function read(file) {
  return fs.readFileSync(path.join(SECTIONS_DIR, file), "utf-8");
}

/** 조립 순서 — 변경 시 index.html 렌더링 순서가 바뀝니다 */
const BODY_SECTIONS = [
  "nav.html",
  "section-hero.html",
  "section-feature-01.html",
  "section-feature-02.html",
  "section-feature-03.html",
  "section-cta.html",
  "support.html",
  "footer.html",
  "modal-download.html",
  "scripts.html",
];

const head = read("head.html");

const GENERATED_COMMENT =
  `<!-- ⚠️  이 파일은 자동 생성됩니다. 직접 수정하지 마세요.\n` +
  `     섹션 수정 → public/_sections/*.html 편집\n` +
  `     반영      → node tool/build-html.js\n` +
  `-->\n`;

/** head + 본문 섹션 > 완성된 HTML 문서 */
function assemblePage(headHtml, bodySectionFiles, bodyTransform = (bodyHtml) => bodyHtml) {
  const body = bodyTransform(bodySectionFiles.map(read).join("\n"));
  return (
    `<!doctype html>\n` +
    GENERATED_COMMENT +
    `<html lang="ko">\n` +
    `  <head>\n` +
    headHtml +
    `  </head>\n` +
    `  <body class="font-sans">\n` +
    body +
    `  </body>\n` +
    `</html>\n`
  );
}

/** 파일 쓰기 (폴더 없으면 생성) */
function writeOutput(outputPath, html) {
  fs.mkdirSync(path.dirname(outputPath), { recursive: true });
  fs.writeFileSync(outputPath, html, "utf-8");
}

// 메인 랜딩
writeOutput(OUTPUT, assemblePage(head, BODY_SECTIONS));
console.log("✅ public/index.html 생성 완료");

// 계정·데이터 삭제 안내 (/account-deletion/) — Play 데이터 보안 선언의 삭제 URL
const ACCOUNT_DELETION_TITLE = "계정 및 데이터 삭제 안내 - 롬롬(romrom)";
const ACCOUNT_DELETION_DESCRIPTION = "롬롬 계정과 데이터를 삭제하는 방법과 삭제되는 데이터를 안내합니다.";
const accountDeletionHead = head
  .replace(/<title>[^<]*<\/title>/, `<title>${ACCOUNT_DELETION_TITLE}</title>`)
  .replace(/(<meta\s+name="description"\s+content=")[^"]*(")/, `$1${ACCOUNT_DELETION_DESCRIPTION}$2`)
  .replace(/(<meta property="og:title" content=")[^"]*(")/, `$1${ACCOUNT_DELETION_TITLE}$2`)
  .replace(/(<meta\s+property="og:description"\s+content=")[^"]*(")/, `$1${ACCOUNT_DELETION_DESCRIPTION}$2`)
  .replace(
    /(<meta property="og:url" content=")[^"]*(")/,
    `$1https://romrom-c4008.web.app/account-deletion/$2`,
  );
// 하위 경로라 홈 앵커(#, #support)를 루트 기준으로 바꿈
const toRootRelativeAnchors = (bodyHtml) =>
  bodyHtml.replace(/href="#support"/g, 'href="/#support"').replace(/<a href="#">/g, '<a href="/">');
writeOutput(
  ACCOUNT_DELETION_OUTPUT,
  assemblePage(
    accountDeletionHead,
    ["nav.html", "section-account-deletion.html", "footer.html", "modal-download.html", "scripts.html"],
    toRootRelativeAnchors,
  ),
);
console.log("✅ public/account-deletion/index.html 생성 완료");
