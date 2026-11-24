/// <reference types="vitest/config" />
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

export default defineConfig({
  plugins: [react()],
  server: { port: 5173 },
  // @dutylink/shared is built as CommonJS (it is also used by Node-side tooling), so Vite must
  // pre-bundle it into ESM for the browser, in dev and in production builds.
  optimizeDeps: { include: ['@dutylink/shared'] },
  build: { commonjsOptions: { include: [/packages.shared/, /node_modules/] } },
  test: {
    environment: 'jsdom',
    setupFiles: ['./src/test-setup.ts'],
    globals: true,
  },
});
