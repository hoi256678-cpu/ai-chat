// [직접 작성] 요청 제한 판정 (isAllowed 본문) — 설계: docs/superpowers/specs/2026-11-25-api-auth-rate-limit-design.md 3장
// 이동 창(sliding window log): 최근 1분·24시간 안의 요청 시각 개수로 이번 요청을 허용할지 정한다.

export type Limits = { perMinute: number; perDay: number };
export type Decision = { allowed: true } | { allowed: false; retryAfterSec: number };

export const MINUTE_MS = 60_000;
export const DAY_MS = 86_400_000;

function waitMs(timestamps: readonly number[], now: number, windowMs: number, limit: number): number {
  const inWindow = timestamps.filter((t) => (now - t) < (windowMs));

  inWindow.sort((a, b) => a - b);
  if(inWindow.length < limit)  
    return 0;

  const t = inWindow[inWindow.length - limit];

  return (windowMs - (now - t));
}

export function isAllowed(timestamps: readonly number[], now: number, limits: Limits): Decision {
  const min = waitMs(timestamps, now, MINUTE_MS, limits.perMinute);
  const day = waitMs(timestamps, now, DAY_MS, limits.perDay);
  const wait = Math.max(min, day);

  if(wait === 0) 
    return {allowed: true};

  return {allowed: false, retryAfterSec: Math.max(1, Math.ceil(wait / 1000))};
}
