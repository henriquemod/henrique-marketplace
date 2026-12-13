import { Box, Text } from "ink";

import type { AgentId, SkillInfo } from "../../core/types";
import { colors, symbols } from "../theme";

interface SkillDetailPanelProps {
  skill: SkillInfo | null;
  installedAgents: AgentId[];
  width: number;
}

export function SkillDetailPanel({ skill, installedAgents, width }: SkillDetailPanelProps) {
  if (!skill) {
    return (
      <Box width={width} borderStyle="round" borderColor={colors.border} paddingX={1} flexDirection="column">
        <Text color={colors.dim}>Move onto a skill to inspect its metadata and SKILL.md preview.</Text>
      </Box>
    );
  }

  return (
    <Box width={width} borderStyle="round" borderColor={colors.primary} paddingX={1} flexDirection="column">
      <Text bold color={colors.primary}>
        {skill.name}
      </Text>
      <Text color={colors.dim}>
        plugin: {skill.plugin} {symbols.dot} v{skill.version} {symbols.dot} #{skill.contentHash.slice(0, 8)}
      </Text>
      {skill.category !== skill.plugin ? <Text color={colors.dim}>category: {skill.category}</Text> : null}
      {skill.disableModelInvocation ? <Text color={colors.warning}>manual invocation only (/{skill.name})</Text> : null}

      <Box marginTop={1}>
        <Text wrap="wrap">{skill.description || "No description"}</Text>
      </Box>

      <Box marginTop={1} flexDirection="column">
        <Text bold color={colors.accent}>
          Installed ({installedAgents.length})
        </Text>
        <Text color={installedAgents.length > 0 ? colors.success : colors.dim}>
          {installedAgents.length > 0 ? installedAgents.join(", ") : "not installed as standalone skill"}
        </Text>
      </Box>

      <Box marginTop={1} flexDirection="column">
        <Text bold color={colors.accent}>
          Files ({skill.files.length})
        </Text>
        <Text color={colors.dim} wrap="truncate-end">
          {skill.files.slice(0, 5).join(", ")}
          {skill.files.length > 5 ? ` (+${skill.files.length - 5} more)` : ""}
        </Text>
      </Box>
    </Box>
  );
}
