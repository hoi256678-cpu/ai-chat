// [직접 작성] 요청 제한 판정 (isAllowed 본문) — 설계: docs/superpowers/specs/2026-11-25-api-auth-rate-limit-design.md 3장
// 이동 창(sliding window log): 최근 1분·24시간 안의 요청 시각 개수로 이번 요청을 허용할지 정한다.

export type Limits = { perMinute: number; perDay: number };
export type Decision = { allowed: true } | { allowed: false; retryAfterSec: number };

export const MINUTE_MS = 60_000;
export const DAY_MS = 86_400_000;

export function isAllowed(timestamps: readonly number[], now: number, limits: Limits): Decision {
  throw new Error("아직 작성 전 (사용자 직접 작성)");
}
