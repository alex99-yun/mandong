// 사용: MANDONG_PW=... node decrypt.js <빌드된 html> <출력 원본 html>
// build.js 의 반대: 암호화된 스크립트를 풀고 잠금 화면을 떼어 원본 html 을 되살린다.
const fs = require("fs"), { webcrypto: wc } = require("crypto");
const [src, out] = process.argv.slice(2);
const pw = (process.env.MANDONG_PW || "").trim().toLowerCase();
if (!pw) throw new Error("no password");
let html = fs.readFileSync(src, "utf8");
const g = k => Buffer.from(html.match(new RegExp(k + ':"([^"]+)"'))[1], "base64");
const it = Number(html.match(/it:(\d+)/)[1]);
(async () => {
  const m = await wc.subtle.importKey("raw", new TextEncoder().encode(pw), "PBKDF2", false, ["deriveBits"]);
  const raw = await wc.subtle.deriveBits({ name: "PBKDF2", salt: g("salt"), iterations: it, hash: "SHA-256" }, m, 256);
  const key = await wc.subtle.importKey("raw", raw, "AES-GCM", false, ["decrypt"]);
  let code;
  try { code = new TextDecoder().decode(await wc.subtle.decrypt({ name: "AES-GCM", iv: g("iv") }, key, g("ct"))); }
  catch (e) { console.error("비밀번호가 맞지 않습니다."); process.exit(1); }
  const a = html.indexOf("<script>"), b = html.lastIndexOf("</script>");
  html = html.slice(0, a) + "<script>" + code + html.slice(b);
  // 잠금 화면과 noscript 안내를 떼고 앱 래퍼를 원래대로 돌린다.
  html = html.replace(/<div class="wrap" id="lock" hidden>[\s\S]*?<\/div>\r?\n<noscript>[\s\S]*?<\/noscript>\r?\n/, "");
  html = html.replace('<div class="wrap" id="app" hidden>', '<div class="wrap">');
  fs.writeFileSync(out, html);
  console.log("decrypted ->", out, html.length, "bytes");
})();
