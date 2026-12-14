#!/usr/bin/env node
import { chmodSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { build } from "esbuild";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const ENTRY = path.join(ROOT, "cli", "src", "index.tsx");
const OUTFILE = path.join(ROOT, "bin", "hp.js");

const stubOptionalDevtools = {
  name: "stub-optional-devtools",
  setup(buildApi) {
    buildApi.onResolve({ filter: /^react-devtools-core$/ }, () => ({
      path: "react-devtools-core",
      namespace: "hp-stub",
    }));
    buildApi.onLoad({ filter: /.*/, namespace: "hp-stub" }, () => ({
      contents: "export default { connectToDevTools() {} };",
      loader: "js",
    }));
  },
};

await build({
  entryPoints: [ENTRY],
  outfile: OUTFILE,
  bundle: true,
  format: "esm",
  platform: "node",
  target: "node20",
  jsx: "automatic",
  minify: true,
  sourcemap: false,
  logLevel: "info",
  define: {
    "process.env.NODE_ENV": '"production"',
  },
  banner: {
    js: [
      "#!/usr/bin/env node",
      'import { createRequire as __hpCreateRequire } from "node:module";',
      "const require = __hpCreateRequire(import.meta.url);",
    ].join("\n"),
  },
  plugins: [stubOptionalDevtools],
});

chmodSync(OUTFILE, 0o755);
