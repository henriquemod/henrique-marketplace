import { Box, Text, useInput } from "ink";
import Spinner from "ink-spinner";
import { useEffect, useState } from "react";

import { detectInstalledAgents, detectNativePluginHosts } from "../../core/harnesses";
import { findDuplicateSkills, getPluginStatusReports } from "../../core/plugin-installer";
import { checkSkillUpdates, type SkillUpdateCandidate } from "../../core/skill-installer";
import type { AgentId, MarketplaceCatalog, PluginStatusReport } from "../../core/types";
import { FooterBar } from "../components/FooterBar";
import { Header } from "../components/Header";
import { colors, symbols } from "../theme";
import { SkillBrowser } from "./SkillBrowser";

interface StatusViewProps {
  catalog: MarketplaceCatalog;
  onExit: () => void;
  onHome?: () => void;
}

interface StatusData {
  detected: AgentId[];
  pluginReports: PluginStatusReport[];
  globalSkills: SkillUpdateCandidate[];
  localSkills: SkillUpdateCandidate[];
  duplicates: string[];
  installedMap: Record<string, AgentId[]>;
}

export function StatusView({ catalog, onExit, onHome }: StatusViewProps) {
  const [browseCatalog, setBrowseCatalog] = useState(false);
  const [data, setData] = useState<StatusData | null>(null);

  useEffect(() => {
    const timer = setTimeout(() => {
      const detected = detectInstalledAgents();
      const nativeHosts = detectNativePluginHosts();
      const pluginReports = getPluginStatusReports(catalog, nativeHosts);
      const globalSkills = checkSkillUpdates(catalog, { global: true });
      const localSkills = checkSkillUpdates(catalog, { global: false });
      const duplicates = findDuplicateSkills(catalog);

      const installedMap: Record<string, AgentId[]> = {};
      for (const s of [...globalSkills, ...localSkills]) {
        const set = new Set<AgentId>(installedMap[s.name] || []);
        for (const a of s.agents) set.add(a);
        installedMap[s.name] = Array.from(set);
      }

      setData({ detected, pluginReports, globalSkills, localSkills, duplicates, installedMap });
    }, 10);

    return () => clearTimeout(timer);
  }, [catalog]);

  useInput((input, key) => {
    if (browseCatalog || !data) return;
    if (input === "b") setBrowseCatalog(true);
    else if (input === "h" && onHome) onHome();
    else if (key.escape || key.return || input === "q") onExit();
  });

  if (!data) {
    return (
      <Box flexDirection="column">
        <Header catalog={catalog} subtitle="Status" />
        <Text color={colors.primary}>
          <Spinner type="dots" /> Inspecting installed plugins, skills, and duplicates...
        </Text>
      </Box>
    );
  }

  if (browseCatalog) {
    return (
      <SkillBrowser
        catalog={catalog}
        installedMap={data.installedMap}
        readOnly={true}
        title="Catalog browser (read-only)"
        onBack={() => setBrowseCatalog(false)}
      />
    );
  }

  return (
    <Box flexDirection="column">
      <Header catalog={catalog} detectedCount={data.detected.length} subtitle="Status" />

      <Box flexDirection="column" marginBottom={1}>
        <Text bold color={colors.primary}>
          {symbols.diamond} Native Plugin Hosts
        </Text>
        {data.pluginReports.length === 0 ? (
          <Text color={colors.dim}>  No native plugin host CLIs detected on PATH.</Text>
        ) : (
          data.pluginReports.map((report) => (
            <Box key={report.host} flexDirection="column" paddingLeft={2}>
              <Text bold color={colors.accent}>
                {report.host}:{" "}
                {report.installed.length === 0 ? (
                  <Text color={colors.dim}>nothing installed</Text>
                ) : (
                  <Text color={colors.dim}>{report.installed.length} plugin(s)</Text>
                )}
              </Text>
              {report.installed.map((p) => (
                <Text key={p.name} color={p.outdated ? colors.warning : colors.text}>
                  {"  "}
                  {p.outdated ? symbols.arrow : symbols.check} {p.name} {p.installedVersion}
                  {p.outdated ? ` (repo has ${p.repoVersion})` : ""}
                </Text>
              ))}
              {report.dropped.map((name) => (
                <Text key={name} color={colors.warning}>
                  {"  "}! {name} is no longer in the marketplace
                </Text>
              ))}
            </Box>
          ))
        )}
      </Box>

      <Box flexDirection="column" marginBottom={1}>
        <Text bold color={colors.primary}>
          {symbols.diamond} Standalone Skills (Global: {data.globalSkills.length}, Local: {data.localSkills.length})
        </Text>
        {data.globalSkills.length === 0 && data.localSkills.length === 0 ? (
          <Text color={colors.dim}>  No standalone skills tracked in lockfile or harness skill folders.</Text>
        ) : (
          [...data.globalSkills, ...data.localSkills].slice(0, 12).map((s) => (
            <Text key={`${s.global ? "g" : "l"}-${s.name}`} color={s.outdated ? colors.warning : colors.text}>
              {"  "}
              {s.outdated ? symbols.arrow : symbols.check} {s.name}{" "}
              <Text color={colors.dim}>
                ({s.global ? "global" : "local"}, {s.method}) [{s.agents.join(", ")}]
                {s.outdated ? " — update available" : ""}
              </Text>
            </Text>
          ))
        )}
      </Box>

      {data.duplicates.length > 0 ? (
        <Box flexDirection="column" marginBottom={1}>
          <Text bold color={colors.warning}>
            {symbols.diamond} Duplicate Skills ({data.duplicates.length})
          </Text>
          {data.duplicates.slice(0, 6).map((d, i) => (
            <Text key={i} color={colors.warning}>
              {"  "}
              {d}
            </Text>
          ))}
        </Box>
      ) : null}

      <FooterBar
        hints={[
          { key: "b", label: `browse all ${catalog.skillList.length} skills`, color: colors.accent },
          ...(onHome ? [{ key: "h", label: "main menu", color: colors.primary }] : []),
          { key: "enter / esc", label: "exit" },
        ]}
      />
    </Box>
  );
}
