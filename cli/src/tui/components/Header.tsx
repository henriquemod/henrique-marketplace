import { Box, Text } from "ink";

import type { MarketplaceCatalog } from "../../core/types";
import { colors, symbols } from "../theme";

interface HeaderProps {
  catalog: MarketplaceCatalog;
  detectedCount?: number;
  subtitle?: string;
}

export function Header({ catalog, detectedCount, subtitle }: HeaderProps) {
  return (
    <Box flexDirection="column" marginBottom={1}>
      <Box borderStyle="round" borderColor={colors.primary} paddingX={1} justifyContent="space-between">
        <Box>
          <Text bold color={colors.primary}>
            {symbols.diamond} {catalog.name}
          </Text>
          {subtitle ? <Text color={colors.dim}>  {subtitle}</Text> : null}
        </Box>
        <Box>
          <Text color={colors.dim}>
            {catalog.pluginList.length} plugins {symbols.dot} {catalog.skillList.length} skills
            {detectedCount !== undefined ? ` ${symbols.dot} ${detectedCount} harnesses` : ""}
          </Text>
        </Box>
      </Box>
    </Box>
  );
}
