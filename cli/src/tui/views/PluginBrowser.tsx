import { Box, Text, useStdout } from "ink";
import { useMemo, useState } from "react";

import { withDependencies } from "../../core/catalog";
import type { MarketplaceCatalog } from "../../core/types";
import { Header } from "../components/Header";
import { MultiSelectList, type MultiSelectItem } from "../components/MultiSelectList";
import { colors, symbols } from "../theme";

interface PluginBrowserProps {
  catalog: MarketplaceCatalog;
  onSubmit: (plugins: string[]) => void;
  onBack: () => void;
}

export function PluginBrowser({ catalog, onSubmit, onBack }: PluginBrowserProps) {
  const { stdout } = useStdout();
  const limit = Math.max(6, (stdout?.rows ?? 36) - 18);
  const [selected, setSelected] = useState<string[]>([]);

  const resolvedDeps = useMemo(() => {
    if (selected.length === 0) return [];
    const all = withDependencies(catalog, selected);
    const chosenSet = new Set(selected);
    return all.filter((p) => !chosenSet.has(p));
  }, [catalog, selected]);

  const items: MultiSelectItem<string>[] = catalog.pluginList.map((p) => {
    const tags = [
      `${p.skills.length} skills`,
      p.hasHooks ? "hooks" : "",
      p.hasAgents ? "agents" : "",
      p.hasOutputStyles ? "style" : "",
    ].filter(Boolean);
    return {
      label: `${p.name} v${p.version}`,
      value: p.name,
      badge: tags.join(` ${symbols.dot} `),
      badgeColor: colors.accent,
      hint: p.dependencies.length > 0 ? `deps: ${p.dependencies.join(", ")}` : undefined,
    };
  });

  return (
    <Box flexDirection="column">
      <Header catalog={catalog} subtitle="Select plugins" />
      <Box marginBottom={1} flexDirection="column">
        <Text bold color={colors.primary}>
          {symbols.diamond} Select plugins to install
        </Text>
        {resolvedDeps.length > 0 ? (
          <Text color={colors.success}>
            Auto-included dependencies: {resolvedDeps.join(", ")}
          </Text>
        ) : (
          <Text color={colors.dim}>Dependencies are resolved automatically.</Text>
        )}
      </Box>
      <MultiSelectList
        items={items}
        initialSelected={[]}
        onChange={setSelected}
        onSubmit={onSubmit}
        onCancel={onBack}
        limit={limit}
      />
    </Box>
  );
}
