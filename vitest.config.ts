// 테스트에서도 tsconfig의 "@/*" 경로를 쓰게 한다(lib/events.ts 등이 "@/lib/supabase/client"를 불러옴).
import { fileURLToPath } from "node:url";
import { defineConfig } from "vitest/config";

export default defineConfig({
  resolve: {
    alias: { "@": fileURLToPath(new URL("./", import.meta.url)) },
  },
});
