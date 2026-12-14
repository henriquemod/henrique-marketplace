import { Box, Text } from "ink";

import type { MarketplaceCatalog } from "../../core/types";
import { Header } from "../components/Header";
import { SelectList, type SelectItem } from "../components/SelectList";
import { colors, symbols } from "../theme";

export type MainAction = "install-skills" | "install-plugins" | "sync" | "remove" | "status";

interface ActionSelectorProps {
  catalog: MarketplaceCatalog;
  detectedCount: number;
  onSelect: (action: MainAction) => void;
  onExit: () => void;
}

export function ActionSelector({ catalog, detectedCount, onSelect, onExit }: ActionSelectorProps) {
  const items: SelectItem<MainAction>[] = [
    {
      label: "Install individual skills",
      value: "install-skills",
      hint: `browse & search ${catalog.skillList.length} skills, pick harnesses, local/global, copy/symlink`,
    },
    {
      label: "Install full plugins",
      value: "install-plugins",
      hint: `install ${catalog.pluginList.length} plugins (skills + hooks + agents + output styles) with dependencies`,
    },
    {
      label: "Sync & update installed",
      value: "sync",
      hint: "pull latest repo and update outdated plugins and skills across harnesses",
    },
    {
      label: "Remove installed",
      value: "remove",
      hint: "uninstall skills or plugins from selected harnesses",
    },
    {
      label: "Status & catalog browser",
      value: "status",
      hint: "inspect versions, content-hash drift, and duplicate skills",
    },
  ];

  return (
    <Box flexDirection="column">
      <Header catalog={catalog} detectedCount={detectedCount} />
      <Box marginBottom={1}>
        <Text bold color={colors.primary}>
          {symbols.diamond} What would you like to do?
        </Text>
      </Box>
      <SelectList items={items} onSelect={onSelect} onCancel={onExit} />
    </Box>
  );
}
