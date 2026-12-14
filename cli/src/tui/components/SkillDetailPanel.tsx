import { Box, Text } from "ink";

import type { AgentId, PluginInfo, SkillInfo } from "../../core/types";
import { colors, getPluginColor, symbols } from "../theme";

export interface CategorySummary {
  key: string;
  plugin: string;
  label: string;
  skills: SkillInfo[];
  selectedCount: number;
  installedCount: number;
  pluginInfo?: PluginInfo;
}

interface SkillDetailPanelProps {
  skill: SkillInfo | null;
  category?: CategorySummary | null;
  installedAgents: AgentId[];
  width: number;
}

export function SkillDetailPanel({ skill, category, installedAgents, width }: SkillDetailPanelProps) {
  if (skill) {
    const pluginColor = getPluginColor(skill.plugin);
    const previewLines = skill.preview
      ? skill.preview
          .split(/\r?\n/)
          .filter((l) => l.trim().length > 0)
          .slice(0, 6)
      : [];

    return (
      <Box width={width} borderStyle="round" borderColor={pluginColor} paddingX={1} flexDirection="column">
        <Text bold color={pluginColor}>
          {skill.name}
        </Text>
        <Text color={colors.dim}>
          {skill.plugin} {symbols.dot} v{skill.version} {symbols.dot} #{skill.contentHash.slice(0, 8)}
        </Text>
        {skill.category !== skill.plugin ? (
          <Text color={colors.dim}>category: {skill.category}</Text>
        ) : null}
        {skill.disableModelInvocation ? (
          <Text color={colors.warning}>manual invocation only (/{skill.name})</Text>
        ) : null}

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
            {skill.files.slice(0, 4).join(", ")}
            {skill.files.length > 4 ? ` (+${skill.files.length - 4} more)` : ""}
          </Text>
        </Box>

        {previewLines.length > 0 ? (
          <Box marginTop={1} flexDirection="column">
            <Text bold color={colors.accent}>
              SKILL.md preview
            </Text>
            {previewLines.map((line, i) => (
              <Text key={i} color={colors.dim} wrap="truncate-end">
                {line}
              </Text>
            ))}
          </Box>
        ) : null}
      </Box>
    );
  }

  if (category) {
    const pluginColor = getPluginColor(category.plugin);
    return (
      <Box width={width} borderStyle="round" borderColor={pluginColor} paddingX={1} flexDirection="column">
        <Text bold color={pluginColor}>
          {category.label}
        </Text>
        <Text color={colors.dim}>
          plugin: {category.plugin}
          {category.pluginInfo ? ` ${symbols.dot} v${category.pluginInfo.version}` : ""}
        </Text>
        <Text color={colors.dim}>
          {category.skills.length} skills {symbols.dot} {category.installedCount} installed
          {category.selectedCount > 0 ? ` ${symbols.dot} ${category.selectedCount} selected` : ""}
        </Text>

        {category.pluginInfo?.description ? (
          <Box marginTop={1}>
            <Text wrap="wrap">{category.pluginInfo.description}</Text>
          </Box>
        ) : null}

        <Box marginTop={1} flexDirection="column">
          <Text bold color={colors.accent}>
            Skills in group
          </Text>
          {category.skills.slice(0, 10).map((s) => (
            <Text key={s.name} color={colors.dim} wrap="truncate-end">
              {symbols.bullet} {s.name}
            </Text>
          ))}
          {category.skills.length > 10 ? (
            <Text color={colors.dim}>+{category.skills.length - 10} more</Text>
          ) : null}
        </Box>

        <Box marginTop={1}>
          <Text color={colors.dim}>
            →/← expand/collapse {symbols.dot} space toggle whole group
          </Text>
        </Box>
      </Box>
    );
  }

  return (
    <Box width={width} borderStyle="round" borderColor={colors.border} paddingX={1} flexDirection="column">
      <Text color={colors.dim}>Move onto a category or skill to inspect its metadata and SKILL.md preview.</Text>
    </Box>
  );
}
