import { describe, expect, it } from "vitest";
import { requireUser, type AuthClient } from "./requireUser";

const client = (getUser: AuthClient["auth"]["getUser"]): AuthClient => ({ auth: { getUser } });

describe("requireUser: 로그인 사용자 확인", () => {
  it("사용자가 있으면 통과하고 사용자 id를 돌려준다", async () => {
    const result = await requireUser(client(async () => ({ data: { user: { id: "u1" } }, error: null })));
    expect(result).toEqual({ ok: true, userId: "u1" });
  });

  it("사용자가 없으면 거절", async () => {
    const result = await requireUser(client(async () => ({ data: { user: null }, error: null })));
    expect(result).toEqual({ ok: false });
  });

  it("오류가 함께 오면 사용자가 있어도 거절", async () => {
    const result = await requireUser(
      client(async () => ({ data: { user: { id: "u1" } }, error: { message: "invalid jwt" } }))
    );
    expect(result).toEqual({ ok: false });
  });

  it("확인 중 예외가 나면(Supabase 장애 등) 거절", async () => {
    const result = await requireUser(
      client(async () => {
        throw new Error("fetch failed");
      })
    );
    expect(result).toEqual({ ok: false });
  });
});
