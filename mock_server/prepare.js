// 앱이 쓴 신청은 db.local.json에만 남긴다 → 원본 db.json이 시연할 때마다 바뀌지 않는다.
// npm start  : db.local.json이 없을 때만 원본을 복사 (서버를 껐다 켜도 신청이 남는다)
// npm run reset : 원본으로 되돌린다
const fs = require('fs');
const path = require('path');
const from = path.join(__dirname, 'db.json');
const to = path.join(__dirname, 'db.local.json');
if (process.argv.includes('--reset') || !fs.existsSync(to)) {
  fs.copyFileSync(from, to);
  console.log('db.local.json을 db.json으로 새로 만들었습니다.');
}
