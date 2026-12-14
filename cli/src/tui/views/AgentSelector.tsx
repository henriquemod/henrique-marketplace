import { Box, Text, useStdout } from "ink";

import { AGENT_DEFINITIONS, detectInstalledAgents, detectNativePluginHosts } from "../../core/harnesses";
import { AGENT_IDS, type AgentId, type MarketplaceCatalog } from "../../core/types";
import { Header } from "../components/Header";
import { MultiSelectList, type MultiSelectItem } from "../components/MultiSelectList";
import { colors, symbols } from "../theme";

interface AgentSelectorProps {
  catalog: MarketplaceCatalog;
  mode: "skill" | "plugin";
  initialSelected?: AgentId[];
  onSubmit: (agents: AgentId[]) => void;
  onBack: () => void;
}

export function AgentSelector({ catalog, mode, initialSelected, onSubmit, onBack }: AgentSelectorProps) {
  const { stdout } = useStdout();
  const rows = stdout?.rows ?? 36;
  const limit = Math.max(6, rows - 16);

  const detected = detectInstalledAgents();
  const detectedSet = new Set(detected);
  const nativeClis = new Set<AgentId>(detectNativePluginHosts());

  const defaultSelected =
    initialSelected && initialSelected.length > 0
      ? initialSelected
      : mode === "plugin"
        ? (Array.from(nativeClis) as AgentId[])
        : detected;

  // Sort detected harnesses first so the user's own tools are right at the top
  const orderedIds = [...AGENT_IDS].sort((a, b) => {
    const aDet = detectedSet.has(a) ? 0 : 1;
    const bDet = detectedSet.has(b) ? 0 : 1;
    if (aDet !== bDet) return aDet - bDet;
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

  return (
    <Box flexDirection="column">
      <Header catalog={catalog} detectedCount={detected.length} subtitle="Select target harnesses" />
      <Box marginBottom={1} flexDirection="column">
        <Text bold color={colors.primary}>
          {symbols.diamond} Which harnesses should receive the {mode === "plugin" ? "plugins" : "skills"}?
        </Text>
        <Text color={colors.dim}>
          {detected.length} detected on this machine (pre-selected)
        </Text>
      </Box>
      <MultiSelectList
        items={items}
        initialSelected={defaultSelected}
        onSubmit={onSubmit}
        onCancel={onBack}
        limit={limit}
      />
    </Box>
  );
}
