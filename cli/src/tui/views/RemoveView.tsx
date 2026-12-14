import { Box, Text, useInput } from "ink";
import Spinner from "ink-spinner";
import { useEffect, useState } from "react";

import { detectNativePluginHosts } from "../../core/harnesses";
import { scanInstalledSkills } from "../../core/lockfile";
import { createNativeHosts, getPluginStatusReports } from "../../core/plugin-installer";
import { removeSkills } from "../../core/skill-installer";
import type { MarketplaceCatalog, NativePluginHostId, SkillOperationResult } from "../../core/types";
import { FooterBar } from "../components/FooterBar";
import { Header } from "../components/Header";
import { MultiSelectList, type MultiSelectItem } from "../components/MultiSelectList";
import { ResultsView } from "../components/ResultsView";
import { colors, symbols } from "../theme";

interface RemoveViewProps {
  catalog: MarketplaceCatalog;
  onExit: () => void;
  onHome?: () => void;
}

export function RemoveView({ catalog, onExit, onHome }: RemoveViewProps) {
  const [phase, setPhase] = useState<"scanning" | "select" | "running" | "done">("scanning");
  const [items, setItems] = useState<MultiSelectItem<string>[]>([]);
  const [skillResults, setSkillResults] = useState<SkillOperationResult[]>([]);
  const [logs, setLogs] = useState<string[]>([]);

  useEffect(() => {
    const timer = setTimeout(() => {
      const known = new Set(Object.keys(catalog.skills));
      const globalSkills = scanInstalledSkills(known, true);
      const localSkills = scanInstalledSkills(known, false);
      const nativeHosts = detectNativePluginHosts();
      const pluginReports = getPluginStatusReports(catalog, nativeHosts);

      const out: MultiSelectItem<string>[] = [];

      for (const report of pluginReports) {
        for (const p of report.installed) {
          out.push({
            label: `[plugin] ${p.name} (${report.host})`,
            value: `plugin:${report.host}:${p.name}`,
            badge: `v${p.installedVersion}`,
            badgeColor: colors.accent,
          });
        }
      }

      for (const entry of Object.values(globalSkills)) {
        out.push({
          label: `[skill] ${entry.name} (global)`,
          value: `skill:global:${entry.name}`,
          badge: entry.agents.join(", "),
          badgeColor: colors.primary,
        });
      }

      for (const entry of Object.values(localSkills)) {
        out.push({
          label: `[skill] ${entry.name} (local)`,
          value: `skill:local:${entry.name}`,
          badge: entry.agents.join(", "),
          badgeColor: colors.warning,
        });
      }

      setItems(out);
      setPhase("select");
    }, 10);

    return () => clearTimeout(timer);
  }, [catalog]);

  useInput((input, key) => {
    if (phase === "select" && items.length === 0) {
      if (key.escape || key.return || input === "q") onExit();
      if (input === "h" && onHome) onHome();
    }
  });

  if (phase === "scanning") {
    return (
      <Box flexDirection="column">
        <Header catalog={catalog} subtitle="Remove installed" />
        <Text color={colors.primary}>
          <Spinner type="dots" /> Scanning installed plugins and skills across harnesses...
        </Text>
      </Box>
    );
  }

  if (phase === "running") {
    return (
      <Box flexDirection="column">
        <Header catalog={catalog} subtitle="Removing..." />
        <Text color={colors.primary}>
          <Spinner type="dots" /> Removing selected plugins and skills...
        </Text>
      </Box>
    );
  }

  if (phase === "done") {
    return (
      <ResultsView
        catalog={catalog}
        title="Removal Complete"
        skillResults={skillResults}
        logs={logs}
        onDone={onExit}
        onHome={onHome}
      />
    );
  }

  if (items.length === 0) {
    return (
      <Box flexDirection="column">
        <Header catalog={catalog} subtitle="Remove installed" />
        <Text color={colors.warning}>Nothing installed to remove.</Text>
        <FooterBar
          hints={[
            ...(onHome ? [{ key: "h", label: "main menu", color: colors.primary }] : []),
            { key: "enter / esc", label: "exit" },
          ]}
        />
      </Box>
    );
  }

  const handleRemove = (selectedIds: string[]) => {
    setPhase("running");
    setTimeout(() => {
      const collectedLogs: string[] = [];
      const collectedResults: SkillOperationResult[] = [];
      const nativeHosts = createNativeHosts(catalog);

      const byHost = new Map<NativePluginHostId, string[]>();
      const globalNames: string[] = [];
      const localNames: string[] = [];

      for (const id of selectedIds) {
        const [kind, scopeOrHost, name] = id.split(":");
        if (kind === "plugin") {
          const list = byHost.get(scopeOrHost as NativePluginHostId) || [];
          list.push(name);
          byHost.set(scopeOrHost as NativePluginHostId, list);
        } else if (kind === "skill") {
          if (scopeOrHost === "global") globalNames.push(name);
          else localNames.push(name);
        }
      }

      for (const [host, names] of byHost.entries()) {
        nativeHosts[host].remove(names);
        for (const n of names) collectedLogs.push(`${host}: removed plugin ${n}`);
      }

      if (globalNames.length > 0) {
        collectedResults.push(...removeSkills(catalog, globalNames, { global: true, force: true }));
      }
      if (localNames.length > 0) {
        collectedResults.push(...removeSkills(catalog, localNames, { global: false, force: true }));
      }

      setLogs(collectedLogs);
      setSkillResults(collectedResults);
      setPhase("done");
    }, 10);
  };

  return (
    <Box flexDirection="column">
      <Header catalog={catalog} subtitle="Remove installed" />
      <Box marginBottom={1}>
        <Text bold color={colors.error}>
          {symbols.diamond} Select installed plugins or skills to remove:
        </Text>
      </Box>
      <MultiSelectList items={items} onSubmit={handleRemove} onCancel={onHome || onExit} />
    </Box>
  );
}
