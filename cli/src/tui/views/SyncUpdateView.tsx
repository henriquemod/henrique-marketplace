import { Box, Text, useInput } from "ink";
import Spinner from "ink-spinner";
import { useEffect, useState } from "react";

import { pullManagedClone } from "../../core/bootstrap";
import { clearCatalogCache, loadCatalog, withDependencies } from "../../core/catalog";
import { detectNativePluginHosts } from "../../core/harnesses";
import { createNativeHosts, filterKnownPlugins, getPluginStatusReports } from "../../core/plugin-installer";
import { checkSkillUpdates, updateInstalledSkills, type SkillUpdateCandidate } from "../../core/skill-installer";
import type { MarketplaceCatalog, NativePluginHostId, SkillOperationResult } from "../../core/types";
import { FooterBar } from "../components/FooterBar";
import { Header } from "../components/Header";
import { MultiSelectList, type MultiSelectItem } from "../components/MultiSelectList";
import { ResultsView } from "../components/ResultsView";
import { colors, symbols } from "../theme";

interface SyncUpdateViewProps {
  catalog: MarketplaceCatalog;
  onExit: () => void;
  onHome?: () => void;
}

type SyncItemId = string; // "plugin:<host>:<name>" or "skill:<global|local>:<name>"

export function SyncUpdateView({ catalog: initialCatalog, onExit, onHome }: SyncUpdateViewProps) {
  const [catalog, setCatalog] = useState(initialCatalog);
  const [phase, setPhase] = useState<"scanning" | "select" | "running" | "done">("scanning");
  const [outdatedPlugins, setOutdatedPlugins] = useState<
    Array<{ host: NativePluginHostId; name: string; from: string; to: string }>
  >([]);
  const [outdatedSkills, setOutdatedSkills] = useState<SkillUpdateCandidate[]>([]);
  const [skillResults, setSkillResults] = useState<SkillOperationResult[]>([]);
  const [logs, setLogs] = useState<string[]>([]);
  const [pullNote, setPullNote] = useState<string | null>(null);

  useEffect(() => {
    const timer = setTimeout(() => {
      try {
        const pulled = pullManagedClone(initialCatalog.name);
        if (pulled) {
          clearCatalogCache();
          setCatalog(loadCatalog());
          setPullNote("Pulled latest repository changes.");
        }
      } catch (err) {
        setPullNote(`Pull skipped: ${err instanceof Error ? err.message : String(err)}`);
      }

      const activeCatalog = loadCatalog();
      const nativeHosts = detectNativePluginHosts();
      const reports = getPluginStatusReports(activeCatalog, nativeHosts);

      const pOutdated: Array<{ host: NativePluginHostId; name: string; from: string; to: string }> = [];
      for (const report of reports) {
        for (const p of report.installed) {
          if (p.outdated) {
            pOutdated.push({ host: report.host, name: p.name, from: p.installedVersion, to: p.repoVersion });
          }
        }
      }

      const globalUpdates = checkSkillUpdates(activeCatalog, { global: true }).filter((c) => c.outdated);
      const localUpdates = checkSkillUpdates(activeCatalog, { global: false }).filter((c) => c.outdated);

      setOutdatedPlugins(pOutdated);
      setOutdatedSkills([...globalUpdates, ...localUpdates]);
      setPhase("select");
    }, 10);

    return () => clearTimeout(timer);
  }, [initialCatalog]);

  useInput((input, key) => {
    if (phase === "select" && outdatedPlugins.length === 0 && outdatedSkills.length === 0) {
      if (key.escape || key.return || input === "q") onExit();
      if (input === "h" && onHome) onHome();
    }
  });

  if (phase === "scanning") {
    return (
      <Box flexDirection="column">
        <Header catalog={catalog} subtitle="Sync & update" />
        <Text color={colors.primary}>
          <Spinner type="dots" /> Checking plugin versions and skill content hashes...
        </Text>
      </Box>
    );
  }

  if (phase === "running") {
    return (
      <Box flexDirection="column">
        <Header catalog={catalog} subtitle="Syncing..." />
        <Text color={colors.primary}>
          <Spinner type="dots" /> Applying selected updates across harnesses...
        </Text>
      </Box>
    );
  }

  if (phase === "done") {
    return (
      <ResultsView
        catalog={catalog}
        title="Sync & Update Complete"
        skillResults={skillResults}
        logs={logs}
        onDone={onExit}
        onHome={onHome}
      />
    );
  }

  const items: MultiSelectItem<SyncItemId>[] = [
    ...outdatedPlugins.map((p) => ({
      label: `[plugin] ${p.name} (${p.host})`,
      value: `plugin:${p.host}:${p.name}`,
      badge: `${p.from} ${symbols.arrow} ${p.to}`,
      badgeColor: colors.warning,
    })),
    ...outdatedSkills.map((s) => ({
      label: `[skill] ${s.name} (${s.global ? "global" : "local"})`,
      value: `skill:${s.global ? "global" : "local"}:${s.name}`,
      badge: `${s.installedHash.slice(0, 7) || "none"} ${symbols.arrow} ${s.currentHash.slice(0, 7)}`,
      badgeColor: colors.warning,
      hint: s.agents.join(", "),
    })),
  ];

  if (items.length === 0) {
    return (
      <Box flexDirection="column">
        <Header catalog={catalog} subtitle="Sync & update" />
        {pullNote ? <Text color={colors.dim}>{pullNote}</Text> : null}
        <Box marginTop={1}>
          <Text bold color={colors.success}>
            {symbols.check} Everything is already up to date across all detected harnesses!
          </Text>
        </Box>
        <FooterBar
          hints={[
            ...(onHome ? [{ key: "h", label: "main menu", color: colors.primary }] : []),
            { key: "enter / esc", label: "exit" },
          ]}
        />
      </Box>
    );
  }

  const handleConfirm = (selectedIds: SyncItemId[]) => {
    setPhase("running");
    setTimeout(() => {
      const collectedLogs: string[] = [];
      const byHost = new Map<NativePluginHostId, string[]>();
      const chosenSkills: SkillUpdateCandidate[] = [];

      for (const id of selectedIds) {
        if (id.startsWith("plugin:")) {
          const [, host, name] = id.split(":");
          const list = byHost.get(host as NativePluginHostId) || [];
          list.push(name);
          byHost.set(host as NativePluginHostId, list);
        } else if (id.startsWith("skill:")) {
          const [, scope, name] = id.split(":");
          const match = outdatedSkills.find((s) => s.name === name && (s.global ? "global" : "local") === scope);
          if (match) chosenSkills.push(match);
        }
      }

      const nativeHosts = createNativeHosts(catalog);
      for (const [host, names] of byHost.entries()) {
        const current = filterKnownPlugins(catalog, host, nativeHosts[host].installed(), (l) => collectedLogs.push(l)).map(
          (p) => p.name,
        );
        const toInstall = withDependencies(catalog, Array.from(new Set([...names, ...current])));
        nativeHosts[host].install(toInstall, (l) => collectedLogs.push(l));
      }

      const res = updateInstalledSkills(catalog, chosenSkills, { force: true });
      setLogs(collectedLogs);
      setSkillResults(res);
      setPhase("done");
    }, 10);
  };

  return (
    <Box flexDirection="column">
      <Header catalog={catalog} subtitle="Sync & update" />
      {pullNote ? <Text color={colors.dim}>{pullNote}</Text> : null}
      <Box marginBottom={1}>
        <Text bold color={colors.primary}>
          {symbols.diamond} {items.length} update(s) available — select what to sync:
        </Text>
      </Box>
      <MultiSelectList
        items={items}
        initialSelected={items.map((i) => i.value)}
        onSubmit={handleConfirm}
        onCancel={onHome || onExit}
      />
    </Box>
  );
}
