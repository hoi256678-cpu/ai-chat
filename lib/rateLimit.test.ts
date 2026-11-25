import { describe, expect, it } from "vitest";
import { isAllowed } from "./rateLimit";

const NOW = 1_800_000_000_000;
const s = (sec: number) => NOW - sec * 1000; // sec초 전
const h = (hour: number) => NOW - hour * 3_600_000; // hour시간 전
const chat = { perMinute: 6, perDay: 100 };

describe("isAllowed: 이동 창으로 요청 제한 판정", () => {
  it("기록이 없으면 허용", () => {
    expect(isAllowed([], NOW, chat)).toEqual({ allowed: true });
  });

  it("1분 안 기록이 한도보다 적으면 허용 (5개, 한도 6)", () => {
    expect(isAllowed([s(50), s(40), s(30), s(20), s(10)], NOW, chat)).toEqual({ allowed: true });
  });

  it("1분 안 기록이 한도와 같으면 거절, 가장 오래된 기록이 나가는 30초 뒤", () => {
    const ts = [s(30), s(25), s(20), s(15), s(10), s(5)];
    expect(isAllowed(ts, NOW, chat)).toEqual({ allowed: false, retryAfterSec: 30 });
  });

  it("정확히 60초 전 기록은 1분 한도에서 빠진다", () => {
    const ts = [s(60), s(25), s(20), s(15), s(10)];
    expect(isAllowed([...ts, s(5)], NOW, chat)).toEqual({ allowed: true });
  });

  it("59.999초 전 기록은 센다, 남은 시간은 올림해서 최소 1초", () => {
    const ts = [NOW - 59_999, s(25), s(20), s(15), s(10), s(5)];
    expect(isAllowed(ts, NOW, chat)).toEqual({ allowed: false, retryAfterSec: 1 });
  });

  it("남은 시간은 초 단위로 올림 (29.5초 → 30초)", () => {
    expect(isAllowed([NOW - 30_500], NOW, { perMinute: 1, perDay: 100 })).toEqual({
      allowed: false,
      retryAfterSec: 30,
    });
  });

  it("동시 요청으로 한도보다 많으면, 한도 아래로 내려가는 시점까지 (7개, 한도 6 → 두 번째 기록)", () => {
    const ts = [s(50), s(40), s(30), s(20), s(10), s(5), s(1)];
    expect(isAllowed(ts, NOW, chat)).toEqual({ allowed: false, retryAfterSec: 20 });
  });

  it("하루 한도: 24시간 안 기록이 한도와 같으면 거절, 가장 오래된 기록이 나가는 21시간 뒤", () => {
    const ts = [h(3), h(2), h(1)];
    expect(isAllowed(ts, NOW, { perMinute: 6, perDay: 3 })).toEqual({
      allowed: false,
      retryAfterSec: 21 * 3600,
    });
  });

  it("정확히 24시간 전 기록은 하루 한도에서 빠진다", () => {
    const ts = [NOW - 86_400_000, h(2), h(1)];
    expect(isAllowed(ts, NOW, { perMinute: 6, perDay: 3 })).toEqual({ allowed: true });
  });

  it("두 창이 모두 걸리면 더 긴 쪽 (1분 30초 vs 하루 1시간 → 3600초)", () => {
    const ts = [h(23), s(30), s(10)];
    expect(isAllowed(ts, NOW, { perMinute: 2, perDay: 3 })).toEqual({
      allowed: false,
      retryAfterSec: 3600,
    });
  });

  it("입력 순서가 섞여 있어도 같은 결과", () => {
    const ts = [s(10), s(30), s(5), s(20), s(25), s(15)];
    expect(isAllowed(ts, NOW, chat)).toEqual({ allowed: false, retryAfterSec: 30 });
  });

  it("입력 배열을 바꾸지 않는다", () => {
    const ts = [s(10), s(30), s(5)];
    const copy = [...ts];
    isAllowed(ts, NOW, chat);
    expect(ts).toEqual(copy);
  });
});
