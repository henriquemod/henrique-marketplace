import { Box, Text, useStdout } from "ink";
import { useMemo } from "react";

import { AGENT_DEFINITIONS, detectInstalledAgents, detectNativePluginHosts } from "../../core/harnesses";
import { AGENT_IDS, type AgentId, type MarketplaceCatalog } from "../../core/types";
import { Header } from "../components/Header";
import { MultiSelectList, type MultiSelectItem } from "../components/MultiSelectList";
import { colors, symbols } from "../theme";

interface AgentSelectorProps {
  catalog: MarketplaceCatalog;
  mode: "skill" | "plugin";
  savedAgents?: AgentId[];
  initialSelected?: AgentId[];
  onSubmit: (agents: AgentId[]) => void;
  onBack: () => void;
}

export function AgentSelector({
  catalog,
  mode,
  savedAgents,
  initialSelected,
  onSubmit,
  onBack,
}: AgentSelectorProps) {
  const { stdout } = useStdout();
  const rows = stdout?.rows ?? 36;
  const limit = Math.max(6, rows - 16);

  const detected = useMemo(() => detectInstalledAgents(), []);
  const detectedSet = useMemo(() => new Set(detected), [detected]);
  const nativeClis = useMemo<AgentId[]>(() => [...detectNativePluginHosts()], []);

  const remembered = savedAgents && savedAgents.length > 0 ? savedAgents : undefined;
  const detectedDefaults = mode === "plugin" ? nativeClis : detected;
  const defaultSelected =
    initialSelected && initialSelected.length > 0 ? initialSelected : (remembered ?? detectedDefaults);
  const savedSet = new Set(remembered ?? []);

  // Sort preferred harnesses first, then detected harnesses, so the user's active tools stay at the top
  const orderedIds = [...AGENT_IDS].sort((a, b) => {
    const aRank = savedSet.has(a) ? 0 : detectedSet.has(a) ? 1 : 2;
    const bRank = savedSet.has(b) ? 0 : detectedSet.has(b) ? 1 : 2;
    if (aRank !== bRank) return aRank - bRank;
    return AGENT_IDS.indexOf(a) - AGENT_IDS.indexOf(b);
  });

  const items: MultiSelectItem<AgentId>[] = orderedIds.map((id) => {
    const def = AGENT_DEFINITIONS[id];
    const isDetected = detectedSet.has(id);
    const nativeBadge =
      mode === "plugin" && def.supportsNativePlugins
        ? "native plugin"
        : mode === "plugin"
          ? "skills only"
          : undefined;
    const badgeParts = [isDetected ? `${symbols.check} detected` : "", nativeBadge || ""].filter(Boolean);
    return {
      label: def.displayName,
      value: id,
      badge: badgeParts.length > 0 ? badgeParts.join(` ${symbols.dot} `) : undefined,
      badgeColor: isDetected ? colors.success : colors.dim,
      hint: def.skillsDir,
    };
  });

  const subtitle = remembered
    ? `Remembered ${remembered.length} preferred harness(es) ${symbols.dot} ${detected.length} detected on this machine`
    : mode === "plugin"
      ? `${nativeClis.length} native plugin host(s) detected (pre-selected ${symbols.dot} remembered next time)`
      : `${detected.length} detected on this machine (pre-selected ${symbols.dot} remembered next time)`;

  return (
    <Box flexDirection="column">
      <Header catalog={catalog} detectedCount={detected.length} subtitle="Select target harnesses" />
      <Box marginBottom={1} flexDirection="column">
        <Text bold color={colors.primary}>
          {symbols.diamond} Which harnesses should receive the {mode === "plugin" ? "plugins" : "skills"}?
        </Text>
        <Text color={colors.dim}>{subtitle}</Text>
      </Box>
      <MultiSelectList
        items={items}
        initialSelected={defaultSelected}
        resetValues={detectedDefaults}
        resetLabel="detected"
        onSubmit={onSubmit}
        onCancel={onBack}
        limit={limit}
      />
    </Box>
  );
}
