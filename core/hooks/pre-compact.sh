#!/usr/bin/env bash
# core/hooks/pre-compact.sh — PreCompact (Claude Code). stdout이 compaction 요약의 지시가 된다.
# 기본 요약도 사용자 요청과 핵심 코드는 남기고, 작업 문서 경로는 SessionStart(compact)가 다시 넣는다. 대화에만 있어 잃기 쉬운 것만 적는다.
echo "사용자가 교정한 내용과 금지 사항, 아직 해결하지 못한 에러는 요약에 원문 그대로 들어간다."
