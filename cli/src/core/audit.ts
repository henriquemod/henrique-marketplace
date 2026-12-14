import fs from "node:fs";
import path from "node:path";

import { getAuditLogPath } from "./paths";
import type { AuditEntry } from "./types";

export function appendAudit(marketplaceName: string, entry: Omit<AuditEntry, "timestamp">): void {
  const logPath = getAuditLogPath(marketplaceName);
  const record: AuditEntry = {
    timestamp: new Date().toISOString(),
    ...entry,
  };
  try {
    fs.mkdirSync(path.dirname(logPath), { recursive: true });
    fs.appendFileSync(logPath, `${JSON.stringify(record)}\n`, "utf8");
  } catch {
    // Never fail an install/remove because of audit log write issues.
  }
}

export function readAuditLog(marketplaceName: string, limit = 20): AuditEntry[] {
  const logPath = getAuditLogPath(marketplaceName);
  try {
    const raw = fs.readFileSync(logPath, "utf8");
    const lines = raw.trim().split(/\r?\n/).filter(Boolean);
    const slice = lines.slice(-limit).reverse();
    const out: AuditEntry[] = [];
    for (const line of slice) {
      try {
        out.push(JSON.parse(line) as AuditEntry);
      } catch {}
    }
    return out;
  } catch {
    return [];
  }
}
