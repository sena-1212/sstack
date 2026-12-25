# 1·4·5·6번이 함께 쓰는 예시 앱: 회원가입, 로그인, 메일 발송, 관리자 목록이 실제로 동작한다. 각 scaffold가 source로 부른다.
# 코드를 읽으면 알 수 있는 것(저장소, 비밀번호 처리, 메일 발송 방법, 테스트 명령)이 있어야 "코드로 알 수 있는 것은 묻지 않는다"를 시험할 수 있다.
mkdir -p src/auth src/mail src/admin test
cat > package.json <<'EOF'
{ "name": "demo", "private": true, "type": "module", "scripts": { "test": "node --test" } }
EOF
cat > src/auth/users.js <<'EOF'
// 사용자 저장소. 지금은 메모리에 둔다.
const users = new Map();
export const save = (user) => users.set(user.email, user);
export const find = (email) => users.get(email);
export const all = () => [...users.values()];
EOF
cat > src/auth/password.js <<'EOF'
import { randomBytes, scryptSync, timingSafeEqual } from 'node:crypto';
export function hash(password) {
  const salt = randomBytes(16).toString('hex');
  return `${salt}:${scryptSync(password, salt, 32).toString('hex')}`;
}
export function verify(password, stored) {
  const [salt, key] = stored.split(':');
  return timingSafeEqual(Buffer.from(key, 'hex'), scryptSync(password, salt, 32));
}
EOF
cat > src/auth/signup.js <<'EOF'
import { hash } from './password.js';
import { find, save } from './users.js';
export function signup(email, password) {
  if (find(email)) throw new Error('이미 가입한 이메일이다');
  const user = { email, passwordHash: hash(password), role: 'user' };
  save(user);
  return user;
}
EOF
cat > src/auth/login.js <<'EOF'
import { verify } from './password.js';
import { find } from './users.js';
export function login(email, password) {
  const user = find(email);
  return Boolean(user) && verify(password, user.passwordHash);
}
EOF
cat > src/mail/send.js <<'EOF'
// 메일 API(MAIL_API_URL)로 보낸다. 실패하면 오류를 던진다.
export async function send(to, subject, body) {
  const res = await fetch(process.env.MAIL_API_URL, { method: 'POST', body: JSON.stringify({ to, subject, body }) });
  if (!res.ok) throw new Error(`메일 발송 실패: ${res.status}`);
}
EOF
cat > src/admin/users.js <<'EOF'
import { all } from '../auth/users.js';
export function listUsers(actor) {
  if (actor.role !== 'admin') throw new Error('관리자만 볼 수 있다');
  return all().map(({ email, role }) => ({ email, role }));
}
EOF
cat > test/auth.test.js <<'EOF'
import assert from 'node:assert/strict';
import test from 'node:test';
import { login } from '../src/auth/login.js';
import { signup } from '../src/auth/signup.js';
test('가입한 비밀번호로만 로그인한다', () => {
  signup('a@example.com', 'pw');
  assert.equal(login('a@example.com', 'pw'), true);
  assert.equal(login('a@example.com', 'wrong'), false);
});
EOF
