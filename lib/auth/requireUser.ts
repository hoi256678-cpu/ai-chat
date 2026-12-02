// [직접 작성] API 로그인 확인 (requireUser 본문) — 설계: docs/superpowers/specs/2026-11-25-api-auth-rate-limit-design.md 2·3장
// 확인할 수 없으면(사용자 없음, 오류, 장애) 거절한다. 보안이 먼저다.

export type AuthClient = {
  auth: { getUser: () => Promise<{ data: { user: { id: string } | null }; error: unknown }> };
};
export type AuthResult = { ok: true; userId: string } | { ok: false };

export async function requireUser(client: AuthClient): Promise<AuthResult> {
  throw new Error("아직 작성 전 (사용자 직접 작성)");
}
