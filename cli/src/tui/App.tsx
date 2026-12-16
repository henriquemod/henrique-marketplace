import { Box, Text, useApp } from "ink";
import Spinner from "ink-spinner";
import { useMemo, useState } from "react";

import { linkSelf } from "../core/bootstrap";
import { detectInstalledAgents } from "../core/harnesses";
import { scanInstalledSkills } from "../core/lockfile";
import { installPluginsForHosts } from "../core/plugin-installer";
import { readPreferences, tryUpdatePreferences, type PreferencesPatch } from "../core/preferences";
import { installSkills } from "../core/skill-installer";
import type { AgentId, MarketplaceCatalog, SkillInfo, SkillOperationResult } from "../core/types";
import { Header } from "./components/Header";
import { ResultsView } from "./components/ResultsView";
import { colors } from "./theme";
import { ActionSelector, type MainAction } from "./views/ActionSelector";
import { AgentSelector } from "./views/AgentSelector";
import { InstallConfig, type InstallConfigResult } from "./views/InstallConfig";
import { PluginBrowser } from "./views/PluginBrowser";
import { RemoveView } from "./views/RemoveView";
import { SkillBrowser } from "./views/SkillBrowser";
import { StatusView } from "./views/StatusView";
import { SyncUpdateView } from "./views/SyncUpdateView";

export type AppInitialScreen = "home" | "install-skills" | "install-plugins" | "sync" | "remove" | "status" | "list";

interface AppProps {
  catalog: MarketplaceCatalog;
  initialScreen?: AppInitialScreen;
}

type Screen =
  | "home"
  | "skill-browse"
  | "skill-agents"
  | "skill-config"
  | "skill-running"
  | "skill-results"
  | "plugin-browse"
  | "plugin-agents"
  | "plugin-running"
  | "plugin-results"
  | "sync"
  | "remove"
  | "status"
  | "list";

function mapInitial(initial: AppInitialScreen): Screen {
  if (initial === "install-skills") return "skill-browse";
  if (initial === "install-plugins") return "plugin-browse";
  return initial;
}

export function App({ catalog, initialScreen = "home" }: AppProps) {
  const { exit } = useApp();
  const [screen, setScreen] = useState<Screen>(() => mapInitial(initialScreen));
  const [selectedSkills, setSelectedSkills] = useState<SkillInfo[]>([]);
  const [selectedPlugins, setSelectedPlugins] = useState<string[]>([]);
  const [selectedSkillAgents, setSelectedSkillAgents] = useState<AgentId[]>([]);
  const [selectedPluginAgents, setSelectedPluginAgents] = useState<AgentId[]>([]);
  const [skillResults, setSkillResults] = useState<SkillOperationResult[]>([]);
  const [pluginLogs, setPluginLogs] = useState<string[]>([]);

  const detectedAgents = useMemo(() => detectInstalledAgents(), []);
  const [prefs, setPrefs] = useState(() => readPreferences(catalog.name));

  const persistPrefs = (patch: PreferencesPatch) => {
    const updated = tryUpdatePreferences(catalog.name, patch);
    if (updated) setPrefs(updated);
  };

  const installedMap = useMemo(() => {
    const known = new Set(Object.keys(catalog.skills));
    const global = scanInstalledSkills(known, true);
    const local = scanInstalledSkills(known, false);
    const map: Record<string, AgentId[]> = {};
    for (const entry of [...Object.values(global), ...Object.values(local)]) {
      const set = new Set<AgentId>(map[entry.name] || []);
      for (const a of entry.agents) set.add(a);
      map[entry.name] = Array.from(set);
    }
    return map;
  }, [catalog, screen]);

  const goHome = () => setScreen("home");

  const handleAction = (action: MainAction) => {
    if (action === "install-skills") {
      setSelectedSkillAgents([]);
      setScreen("skill-browse");
    } else if (action === "install-plugins") {
      setSelectedPluginAgents([]);
      setScreen("plugin-browse");
    } else if (action === "sync") setScreen("sync");
    else if (action === "remove") setScreen("remove");
    else if (action === "status") setScreen("status");
  };

  const runSkillInstall = (config: InstallConfigResult) => {
    persistPrefs({
      skillAgents: selectedSkillAgents,
      installScope: config.global ? "global" : "local",
      installMethod: config.method,
    });
    setScreen("skill-running");
    setTimeout(() => {
      const results = installSkills(catalog, selectedSkills, {
        agents: selectedSkillAgents,
        method: config.method,
        global: config.global,
      });
      linkSelf();
      setSkillResults(results);
      setScreen("skill-results");
    }, 10);
  };

  const runPluginInstall = (agents: AgentId[]) => {
    persistPrefs({ pluginAgents: agents });
    setSelectedPluginAgents(agents);
    setScreen("plugin-running");
    setTimeout(() => {
      const logs: string[] = [];
      try {
        installPluginsForHosts(catalog, selectedPlugins, agents, (l) => logs.push(l));
        linkSelf();
      } catch (err) {
        logs.push(`error: ${err instanceof Error ? err.message : String(err)}`);
      }
      setPluginLogs(logs);
      setScreen("plugin-results");
    }, 10);
  };

  return (
    <Box flexDirection="column" padding={1}>
      {screen === "home" ? (
        <ActionSelector
          catalog={catalog}
          detectedCount={detectedAgents.length}
          onSelect={handleAction}
          onExit={exit}
        />
      ) : null}

      {screen === "skill-browse" ? (
        <SkillBrowser
          catalog={catalog}
          installedMap={installedMap}
          onSubmit={(skills) => {
            setSelectedSkills(skills);
            setScreen("skill-agents");
          }}
          onBack={initialScreen === "home" ? goHome : exit}
        />
      ) : null}

      {screen === "skill-agents" ? (
        <AgentSelector
          catalog={catalog}
          mode="skill"
          savedAgents={prefs.skillAgents}
          initialSelected={selectedSkillAgents}
          onSubmit={(agents) => {
            setSelectedSkillAgents(agents);
            setScreen("skill-config");
          }}
          onBack={() => setScreen("skill-browse")}
        />
      ) : null}

      {screen === "skill-config" ? (
        <InstallConfig
          catalog={catalog}
          skillCount={selectedSkills.length}
          agentCount={selectedSkillAgents.length}
          initialScope={prefs.installScope}
          initialMethod={prefs.installMethod}
          onConfirm={runSkillInstall}
          onBack={() => setScreen("skill-agents")}
        />
      ) : null}

      {screen === "skill-running" ? (
        <Box flexDirection="column">
          <Header catalog={catalog} subtitle="Installing skills" />
          <Text color={colors.primary}>
            <Spinner type="dots" /> Installing {selectedSkills.length} skill(s) to {selectedSkillAgents.length} harness(es)...
          </Text>
        </Box>
      ) : null}

      {screen === "skill-results" ? (
        <ResultsView
          catalog={catalog}
          title="Skill Installation Complete"
          skillResults={skillResults}
          onDone={exit}
          onHome={goHome}
        />
      ) : null}

      {screen === "plugin-browse" ? (
        <PluginBrowser
          catalog={catalog}
          onSubmit={(plugins) => {
            setSelectedPlugins(plugins);
            setScreen("plugin-agents");
          }}
          onBack={initialScreen === "home" ? goHome : exit}
        />
      ) : null}

      {screen === "plugin-agents" ? (
        <AgentSelector
          catalog={catalog}
          mode="plugin"
          savedAgents={prefs.pluginAgents}
          initialSelected={selectedPluginAgents}
          onSubmit={runPluginInstall}
          onBack={() => setScreen("plugin-browse")}
        />
      ) : null}

      {screen === "plugin-running" ? (
        <Box flexDirection="column">
          <Header catalog={catalog} subtitle="Installing plugins" />
          <Text color={colors.primary}>
            <Spinner type="dots" /> Installing {selectedPlugins.length} plugin(s) to {selectedPluginAgents.length} harness(es)...
          </Text>
        </Box>
      ) : null}

      {screen === "plugin-results" ? (
        <ResultsView
          catalog={catalog}
          title="Plugin Installation Complete"
          logs={pluginLogs}
          notes={
            selectedPluginAgents.includes("codex")
              ? ["Codex: open codex, run /hooks and trust the henrique-plugins entries."]
              : undefined
          }
          onDone={exit}
          onHome={goHome}
        />
      ) : null}

      {screen === "sync" ? <SyncUpdateView catalog={catalog} onExit={exit} onHome={goHome} /> : null}
      {screen === "remove" ? <RemoveView catalog={catalog} onExit={exit} onHome={goHome} /> : null}
      {screen === "status" ? <StatusView catalog={catalog} onExit={exit} onHome={goHome} /> : null}
      {screen === "list" ? (
        <SkillBrowser
          catalog={catalog}
          installedMap={installedMap}
          readOnly={true}
          title="Catalog browser"
          onBack={exit}
        />
      ) : null}
    </Box>
  );
}
