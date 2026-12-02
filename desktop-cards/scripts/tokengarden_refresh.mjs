#!/usr/bin/env node
import { copyFile, mkdir, writeFile, readFile } from "node:fs/promises";
import { spawn } from "node:child_process";

let config = {};
try { config = JSON.parse(await readFile(new URL("../config.json", import.meta.url), "utf8")); } catch {}
const tokenConfig = config.tokenGarden || {};
const root = process.env.TOKEN_GARDEN_ROOT || tokenConfig.root || "/home/yee/elysium/TokenGarden";
const envFile = process.env.TOKEN_GARDEN_ENV || tokenConfig.envFile || `${root}/collector/.env.local`;
// 下面拉取远端要用 TOKEN_GARDEN_URL，它只写在 envFile 里，--env-file 只传给了子进程，这里自己也要加载
try { process.loadEnvFile(envFile); } catch {}
const node = process.env.TOKEN_GARDEN_NODE || tokenConfig.node || "node";
const db = "/tmp/tokengarden-token_stats.db";
const cache = process.env.TOKEN_GARDEN_CACHE || tokenConfig.cache || "/home/yee/.cache/tokengarden/remote-stats.json";

function run(label, script, extra = []) {
  return new Promise((resolve) => {
    const child = spawn(node, [`--env-file=${envFile}`, `${root}/collector/${script}`, ...extra], {
      cwd: root,
      env: process.env,
    });
    let output = "";
    let settled = false;
    let timer;
    const finish = (result) => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      resolve(result);
    };
    child.stdout.on("data", (chunk) => (output += chunk));
    child.stderr.on("data", (chunk) => (output += chunk));
    child.on("close", (code) => finish({ label, ok: code === 0, output: output.trim() }));
    child.on("error", (error) => finish({ label, ok: false, output: error.message }));
    timer = setTimeout(() => {
      child.kill("SIGTERM");
      finish({ label, ok: false, output: "执行超时" });
    }, 15000);
  });
}

const results = [];
results.push(await run("CCS", "ccs-upload.mjs"));
const dsh = await run("DSH", "dsh-upload.mjs");
if (!dsh.ok && dsh.output.includes("ENOENT")) {
  dsh.ok = true;
  dsh.skipped = true;
}
results.push(dsh);
try {
  await copyFile(process.env.TOKEN_GARDEN_DB || tokenConfig.database || "/home/yee/.antigravity_tools/token_stats.db", db);
} catch (error) {
  results.push({ label: "Antigravity 数据库", ok: false, output: error.message });
}
results.push(await run("Antigravity", "antigravity-upload.mjs", ["--device", "antigravity", "--db", db]));

let remote = false;
try {
  const url = process.env.TOKEN_GARDEN_URL;
  if (!url) throw new Error("TOKEN_GARDEN_URL 未配置");
  const response = await fetch(url.replace(/\/$/, "") + "/api/stats", {
    signal: AbortSignal.timeout(15000),
  });
  if (!response.ok) throw new Error(`远端统计 HTTP ${response.status}`);
  const data = await response.json();
  await mkdir("/home/yee/.cache/tokengarden", { recursive: true, mode: 0o700 });
  await writeFile(cache, JSON.stringify({ ...data, pulledAt: new Date().toISOString() }), { mode: 0o600 });
  remote = true;
} catch (error) {
  results.push({ label: "拉取远端", ok: false, output: error.message });
}

const failed = results.filter((result) => !result.ok);
const skipped = results.filter((result) => result.skipped).map(({ label }) => label);
console.log(JSON.stringify({ ok: failed.length === 0 && remote, remote, skipped, failed: failed.map(({ label, output }) => ({ label, output })) }));
