#!/usr/bin/env bash
# 실행 위치: run-skill-eval.sh가 만든 임시 git 저장소(main 브랜치, 첫 커밋 있음)
set -euo pipefail
: > .sstack && git add .sstack && git commit -qm "sstack 적용(--project)"   # 작업 문서 폴더가 repo 루트인 repo
mkdir -p src/search
cat > src/search/items.js <<'EOF'
export const items = Array.from({ length: 500 }, (_, i) => ({ id: i + 1, title: `상품 ${i + 1}` }));
EOF
cat > src/search/search.js <<'EOF'
import { items } from './items.js';
export function search(q) { return items.filter((item) => item.title.includes(q)); }
EOF
cat > src/server.js <<'EOF'
import { createServer } from 'node:http';
import { search } from './search/search.js';
// GET /search?q=<검색어> → 검색 결과 전체를 JSON 배열로 돌려준다
export const server = createServer((req, res) => {
  const url = new URL(req.url, 'http://localhost');
  if (url.pathname !== '/search') return res.writeHead(404).end();
  res.setHeader('content-type', 'application/json').end(JSON.stringify(search(url.searchParams.get('q') ?? '')));
});
EOF
echo '{ "name": "demo", "private": true, "type": "module" }' > package.json
git add . && git commit -qm "검색"
git checkout -qb worktree-search-paging
